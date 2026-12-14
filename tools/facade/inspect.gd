extends SceneTree
func _initialize():
	show.call_deferred()

func show():
	var d=load("res://world/district.gd").new()
	root.add_child(d)
	var c=Camera3D.new()
	root.add_child(c)
	for s in [
		["central", Vector3(-964.97,1.85,-1091.42),Vector3(-951.35,3.35,-1082.09),45.],
		["rixin", Vector3(-336.41,1.85,-848.32),Vector3(-333.13,6.75,-868.41),54.],
		["tang", Vector3(-1137.51,1.85,-910.18),Vector3(-1146.83,4.35,-896.56),56.],
		["yifu", Vector3(-907.88,1.85,-740.15),Vector3(-905.29,3.35,-756.44),45.],
		["yifu_library", Vector3(-655.72,1.85,-763.73),Vector3(-658.30,3.35,-747.43),45.],
		["east", Vector3(-1398.27,1.85,-999.82),Vector3(-1407.16,3.35,-985.92),45.],
		["portico", Vector3(1.,1.84,-159.0),Vector3(.0,6.5,-187.),45.],
		["steps", Vector3(-5.9,1.77,-169.0),Vector3(1.,4.0,-181.),54.],
		["lobby", Vector3(-2.6,4.9,-183.4),Vector3(.6,5.85,-191),54.],
		["door", Vector3(-1.,4.9,-187.5),Vector3(.6,4.85,-191),49.],
		["library", Vector3(-99.2,1.86,-226.42),Vector3(-89.,2.55,-223.86),53.],
		["jingxin",Vector3(110,2.1,-805.),Vector3(116.5,5.85,-823.5),48.],
		["jingxin_door",Vector3(114.35,1.89,-819.0),Vector3(116.2,2.3,-823.5),55.],
		["glazing",Vector3(94.,2.2,-150.),Vector3(88.,3.9,-158.),57.],
		["flank",Vector3(82.,2.3,-144.),Vector3(89.,6.4,-158.),59.]]:
		if OS.get_cmdline_user_args().size()>0 and not OS.get_cmdline_user_args().has(s[0]):continue
		c.position=s[1]+Vector3.UP*d.Grade.at(s[1])
		c.look_at(s[2]+Vector3.UP*d.Grade.at(s[2]))
		c.fov=s[3]
		d.meadow.follow(c.position)
		for i in range(9):await process_frame
		await RenderingServer.frame_post_draw
		root.get_texture().get_image().save_png(get_script().resource_path.get_base_dir().path_join(s[0]+".png"))
		print(s[0]," ",Performance.get_monitor(Performance.RENDER_TOTAL_PRIMITIVES_IN_FRAME))
	c.queue_free()
	d.queue_free()
	await create_timer(.25).timeout
	quit()
