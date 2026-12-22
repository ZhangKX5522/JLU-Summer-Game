extends SceneTree
## Run with -- --check --menu-test so no player preferences or pointer state change.
var host
var errors:=0
var directory:String

func _initialize():
	run.call_deferred()

func ensure(ok:bool,what:String):
	if not ok:
		push_error(what)
		errors+=1

func key(code:Key):
	for down in [true,false]:
		var e=InputEventKey.new()
		e.pressed=down
		e.keycode=code
		e.physical_keycode=code
		root.push_input(e,true)

func click(point:Vector2):
	for down in [true,false]:
		var e:=InputEventMouseButton.new()
		e.button_index=MOUSE_BUTTON_LEFT
		e.pressed=down
		e.position=point
		root.push_input(e,true)

func snap(name:String):
	await RenderingServer.frame_post_draw
	var frame=root.get_texture().get_image()
	var bright=0.
	for x in 9:
		for y in 6:bright+=frame.get_pixel(frame.get_width()*(x+1)/10,frame.get_height()*(y+1)/7).get_luminance()
	ensure(bright>1.,"Unexpected black frame: "+name)
	frame.save_png(directory+name+".png")
	print(name," ",Time.get_ticks_msec()," ms ",host.menu.page," ",snappedf(host.menu.progress,.01))

func wait_page(name:String):
	for frame in 180:
		await process_frame
		if host.menu.page==name and host.menu.next=="" and host.menu.menu_opacity>=1.:return
	ensure(false,"Page not ready: "+name)

func run():
	var args=OS.get_cmdline_user_args()
	if not args.has("--check") or not args.has("--menu-test") or DisplayServer.get_name()=="headless":
		push_error("Use a window and -- --check --menu-test")
		quit(2)
		return
	directory=ProjectSettings.globalize_path("res://../qa/v16/entry/")
	DirAccess.make_dir_recursive_absolute(directory)
	host=load(ProjectSettings.get_setting("application/run/main_scene")).instantiate()
	root.add_child(host)
	await process_frame
	await snap("first")
	await wait_page("home")
	await create_timer(.72).timeout
	await snap("home")
	click(host.menu.rect_for(2).get_center())
	await wait_page("options")
	await snap("options")
	key(KEY_DOWN)
	key(KEY_LEFT)
	ensure(absf(root.scaling_3d_scale-.85)<.01,"Render scale")
	key(KEY_RIGHT)
	key(KEY_TAB)
	await wait_page("keys")
	await snap("keys")
	key(KEY_ENTER)
	key(KEY_A)
	ensure(host.menu.listening=="forward","Conflicting key")
	await snap("conflict")
	key(KEY_R)
	ensure(host.Bindings.code("forward")==KEY_R,"Remapping")
	key(KEY_HOME)
	await wait_page("confirm")
	await snap("confirm")
	key(KEY_RIGHT)
	key(KEY_ENTER)
	await wait_page("keys")
	ensure(host.Bindings.code("forward")==KEY_W,"Default keys")
	key(KEY_ESCAPE)
	await wait_page("home")
	key(KEY_ENTER)
	var loading_frames:=0
	var record:=0.
	var clock_start:=Time.get_ticks_msec()
	var peak:=0
	var last:=clock_start
	for frame in 1600:
		await process_frame
		var now:=Time.get_ticks_msec()
		peak=maxi(peak,now-last)
		last=now
		if host.menu.page=="loading":
			loading_frames+=1
			ensure(host.menu.progress>=record,"Progress reversal")
			record=host.menu.progress
			if loading_frames==14:await snap("loading")
			if loading_frames==36:await snap("loading2")
		if host.playing:break
	print("Entry time ",Time.get_ticks_msec()-clock_start,"ms loading frames ",loading_frames," max frame incl. capture ",peak,"ms")
	ensure(host.playing and record>=.99,"Launch")
	if not host.playing:
		quit(1)
		return
	await snap("campus")
	key(KEY_M)
	ensure(host.game.atlas.visible,"Open map")
	key(KEY_ESCAPE)
	ensure(not host.game.atlas.visible and not paused,"Map dismissed without pausing")
	key(KEY_ESCAPE)
	await wait_page("home")
	await create_timer(.14).timeout
	ensure(paused and host.menu.visible,"Pause")
	await snap("pause")
	key(KEY_DOWN)
	key(KEY_ENTER)
	await wait_page("options")
	await snap("paused_settings")
	key(KEY_ESCAPE)
	await wait_page("home")
	key(KEY_ESCAPE)
	await create_timer(.47).timeout
	ensure(not paused and not host.menu.visible,"Resume")
	key(KEY_B)
	ensure(not host.game.audio.music_enabled and host.prefs.values[4]==0,"Music toggle")
	host.queue_free()
	await create_timer(.4).timeout
	print("Arrival tests complete, failures ",errors)
	quit(1 if errors else 0)
