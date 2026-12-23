extends SceneTree
const Exposure=preload("res://ui/folio/exposure.gd")
const Letters=preload("res://ui/folio/letters.gd")
const SHOTS=[
	[-4,9.9,-109,.21,27.14,-174,47],[-957,12,-1014,-925,14,-1044,48],
	[-971.2,2.1,-1166.4,-958,5.2,-1186,42],[110,2.1,-805,116.5,5.85,-823.5,48],
	[-441,17,-892,-446,15,-945,53],[-1339,2.8,-1114,-1365,4,-1071,36],
	[-470,2.05,-763,-447.4,4.32,-763.1,47],[105,2.569,-631,95,3.7,-649,44],
	[-841.6,2.2,-584.9,-821.3,4.7,-593.4,44],[76.7,7.6237,-412,70.25,7.14,-415.8,47],
	[156.9,9.141,-471.3,178,16.28,-483,47],[-1095,16,-1110,-1070,36,-1173,40],
	[-851.6,2.2,-791.17,-888.81,6.4,-799.21,39],[-849,4.1,-742,-877,11.1,-714,49],
	[-1089.542,2.,-1038.094,-1067.797,3.55,-1023.844,47],[-467.3,2.1,-674,-464.9,4.45,-688.94,54],
	[77.5,1.78,-643.6,59,1.44,-643.4,47]]
func _initialize():run.call_deferred()
func run():
	if not "--check" in OS.get_cmdline_user_args() or DisplayServer.get_name()=="headless":quit(2);return
	var dir=OS.get_cmdline_user_args()[1]+"/"
	var g=load("res://campus.tscn").instantiate()
	root.add_child(g)
	for i in 22:await process_frame
	g.photo.enter()
	g.photo.hide()
	g.photo.set_process(false)
	g.climate.rate=0.
	g.climate.season=1
	g.climate.hour=10.
	g.climate.settle_shutter()
	var cam=g.cam
	var test=Exposure.new()
	var bad=0
	for n in 20:
		if n<3:
			var d=Letters.LETTERS[[2,1,0][n]]
			cam.position=d[2]
			cam.look_at(d[3])
			cam.fov=d[4]
		else:
			var a=SHOTS[n-3]
			cam.position=Vector3(a[0],a[1],a[2])
			cam.look_at(Vector3(a[3],a[4],a[5]))
			cam.fov=a[6]
		g.photo._stream()
		for i in 4:await process_frame
		await RenderingServer.frame_post_draw
		var image=root.get_texture().get_image()
		test.proof=dir+"mask%02d"%n
		image.save_jpg(dir+"site%02d.jpg"%n)
		var found=await test.identify(g,image)
		print("site ",n," -> ",found)
		if found!=[n]:bad+=1
		if n==2:
			var copy=image.duplicate()
			copy.fill(Color.BLACK)
			test.proof=""
			if not (await test.identify(g,copy)).is_empty():bad+=1
			var wall=MeshInstance3D.new()
			wall.mesh=BoxMesh.new()
			wall.mesh.size=Vector3(14,10,.2)
			cam.add_child(wall)
			wall.position.z=-2.
			if 2 in await test.identify(g,image):bad+=1
			wall.queue_free()
			cam.rotate_y(PI)
			if 2 in await test.identify(g,image):bad+=1
	print("landmark errors ",bad)
	for kind in ["AudioStreamPlayer","AudioStreamPlayer3D"]:
		for player in g.find_children("*",kind,true,false):player.stop()
	await create_timer(.32).timeout
	g.queue_free()
	await create_timer(.32).timeout
	quit(int(bad>0))
