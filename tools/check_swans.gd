extends SceneTree
## Godot --path game -s "$PWD/tools/check_swans.gd" -- --check
## --headless checks both paths without opening a window.
func _initialize():run.call_deferred()

func run():
	var game=load("res://campus.tscn").instantiate()
	root.add_child(game)
	for i in 120:
		if game.ready_to_play:break
		await physics_frame
	game.set_physics_process(false)
	var pond=game.town
	var pair=pond.swans
	pair.set_process(false)
	var errors:=0
	var gap:=100.
	for j in 720:
		var t:=j*TAU/(720.*.031)
		gap=minf(gap,pair.route(t,0).distance_to(pair.route(t,1)))
		for i in 2:
			var p:Vector3=pair.route(t,i)
			if pond.surface(p)!=6:errors+=1
			for k in 12:
				var q:=p+Vector3(0,0,2.).rotated(Vector3.UP,k*TAU/12.)
				if pond.surface(q)!=6 or absf(pond.level(q)-p.y)>.025:errors+=1
	if gap<1.7:errors+=1
	game.climate.hour=12.
	game.climate.season=3
	game.climate.apply(0.,true)
	if pair.visible:errors+=1
	game.climate.season=1
	game.climate.hour=0.
	game.climate.apply(0.,true)
	if pair.visible:errors+=1
	game.climate.season=2
	game.climate.hour=15.6
	game.climate.rate=0.
	game.climate.apply(0.,true)
	if not pair.visible:errors+=1
	print("Swan route errors ",errors," minimum separation ",gap)
	if DisplayServer.get_name()!="headless":
		game.hud.hide()
		var folder:=ProjectSettings.globalize_path("res://../qa/v20/swans/")
		DirAccess.make_dir_recursive_absolute(folder)
		for frame in [0,1,2]:
			pair.seek([0.,4.,11.][frame])
			game.cam.position=[Vector3(102,2.15,-615.5),Vector3(104.3,1.75,-614.2),Vector3(105.5,1.55,-615.5)][frame]
			var center:Vector3=(pair.route(pair.elapsed,0)+pair.route(pair.elapsed,1))*.5
			game.cam.look_at(center+Vector3.UP*.32)
			game.cam.fov=[19.,22.,20.][frame]
			game.trees.update_view(game.cam.position)
			game.town.meadow.follow(game.cam.position)
			for j in 5:await RenderingServer.frame_post_draw
			var image:=root.get_texture().get_image()
			image.save_png(folder+"qing-%d.png"%frame)
		for stream in game.find_children("*","AudioStreamPlayer",true,false):stream.stop()
		await create_timer(.22).timeout
	game.queue_free()
	await create_timer(.25).timeout
	quit(1 if errors else 0)
