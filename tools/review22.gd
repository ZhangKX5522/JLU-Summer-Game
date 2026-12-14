extends SceneTree
## Render a reproducible selection of views through the game's live camera.
## Pose list uses Blender XYZ and degrees, matching tools/landmarks.gd.
const WORLD={
 "poster":[1,18.33,0,[26.,114.,9.48,-1.,168.,19.8,40.]],
 "cover":[1,18.32,0,[34.,96.,9.41,4.,156.,20.2,37.]],
 "prom":[1,18.38,0,[45.,786.,1.86,77.,771.,3.6,40.]],
 "rays":[1,18.43,0,[49.,789.,1.31,78.,781.,3.72,37.]],
 "waterfront":[2,15.67,0,[56.7,620.,2.45,86.,627.,1.38,43.]],
 "flowers":[0,16.89,0,[-850.8,623.,1.37,-861.,633.,3.,41.]],
 "gold":[2,15.8,0,[104.,796.4,1.23,74.,799.8,3.,36.]],
 "portico":[1,18.24,0,[27.,112.,9.11,7.,176.,20.,40.]],
 "library21":[1,19.9,0,[-929.37,1043.72,7.21,-925.53,1046.8,7.15,57.]],
 "dingxin":[2,18.7,0,[1.3,239.55,12.82,0.,235.08,12.84,59.]],
 "rack":[0,10.4,0,[-54.2,998.2,1.72,-58.9,994.1,.93,50.]],
 "rock":[1,17.97,0,[47.,784.,1.68,75.,770.,.65,41.]],
 "classchange":[2,9.75,0,[120.,796.,1.6,70.,800.,1.65,39.]],
 "court":[1,16.85,0,[-125.96,710.,1.5,-125.96,702.37,1.,33.]],
 "clearing":[1,18.49,0,[120.,796.,1.6,70.,800.,1.65,42.]],
 "crossing":[1,7.76,1,[120.,796.,1.6,70.,800.,1.65,34.]],
 "early":[1,5.,0,[110.,610.,1.46,57.,575.,6.,41.]],
 "backlit":[1,18.39,0,[45.,786.,1.87,81.,777.,4.,41.]]
}
func _initialize():
	run.call_deferred()

func run():
	var args:=OS.get_cmdline_user_args()
	if args.is_empty() or args[0]!="--check" or DisplayServer.get_name()=="headless":
		push_error("Use a graphical window and -- --check <folder> [views...]")
		quit(2)
		return
	var pass_name:=args[1] if args.size()>=2 else "review"
	var output:=ProjectSettings.globalize_path("res://../qa/v22/"+pass_name+"/")
	DirAccess.make_dir_recursive_absolute(output)
	var game=load("res://campus.tscn").instantiate()
	root.add_child(game)
	for i in 24:await process_frame
	if not game.ready_to_play:quit(1);return
	game.climate.rate=0.
	game.photo.enter()
	game.photo.clean=true
	game.photo.hide()
	game.photo.set_process(false)
	game.town.swans.set_process(false)
	game.town.swans.seek(4.)
	var views=load(ProjectSettings.globalize_path("res://../tools/review20.gd")).VIEWS.duplicate()
	views.merge(WORLD)
	for label in views:
		if args.size()>2 and not args.has(label):continue
		var take=views[label]
		var a=take[3]
		var cam:Camera3D=game.cam
		cam.position=Vector3(a[0],a[2],-a[1])
		var target=Vector3(a[3],a[5],-a[4])
		if not WORLD.has(label):cam.position.y+=game.town.Grade.at(cam.position)
		if not WORLD.has(label):target.y+=game.town.Grade.at(target)
		cam.look_at(target)
		cam.fov=a[6]
		game.photo.optics.dof_blur_far_enabled=label in ["detail","pair","spire"]
		game.photo.optics.dof_blur_far_distance=3.95 if label=="detail" else 7.
		game.photo.optics.dof_blur_far_transition=6. if label=="detail" else 14.
		game.photo.optics.dof_blur_amount=.165 if label=="detail" else .115
		game.trees.update_view(cam.position)
		game.town.meadow.follow(cam.position)
		game.climate.season=take[0]
		game.climate.hour=take[1]
		game.climate.weather=take[2]
		game.climate.apply(0.,true)
		if label=="clearing":
			game.climate.wetness=.91
			game.climate._clearing=.13
			game.climate.apply(0.)
		game.extras.visible=label in ["court","crossing","classchange"] or args.has("--actors")
		if game.extras.visible:
			game.extras.update_local(.016,cam.position,game.town)
		if label=="trail":
			for i in 16:
				game.tracks.record(game.town,Vector3(.26,8.,-296.+i*.664),PI,(i%2)*PI,"walk")
		for i in 13:await process_frame
		var start:=Time.get_ticks_usec()
		var n:=75 if args.has("--measure") else 8
		for i in n:await process_frame
		var fps:=snappedf(n*1.e6/(Time.get_ticks_usec()-start),.1)
		await RenderingServer.frame_post_draw
		var img:=root.get_texture().get_image()
		if img.save_png(output+label+".png")!=OK:quit(2);return
		if args.has("--gallery"):
			var gallery:=ProjectSettings.globalize_path("res://../docs/2.2/")
			DirAccess.make_dir_recursive_absolute(gallery)
			if img.save_jpg(gallery+label+".jpg",.929)!=OK:quit(2);return
		print(label," ",img.get_size()," ",fps," FPS  ",cam.position,"  sun ",game.climate.sun_dir)
	game.climate.set_process(false)
	game.set_physics_process(false)
	for kind in ["AudioStreamPlayer","AudioStreamPlayer3D"]:
		for voice in game.find_children("*",kind,true,false):voice.stop()
	await create_timer(.3).timeout
	game.queue_free()
	await create_timer(.33).timeout
	quit()
