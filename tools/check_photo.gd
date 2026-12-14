extends SceneTree
## godot --headless --path game -s "$PWD/tools/check_photo.gd" -- --check
## Omit --headless to exercise the actual PNG encoder and inspect the two frames.
const Keys=preload("res://ui/bindings.gd")
var failures:=0
var game
var photo
var native:=DisplayServer.get_name()!="headless"

func _initialize():
	if not "--check" in OS.get_cmdline_user_args():
		push_error("Use -- --check to keep test images and settings isolated.")
		quit(2)
		return
	run.call_deferred()

func check(ok:bool,what:String):
	if not ok:
		push_error(what)
		failures+=1

func key(code:Key,pressed:bool)->InputEventKey:
	var e:=InputEventKey.new()
	e.keycode=code
	e.physical_keycode=code
	e.pressed=pressed
	return e

func tap(code:Key):
	root.push_input(key(code,true),true)
	root.push_input(key(code,false),true)

func click(panel:Vector2):
	for down in [true,false]:
		var e:=InputEventMouseButton.new()
		e.pressed=down
		e.button_index=MOUSE_BUTTON_LEFT
		e.position=photo._origin()+panel*photo._factor()
		root.push_input(e,true)

func slide(index:int,value:float):
	click(Vector2(28.+value*380.,photo.TRACKS[index]))

