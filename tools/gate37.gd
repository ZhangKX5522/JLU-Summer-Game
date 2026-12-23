extends SceneTree
## Use real time (--max-fps 60) so the audio mixer can drain on exit.
## Run with a graphical Godot host and
## -- --check --menu-test --expect-locked (or --expect-open).
## Standalone so --main-pack can exercise the exported scripts directly.
const ACTIONS=["continue_after","after_sun","after_rain","after_life","after_wheels"]
var app
var menu
var closed:=false
var checks:=0
var folder:String
var accepted:Array[String]=[]

func _initialize():
	var args:=OS.get_cmdline_user_args()
	if args.has("--verify-public") and DisplayServer.get_name()=="headless":
		# Official archives must stay locked under a debug host, even if the
		# host's user is authorised to run the local development build.
		var title=load("res://ui/foyer.gd").new()
		var ok:bool=OS.has_feature("campus_public") and title.locked() and not title.after_allowed()
		title.free()
		if ok:print("GATE37 public menu locked")
		quit(0 if ok else 1)
		return
	closed=args.has("--expect-locked")
	if closed==args.has("--expect-open") or not args.has("--check") or not args.has("--menu-test") or DisplayServer.get_name()=="headless":
		printerr("Use a graphical run and -- --check --menu-test with exactly one of --expect-locked or --expect-open")
		quit(2)
		return
	run.call_deferred()

func check(ok:bool,description:String)->bool:
	checks+=1
	if not ok:
		push_error("GATE37 "+description)
		quit(1)
	return ok

func frames(n:int):
	for i in n:await process_frame

func page(id:String):
	for i in 240:
		await process_frame
		if menu.visible and menu.page==id and menu.next=="" and menu.menu_opacity>=1. and not app.busy:return
	check(false,"waiting for "+id+", got "+menu.page)

func playing():
	for i in 1200:
		await process_frame
		if app.playing and not app.busy and not paused and not menu.visible:
			await frames(10)
			return
	check(false,"loading stalled on "+menu.page)

func capture(id:String):
	for i in 3:await RenderingServer.frame_post_draw
	var image:=root.get_texture().get_image()
	check(image.save_jpg(folder.path_join(id+".jpg"),.96)==OK,"screenshot "+id)

func key(k:Key):
	for down in [true,false]:
		var e:=InputEventKey.new()
		e.keycode=k
		e.physical_keycode=k
		e.pressed=down
		root.push_input(e,true)

func point_at(row:int,click:=false):
	# Viewport coordinates, including padding on wider or taller displays.
	var scale_ui:=minf(menu.size.x/1920.,menu.size.y/1080.)
	var pos:Vector2=(menu.size-menu.FIELD.size*scale_ui)*.5+menu.rect_for(row).get_center()*scale_ui
	var motion:=InputEventMouseMotion.new()
	motion.position=pos
	root.push_input(motion,true)
	if not click:return
	for down in [true,false]:
		var button:=InputEventMouseButton.new()
		button.button_index=MOUSE_BUTTON_LEFT
		button.position=pos
		button.pressed=down
		root.push_input(button,true)

func still_home(reason:String)->bool:
	return check(menu.visible and menu.page=="home" and menu.next=="" and not menu.after and not app.busy
		and not app.playing and not app.session and not app.game and accepted.is_empty(),reason)

func blocked_entries():
	point_at(1,true)
	if not still_home("clicked disabled entry") or not check(menu.focus==0,"click moved focus"):return
	for k in [KEY_ENTER,KEY_KP_ENTER,KEY_SPACE]:
		# Stale focus must not activate the disabled item or its neighbours.
		menu.focus=1
		key(k)
		if not still_home("stale focus "+str(k)):return
	menu.focus=0
	menu.to_page("after")
	if not still_home("to_page bypass"):return
	for action in ACTIONS:
		menu.play(action)
		if not still_home("play bypass "+action):return
		app._activate(action)
		if not still_home("arrival bypass "+action):return

func pause_game():
	key(KEY_ESCAPE)
	await page("home")
	check(paused and menu.paused and not menu.locked(),"pause rows must remain active")

