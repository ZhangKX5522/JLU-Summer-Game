extends SceneTree
## Regenerate four clean prints from the shipped 3D scene. Run at 1600 x 900.
func _initialize():run.call_deferred()
func run():
	if not OS.get_cmdline_user_args().has("--check") or DisplayServer.get_name()=="headless":quit(2);return
	var output=OS.get_cmdline_user_args()[1]
	DirAccess.make_dir_recursive_absolute(output)
	var g=load("res://campus.tscn").instantiate()
	root.add_child(g)
	for i in 22:await process_frame
	g.photo.enter()
	g.photo.hide()
	g.photo.set_process(false)
	g.climate.rate=0.
	var cam=g.cam
	var letters=load("res://ui/folio/letters.gd").LETTERS
	for n in letters.size():
		var d=letters[n]
		cam.position=d[2]
		cam.look_at(d[3])
		cam.fov=d[4]
		print(n," terrain ",g.town.level(cam.position)," vs ",cam.position.y)
		g.photo._stream()
		g.climate.season=d[5]
		g.climate.hour=[16.16,7.65,16.4,18.14][n]
		g.climate.weather=2 if not n else 0
		g.climate.settle_shutter()
		for i in 16:await process_frame
		await RenderingServer.frame_post_draw
		root.get_texture().get_image().save_jpg(output+"/letter%d.jpg"%n,.95)
	g.queue_free()
	for i in 8:await process_frame
	quit()