func run():
	var menu=preload("res://ui/navigation.gd").new()
	menu.page="keys"
	menu.handle(key(KEY_RIGHT,true))
	menu.handle(key(KEY_UP,true))
	check(menu.focus==Keys.ACTIONS.keys().find("folio"),"Wrap to journal at end of column")
	menu.handle(key(KEY_UP,true))
	check(menu.focus==Keys.ACTIONS.keys().find("photo"),"Photo is above journal")
	menu.handle(key(KEY_DOWN,true))
	menu.handle(key(KEY_DOWN,true))
	check(menu.focus==menu.KEY_ROWS,"Wrap to top of second key column")
	menu.free()
	game=load("res://campus.tscn").instantiate()
	root.add_child(game)
	for i in 120:
		if game.ready_to_play:break
		await physics_frame
	if not game.ready_to_play:
		push_error("Campus failed to start")
		quit(1)
		return
	photo=game.photo
	game.memories.book_path=photo._prepare_folder().path_join("test-journal.json")
	var climate=game.climate
	game.travel_to(Vector2(51.,786.),PI)
	var pose:Transform3D=game.cam.transform
	var angle:float=game.cam.fov
	var saved=game.cam.attributes
	var player:Vector3=game.avatar.position
	var before:float=game.clock
	tap(KEY_P)
	check(photo.active and not game.hud.visible and not game.hero.visible,"Open photo")
	tap(KEY_M)
	tap(KEY_E)
	check(not game.atlas.visible and not game.request,"Movement actions leaked")
	click(photo.BUTTONS.auto.get_center())
	check(not climate.auto_season,"Auto-season switch")
	click(Vector2(331,292))
	check(climate.weather!=2,"Snow accepted in summer")
	click(Vector2(368,229))
	click(Vector2(331,292))
	check(climate.weather==2 and climate.season==3,"Winter snow")
	click(Vector2(262,229))
	check(climate.weather==0 and climate.season==2,"Clear snow when leaving winter")
	click(Vector2(200,292))
	check(climate.weather==1,"Rain")
	slide(0,.5)
	slide(1,0.)
	check(absf(climate.hour-12.)<.02 and climate.rate==0.,"Noon, freeze roaming")
	slide(1,.5)
	check(is_equal_approx(climate.rate,3.),"Set roaming speed")
	var time:float=climate.hour
	tap(KEY_TAB)
	check(photo.tab==1,"Lens page")
	slide(2,.64)
	slide(3,.4)
	slide(4,.35)
	slide(5,.75)
	slide(6,.75)
	check(game.cam.fov<angle and is_equal_approx(climate.ev,1.),"Lens and exposure")
	check(game.cam.attributes.dof_blur_far_enabled and game.cam.attributes.dof_blur_near_enabled,"Depth of field")
	check(is_equal_approx(photo.roll,15.),"Roll")
	click(photo._local(photo.size*.5))
	await physics_frame
	await physics_frame
	check(not photo.focus_at.is_finite() and photo.depth>=.3,"Focus point")
	Input.parse_input_event(key(KEY_PAGEUP,true))
	Input.flush_buffered_events()
	for i in 5:await process_frame
	Input.parse_input_event(key(KEY_PAGEUP,false))
	Input.flush_buffered_events()
	check(game.cam.position.y>pose.origin.y,"Free camera ascent")
	check(game.avatar.position==player and game.clock==before and is_equal_approx(climate.hour,time),"Playback should be frozen")
	click(photo.BUTTONS.grid.get_center())
	click(photo.BUTTONS.people.get_center())
	check(photo.grid and game.hero.visible and game.extras.visible,"Viewfinder switches")
	click(photo.BUTTONS.people.get_center())
	tap(KEY_HOME)
	click(Vector2(64,102))
	check(game.cam.position==pose.origin and not game.cam.attributes.dof_blur_far_enabled,"Reset camera")
	tap(KEY_H)
	check(photo.clean and not game.hud.visible,"Clean view")
	tap(KEY_H)
	if native:
		climate.season=0
		climate.weather=0
		climate.hour=16.
		climate.apply(.016,true)
		photo.duration=0.
		for i in 6:await RenderingServer.frame_post_draw
		var panel:=root.get_texture().get_image()
		check(panel.save_png(photo._prepare_folder().path_join("panel.png"))==OK,"Panel screenshot")
		tap(KEY_ENTER)
		check(photo.saving and not photo.visible,"Hide panel while exporting")
		for i in 20:
			await process_frame
			if not photo.saving:break
		var image:=Image.load_from_file(photo.last_photo)
		check(photo.visible and image and image.get_size()==panel.get_size(),"PNG file size")
		if image and image.get_size()==panel.get_size():
			var spot:=Vector2i(panel.get_width()*.87,panel.get_height()*.845)
			check(image.get_pixelv(spot)!=panel.get_pixelv(spot),"Golden shutter button in the photo")
		print("Exported ",photo.last_photo)
		var standard:String=photo.last_photo
		click(Vector2(368,229))
		click(Vector2(331,292))
		var large:=key(KEY_ENTER,true)
		large.shift_pressed=true
		root.push_input(large,true)
		root.push_input(key(KEY_ENTER,false),true)
		check(climate.weights.w==1. and climate.air.y==1. and not game.town.gates.fountain.visible,"Settle winter before the shutter")
		for i in 26:
			await process_frame
			if not photo.saving:break
		var full:=Image.load_from_file(photo.last_photo)
		check(standard!=photo.last_photo and full and maxi(full.get_width(),full.get_height())>=2160,"Large capture")
		if full:
			var factor:=full.get_width()/float(panel.get_width())
			check(absf(panel.get_height()*factor-full.get_height())<2.,"Large photo framing")
			print("Large frame ",full.get_size()," ",photo.last_photo)
		check(root.get_camera_3d()==game.cam and photo.visible and not photo.saving,"Restore active viewport")
	tap(KEY_ESCAPE)
	check(not photo.active and game.hud.visible and game.hero.visible and game.extras.visible,"Close photo")
	check(game.cam.transform==pose and game.cam.fov==angle and game.cam.attributes==saved,"Restore original camera")
	check(game.climate.ev==0. and game.climate.rate==3. and not game.climate.auto_season,"Keep only environmental edits")
	tap(KEY_H)
	check(Keys.assign("photo",KEY_R)=="","Rebind camera")
	tap(KEY_P)
	check(not photo.active,"Old photo key active")
	tap(KEY_R)
	check(photo.active,"New photo key failed")
	tap(KEY_R)
	check(not photo.active and not game.hud.visible,"Restore hidden HUD")
	Keys.reset()
	if native:
		game.climate.set_process(false)
		for kind in ["AudioStreamPlayer","AudioStreamPlayer3D"]:
			for stream in game.find_children("*",kind,true,false):stream.stop()
		await create_timer(.22).timeout
	game.queue_free()
	await process_frame
	if native:await create_timer(.25).timeout
	print("Photo test failures ",failures)
	quit(1 if failures else 0)