func return_to_title():
	await pause_game()
	key(KEY_DOWN)
	check(menu.focus==1,"pause settings reachable")
	key(KEY_DOWN)
	key(KEY_ENTER)
	await page("confirm")
	key(KEY_RIGHT)
	key(KEY_ENTER)
	await page("home")
	check(not paused and not menu.paused and not app.playing and not app.session,"title reset")
	check(menu.locked()==closed and menu.can_continue!=closed,"returned title access and existing save")

func roam():
	point_at(0,true)
	await playing()
	check(not app.session and not app.game.session and not app.game.trip and not menu.after,"standalone roam")
	await capture("roam")
	key(KEY_M)
	await frames(3)
	check(app.game.atlas.visible,"roam map")
	key(KEY_ESCAPE)
	await frames(3)
	check(not app.game.atlas.visible and not paused,"close map")
	await pause_game()
	await capture("pause")
	point_at(1,true)
	await page("options")
	check(paused and app.game!=null,"settings while paused")
	key(KEY_ESCAPE)
	await page("home")
	key(KEY_ESCAPE)
	await playing()
	await return_to_title()

func campus_circle():
	point_at(1,true)
	await page("after")
	check(menu.after_choice(0)=="continue_after","existing save reachable")
	key(KEY_ESCAPE)
	await page("home")
	key(KEY_DOWN)
	key(KEY_ENTER)
	await page("after")
	for i in menu.count()-2:key(KEY_DOWN)
	check(menu.after_choice(menu.focus)=="after_life","campus circle selected")
	await frames(18)
	await capture("chapter")
	key(KEY_ENTER)
	await page("confirm")
	key(KEY_RIGHT)
	key(KEY_ENTER)
	await playing()
	check(app.session!=null and app.session.d.community.focus and app.session.weapons!=null,"campus circle loaded")
	await capture("circle")
	await return_to_title()

func run():
	var script_path:=ProjectSettings.globalize_path(get_script().resource_path)
	folder=script_path.get_base_dir().path_join("../qa/v37/").simplify_path().path_join("locked" if closed else "open")
	if not check(DirAccess.make_dir_recursive_absolute(folder)==OK,"create "+folder):return
	print("GATE37 captures ",folder)
	# Plant a valid save before the first frame so a leaked Continue entry
	# cannot be masked by an empty save directory. Never use a player slot.
	var campaign=load("res://after/session.gd")
	var sample=campaign.new()
	var path:String=sample.slot.path
	if not check(path.simplify_path().trim_suffix("/").ends_with("/qa/v32/saves/%d"%OS.get_process_id()),"isolated slot "+path):return
	var data:Dictionary=campaign.defaults()
	data.album=str(OS.get_process_id())
	if not check(sample.slot.write(data),"seed save"):return
	var saved:=FileAccess.get_file_as_bytes(path+"save.bin")
	app=load("res://arrival.tscn").instantiate()
	root.add_child(app)
	menu=app.menu
	menu.accepted.connect(func(action:String):accepted.append(action))
	await page("home")
	if not check(menu.count()==4 and menu.locked()==closed and menu.can_continue!=closed,"initial title and saved game"):return
	await frames(42)
	await capture("home")
	key(KEY_DOWN)
	check(menu.focus==(2 if closed else 1),"down")
	key(KEY_UP)
	check(menu.focus==0,"up")
	key(KEY_TAB)
	check(menu.focus==(2 if closed else 1),"tab")
	key(KEY_UP)
	point_at(1)
	check(menu.focus==(0 if closed else 1),"hover")
	if closed:blocked_entries()
	point_at(2,true)
	await page("options")
	key(KEY_ESCAPE)
	await page("home")
	await roam()
	check(FileAccess.get_file_as_bytes(path+"save.bin")==saved,"roam preserved previous campaign")
	if not closed:await campus_circle()
	# Exit through the normal confirmation and let arrival drain its audio.
	key(KEY_ESCAPE)
	await page("confirm")
	key(KEY_RIGHT)
	key(KEY_ENTER)
	if not check(app.closing,"exit confirmation"):return
	print("GATE37 ",checks," checks passed, locked=",closed)
