extends SceneTree
## Reproducible close-ups through the game's actual camera.
const Visitor=preload("res://actor/visitor.gd")
const VIEWS={
	"gate":[Visitor.WALK,54,1,9.81,0,Vector3(1.36,1.34,-5.14),1.02,32.],
	"rain":[Visitor.WALK,54,1,9.81,1,Vector3(-1.32,1.36,-4.64),1.07,34.],
	"read":[Visitor.READ,-1,1,15.61,0,Vector3(1.71,1.34,-2.16),.79,34.],
	"phone":[Visitor.PHONE,0,1,17.71,0,Vector3(-1.45,1.44,-2.83),1.15,36.],
	"run":[Visitor.RUN,8,1,6.83,0,Vector3(2.7,1.28,-4.15),.91,27.],
	"bike":[Visitor.RIDE,6,1,9.91,0,Vector3(3.62,1.15,-1.26),.86,32.],
	"court":[Visitor.DRIBBLE,10,1,17.53,0,Vector3(2.05,1.11,-3.97),.86,29.],
	"winter":[Visitor.WALK,54,3,9.9,2,Vector3(2.17,1.45,-2.4),1.21,28.],
	"back":[Visitor.WALK,2,1,21.53,0,Vector3(1.,1.51,4.79),1.16,28.],
	"meal":[Visitor.WALK,12,0,11.92,0,Vector3(3.,1.52,-5.89),1.39,28.],
	"book":[Visitor.READ,-1,1,17.73,0,Vector3(-.89,1.41,-1.81),.86,32.],
	"front":[Visitor.WALK,0,1,15.27,0,Vector3(.61,1.64,-1.79),1.42,27.],
	"rear":[Visitor.WALK,0,1,15.27,0,Vector3(1.64,1.5,2.28),1.25,32.]
}
func _initialize():run.call_deferred()
func run():
	var args=OS.get_cmdline_user_args()
	var directory=ProjectSettings.globalize_path("res://../qa/v22/life/")
	DirAccess.make_dir_recursive_absolute(directory)
	var game=load("res://campus.tscn").instantiate()
	root.add_child(game)
	while not game.ready_to_play:await process_frame
	await physics_frame
	game.climate.rate=0.
	game.photo.enter()
	game.photo.clean=true
	game.photo.hide()
	game.photo.set_process(false)
	game.extras.show()
	for key in VIEWS:
		if args.size()>1 and not key in args:continue
		game.extras._clock=2.27 if key=="winter" else 1.01
		var v=VIEWS[key]
		var focus
		for w in game.extras._walkers:
			if w.role==v[0] and w.pin==v[1] and (w.role!=Visitor.WALK or w.member<0.):
				if key=="book" and w.center.distance_to(Vector3(55,1,-788))>5.:continue
				focus=w
				break
		if focus==null:print("No focus ",key);continue
		var transform=focus.sample(game.extras._clock*focus.speed+focus.offset)
		var p=transform.origin
		p.y=game.town.level(p)
		var camera=game.cam
		camera.position=p+transform.basis*v[5]
		camera.look_at(p+Vector3.UP*v[6]+transform.basis.x*(.45 if focus.member<0. else 0.))
		camera.fov=v[7]
		game.trees.update_view(camera.position)
		game.town.meadow.follow(camera.position)
		game.climate.season=v[2]
		game.climate.hour=v[3]
		game.climate.weather=v[4]
		game.climate.apply(0.,true)
		game.extras.update_local(.016,camera.position,game.town)
		print(key," actor ",focus.index," at ",p," cam ",camera.position," fov ",camera.fov," visible ",focus.student!=null)
		for i in 5:await process_frame
		await RenderingServer.frame_post_draw
		root.get_texture().get_image().save_png(directory+key+".png")
	game.queue_free()
	await create_timer(.4).timeout
	quit()
