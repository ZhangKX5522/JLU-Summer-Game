extends SceneTree
func _initialize():
	call_deferred("test")
func test():
	var main := Node3D.new()
	root.add_child(main)
	var env := Environment.new()
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_energy = .55
	env.ambient_light_color = Color("dbd0ff")
	env.tonemap_mode = Environment.TONE_MAPPER_ACES
	env.background_mode = Environment.BG_SKY
	var sky := Sky.new()
	sky.sky_material = ProceduralSkyMaterial.new()
	env.sky = sky
	env.fog_enabled = true
	env.fog_density = .002
	var light := DirectionalLight3D.new()
	light.light_color = Color("ffcb92")
	light.light_energy = 2.15
	light.shadow_enabled = true
	light.directional_shadow_max_distance = 92.
	main.add_child(light)
	light.look_at(Vector3(-.78,-.20,-.57),Vector3.UP)
	var camera := Camera3D.new()
	camera.environment = env
	main.add_child(camera)
	camera.current = true
	camera.fov = 60.
	var floor_m := MeshInstance3D.new()
	var floor_mesh := PlaneMesh.new()
	floor_mesh.size = Vector2(5000,5000)
	floor_m.mesh = floor_mesh
	var field := StandardMaterial3D.new()
	field.albedo_color = Color("7c8b4b")
	floor_m.material_override=field
	main.add_child(floor_m)
	var then := Time.get_ticks_msec()
	var grove = preload("res://nature/groves.gd").new()
	main.add_child(grove)
	print("initial ms ",Time.get_ticks_msec()-then)
	var spots := [
		[Vector3(54.1,1.6,-785.9),Vector3(58.,.92,-779.9)],
		[Vector3(16,1.7,-86),Vector3(78,6,-85)],
		[Vector3(21,1.7,-690),Vector3(-20,7,-682)],
		[Vector3(-605,1.7,-937),Vector3(-631,6,-936)],
		[Vector3(30,7,-735),Vector3(138,7,-720)],
		[Vector3(15,1.5,-88),Vector3(10,.67,-84)],
		[Vector3(13.3,1.24,-87),Vector3(11,.83,-86)]]
	for i in spots.size():
		var p: Vector3 = spots[i][0]
		camera.global_position=p
		camera.look_at(spots[i][1],Vector3.UP)
		then=Time.get_ticks_msec()
		grove.update_view(p)
		print("camera ",i," update ms ", Time.get_ticks_msec()-then," clear ",grove.tree_clear(p,.45))
		for frame in 4:await RenderingServer.frame_post_draw
		root.get_texture().get_image().save_png("res://../grove%d.png"%i)
		print("tris ",Performance.get_monitor(Performance.RENDER_TOTAL_PRIMITIVES_IN_FRAME)," calls ",Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME))
	quit()
