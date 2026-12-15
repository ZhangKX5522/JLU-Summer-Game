extends Node
## Bootstrap independently of the campus resource graph. Keep the cover over
## the viewport until both the physics scene and the first rendered frames exist.
const Bindings=preload("res://ui/bindings.gd")
const CAMPUS:="res://campus.tscn"
var prefs=preload("res://ui/preferences.gd").new()
var menu
var game
var ambience:AudioStreamPlayer
var busy:=false
var closing:=false
var playing:=false
var loader:=Thread.new()
var checking:=OS.get_cmdline_user_args().has("--check")

func _ready():
	process_mode=Node.PROCESS_MODE_ALWAYS
	if DisplayServer.get_name()=="headless" or (checking and not "--menu-test" in OS.get_cmdline_user_args()):
		get_tree().change_scene_to_file.call_deferred(CAMPUS)
		return
	var win:=get_window()
	get_tree().auto_accept_quit=false
	win.close_requested.connect(_shutdown)
	var usable:=DisplayServer.screen_get_usable_rect(win.current_screen)
	var fit:=minf((usable.size.y-52.)/win.size.y,(usable.size.x-24.)/win.size.x)
	if not checking and fit<1. and win.mode==Window.MODE_WINDOWED:
		win.size=Vector2i(Vector2(win.size)*fit)
		win.position=usable.position+(usable.size-win.size)/2
	Bindings.setup()
	prefs.read()
	prefs.apply_to_window(win)
	var layer:=CanvasLayer.new()
	layer.layer=96
	add_child(layer)
	menu=preload("res://ui/foyer.gd").new()
	menu.prefs=prefs
	menu.accepted.connect(_activate)
	menu.changed.connect(_apply)
	layer.add_child(menu)
	ambience=AudioStreamPlayer.new()
	ambience.stream=preload("res://sound/canopy.ogg")
	ambience.volume_db=-60.
	add_child(ambience)
	ambience.play()
	create_tween().tween_property(ambience,"volume_db",-21.,1.4)

func _apply():
	prefs.apply_to_window(get_window())
	prefs.apply_to_game(game)

func _input(event):
	if not menu or closing:return
	if menu.visible:
		if not busy:menu.handle(event)
		get_viewport().set_input_as_handled()
		return
	if not playing or game.atlas.visible or game.photo.active or game.folio.visible or not event is InputEventKey:return
	if not event.pressed or event.echo:return
	if game.flight.active:event=Bindings.pilot_event(event)
	if Bindings.event_code(event)==KEY_ESCAPE:
		get_viewport().set_input_as_handled()
		game.request=false
		if game.flight.active:game.flight.hover()
		get_tree().paused=true
		Input.mouse_mode=Input.MOUSE_MODE_VISIBLE
		create_tween().tween_property(game.hud,"modulate:a",0.,.16)
		menu.open_pause()
	elif Bindings.matches(event,"fullscreen"):
		get_viewport().set_input_as_handled()
		prefs.adjust(0,1)
		_apply()

func _activate(action:String):
	if busy:return
	match action:
		"start":_load_campus()
		"resume":_reveal(.28)
		"exit":_shutdown()

func _shutdown():
	if closing:return
	closing=true
	busy=true
	Input.mouse_mode=Input.MOUSE_MODE_VISIBLE
	var curtain:=ColorRect.new()
	curtain.color=Color("071419")
	curtain.modulate.a=0.
	menu.get_parent().add_child(curtain)
	curtain.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var fade:=create_tween().set_parallel()
	fade.tween_property(curtain,"modulate:a",1.,.36)
	fade.tween_method(func(v:float):AudioServer.set_bus_volume_linear(0,v),
			AudioServer.get_bus_volume_linear(0),0.,.3)
	await fade.finished
	# Let the render loop service outstanding GPU work. Joining the scene
	# reader from teardown while it still awaits an upload can deadlock.
	while loader.is_started():await get_tree().process_frame
	# Finish any in-flight node construction before releasing its players.
	# Stopping Ogg playback needs a few audio mix cycles before engine exit.
	while is_instance_valid(game) and not game.ready_to_play and game.town.build_error=="":
		await get_tree().process_frame
	if is_instance_valid(game):
		# Finish a shutter already in flight before releasing its viewport.
		game.photo.cancel_export()
		if game.memories.visible:game.memories._save_note()
		while game.photo.saving or game.folio.exporting:await get_tree().process_frame
		game.set_physics_process(false)
		# The climate mixer can restart wind, insects, water or rain while
		# the audio server is draining the final samples.
		game.climate.set_process(false)
	for voice in find_children("*","AudioStreamPlayer3D",true,false):voice.stop()
	for player in find_children("*","AudioStreamPlayer",true,false):
		player.stop()
	await get_tree().create_timer(.22).timeout
	get_tree().quit()

func _failed(message:String):
	if game:
		game.queue_free()
		game=null
	menu.error_text=message
	menu.to_page("error")
	busy=false

static func _read_scene() -> PackedScene:
	# A dedicated reader keeps the GDScript dependency graph and all its
	# subresources on one worker. Only the main thread instantiates nodes.
	return ResourceLoader.load(CAMPUS,"PackedScene") as PackedScene

func _exit_tree():
	if loader.is_started():loader.wait_to_finish()

func _load_campus():
	busy=true
	menu.to_page("loading")
	menu.target=0.
	menu.progress=0.
	menu.stage=0
	await get_tree().process_frame
	await RenderingServer.frame_post_draw
	if closing:return
	if loader.start(_read_scene)!=OK:
		_failed("无法读取校园场景，请检查游戏文件")
		return
	menu.target=.15
	while loader.is_alive():await get_tree().process_frame
	var scene:=loader.wait_to_finish() as PackedScene
	if closing:return
	if not scene or not scene.can_instantiate():
		_failed("无法创建校园场景")
		return
	menu.stage=1
	menu.target=.37
	await get_tree().process_frame
	if closing:return
	game=scene.instantiate()
	game.process_mode=Node.PROCESS_MODE_PAUSABLE
	game.staged=true
	game.waiting_for_intro=true
	add_child(game)
	while not game.ready_to_play:
		if game.town.build_error!="":
			_failed(game.town.build_error)
			return
		menu.target=.37+.58*game.build_progress
		if game.build_progress>.7:menu.stage=2
		await get_tree().process_frame
	if closing:return
	prefs.apply_to_game(game)
	if game.audio:game.audio.music_changed.connect(prefs.set_music)
	menu.stage=3
	menu.target=.97
	# First draw compiles any platform-specific shader variants behind the cover.
	for frame in 4:await RenderingServer.frame_post_draw
	menu.target=1.
	while menu.progress<.999 or menu.page!="loading":await get_tree().process_frame
	await get_tree().create_timer(.18).timeout
	_reveal(.76)

func _reveal(duration:float):
	if closing:return
	busy=true
	var t:=create_tween().set_parallel().set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	t.tween_property(menu,"modulate:a",0.,duration)
	t.tween_property(game.hud,"modulate:a",1.,duration)
	if is_instance_valid(ambience):
		t.tween_property(ambience,"volume_db",-65.,duration)
	await t.finished
	if closing:return
	if is_instance_valid(ambience):ambience.queue_free()
	menu.hide()
	get_tree().paused=false
	game.waiting_for_intro=false
	if not checking and get_window().has_focus():Input.mouse_mode=Input.MOUSE_MODE_CAPTURED
	playing=true
	busy=false
