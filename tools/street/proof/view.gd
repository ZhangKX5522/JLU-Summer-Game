extends SceneTree
const BIKE = preload("res://street/bike.gd")
const SEAT = preload("res://street/bench.gd")
func _initialize():
	call_deferred("view")
func view():
	var bike := BIKE.new()
	var bench := SEAT.new()
	root.add_child(bike)
	root.add_child(bench)
	bike.roll(0.42,0.77,-0.09,true)
	bench.position = Vector3(-1.4,0,0)
	bench.rotation.y = -PI/2
	print("MODEL BIKE ",bike._model," ",bike._front," ",bike._right.global_position," / ",bike._rear.mesh.surface_get_material(0).resource_path)
	print("MAT ",bike._rear.mesh.surface_get_material(0).albedo_texture.get_width())
	if DisplayServer.get_name() == "headless":
		quit()
		return
	var ground = MeshInstance3D.new()
	ground.mesh = PlaneMesh.new()
	ground.mesh.size=Vector2(40,40)
	ground.material_override=StandardMaterial3D.new()
	ground.material_override.albedo_color = Color(0.55,0.53,0.48)
	root.add_child(ground)
	var sun := DirectionalLight3D.new()
	sun.light_energy = 2.8
	sun.shadow_enabled = true
	sun.rotation = Vector3(deg_to_rad(-47),deg_to_rad(63),0)
	root.add_child(sun)
	var world = WorldEnvironment.new()
	var e = Environment.new()
	e.background_mode=Environment.BG_COLOR
	e.background_color=Color("#90aec3")
	e.ambient_light_source=Environment.AMBIENT_SOURCE_COLOR
	e.ambient_light_color=Color("#c2d7fc")
	e.ambient_light_energy=.76
	e.ssao_enabled=true
	world.environment=e
	root.add_child(world)
	var cam=Camera3D.new()
	cam.fov=37
	root.add_child(cam)
	cam.make_current()
	var tests=[
		[Vector3(2.65,1.5,.97),Vector3(0,.56,0)],
		[Vector3(-2.5,1.11,-1.37),Vector3(0,.55,0)],
		[Vector3(.65,1.35,1.),Vector3(0,.623,.37)],
		[Vector3(1.5,1.77,1.67),Vector3(-1.4,.45,.07)],
		[Vector3(0.25,1.62,.06),Vector3(0,1.,-.44)],
		[Vector3(-.72,.93,-1.7),Vector3(0,.83,-.55)],
		[Vector3(0,1.1,22),Vector3(0,.84,0)],
		[Vector3(-1.6,1.85,.18),Vector3(0,.59,0)],
	]
	for j in len(tests):
		bench.visible = j in [0,3]
		bike.visible = j != 3
		cam.global_position = tests[j][0]
		cam.look_at(tests[j][1])
		for i in 4:
			await process_frame
		await RenderingServer.frame_post_draw
		var im = root.get_texture().get_image()
		im.resize(1200,760)
		im.save_jpg(ProjectSettings.globalize_path("res://../result%s.jpg"%j),.94)
	quit()
