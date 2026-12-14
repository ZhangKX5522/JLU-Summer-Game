extends SceneTree
## Offline direction captures for local reflections in glass panes.
func _initialize():run.call_deferred()
func run():
	var g=load("res://campus.tscn").instantiate()
	root.add_child(g)
	for i in 20:await process_frame
	if not g.ready_to_play:
		quit(1)
		return
	g.set_physics_process(false)
	g.town.city.set_shader_parameter("bounce",0.)
	g.town.lake.set_shader_parameter("bounce",0.)
	g.town.shafts.enabled=false
	g.hero.visible=false
	g.hud.visible=false
	g.extras.visible=false
	g.street.visible=false
	var cam=g.cam
	cam.fov=90
	var spots=[Vector3(-83,4,-149),Vector3(0,4,-175),Vector3(84,4,-149),Vector3(114,4,-811),Vector3(0,4,-314),Vector3(144,4,-687),Vector3(-1070,4,-1001),Vector3(-610,4,-892),
		Vector3(-321.,4.,-967.),Vector3(-964.,4.,-1091.),Vector3(-905.,4.,-743.),Vector3(-1371.,4.,-1220.),
		Vector3(-1134.,5.,-915.),Vector3(-748.,4.,-1180.),Vector3(-520.,3.,-744.),Vector3(-179.,3.,-1010.)]
	var rows=spots.size()
	spots.append_array([Vector3(69.,.65,-715.),Vector3(84.,1.47,-599.),Vector3(-1365.8,.65,-1070.9)])
	var side=512
	var page=Image.create(side*4,side*spots.size(),false,Image.FORMAT_RGB8)
	for row in spots.size():
		cam.position=spots[row]+Vector3.UP*g.town.Grade.at(spots[row])
		g.trees.update_view(cam.position)
		g.town.meadow.follow(cam.position)
		for col in 4:
			cam.look_at(cam.position+[Vector3.BACK,Vector3.RIGHT,Vector3.FORWARD,Vector3.LEFT][col])
			for i in 3:await process_frame
			await RenderingServer.frame_post_draw
			var frame=root.get_texture().get_image()
			frame.convert(Image.FORMAT_RGB8)
			frame.resize(side,side,Image.INTERPOLATE_LANCZOS)
			page.blit_rect(frame,Rect2i(0,0,side,side),Vector2i(col,row)*side)
	page.get_region(Rect2i(0,0,side*4,side*rows)).save_jpg(ProjectSettings.globalize_path('res://world/local_sky.jpg'),.958)
	page.get_region(Rect2i(0,side*rows,side*4,side*(spots.size()-rows))).save_jpg(ProjectSettings.globalize_path('res://world/waterline.jpg'),.967)
	print(page.get_size())
	g.queue_free()
	await create_timer(.42).timeout
	quit()
