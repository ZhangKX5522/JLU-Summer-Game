extends SceneTree
const Model := preload("res://heritage/gates.gd")
var src:=Model.new()
func _initialize() -> void:
	call_deferred("test")
func slab(origin: Vector3, size: Vector3, color: Color):
	var box:=MeshInstance3D.new()
	box.mesh=BoxMesh.new()
	box.mesh.size=size
	box.position=origin
	box.material_override=StandardMaterial3D.new()
	box.material_override.albedo_color=color
	root.add_child(box)
func test():
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path("res://../../../qa"))
	root.add_child(src)
	var ground=MeshInstance3D.new()
	ground.mesh=PlaneMesh.new()
	ground.mesh.size=Vector2(200,200)
	ground.material_override=StandardMaterial3D.new()
	ground.material_override.albedo_color=Color("7b8846")
	root.add_child(ground)
	var sun:=DirectionalLight3D.new()
	sun.light_color=Color("ffdaaa")
	sun.light_energy=1.71
	sun.shadow_enabled=true
	sun.shadow_bias=.042
	sun.shadow_normal_bias=1.18
	sun.directional_shadow_max_distance=121.
	sun.light_angular_distance=.48
	root.add_child(sun)
	sun.look_at(-Vector3(.71,.235,.61),Vector3.UP)
	var world=WorldEnvironment.new()
	var env=Environment.new()
	env.background_mode=Environment.BG_COLOR
	env.background_color=Color("a9d8ec")
	env.ambient_light_source=Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color=Color("cce4ff")
	env.ambient_light_energy=.472
	env.tonemap_mode=Environment.TONE_MAPPER_ACES
	env.tonemap_exposure=.895
	env.tonemap_white=6.9
	env.ssao_enabled=true
	env.ssao_radius=1.46
	env.ssao_intensity=2.3
	env.ssao_power=1.62
	env.ssao_detail=.62
	env.adjustment_enabled=true
	env.adjustment_saturation=1.064
	env.adjustment_contrast=1.065
	world.environment=env
	root.add_child(world)
	var cam=Camera3D.new()
	root.add_child(cam)
	cam.make_current()
	var road=preload("res://heritage/streetworks.gd").new()
	root.add_child(road)
	ground.position=Vector3(0,.036,-66)
	ground.material_override.albedo_color=Color("4c5052")
	slab(Vector3(0.,.009,-162.),Vector3(144.,.106,106.),Color("aba196"))
	slab(Vector3(0.,-.021,-104.),Vector3(338.,.124,10.),Color("444447"))
	slab(Vector3(26.,.002,-56.),Vector3(4.,.164,94.),Color("996148"))
	slab(Vector3(0.,.123,-121.),Vector3(27.,.284,10.),Color("749149"))
	slab(Vector3(0.,.123,-146.),Vector3(27.,.284,10.),Color("749149"))
	slab(Vector3(25.,1.146,-52.),Vector3(.23,2.124,.23),Color("37343b"))
	var points=[
		[Vector3(16.77,1.54,-83.7),Vector3(14.1,.04,-84.2),39.],
		[Vector3(17.56,1.25,-89.04),Vector3(16.65,.035,-89.8),43.],
		[Vector3(15.4,1.41,-86.3),Vector3(14.87,.11,-74.),54.],
		[Vector3(14.86,.76,-83.93),Vector3(14.24,.04,-84.2),58.],
		[Vector3(26.36,.79,-51.4),Vector3(25.,.17,-52.),45.],
		[Vector3(13.84,1.77,-107.42),Vector3(14.35,.2,-110.15),55.],
		[Vector3(16.23,1.58,-112.14),Vector3(13.86,.18,-117.34),53.]]
	for i in points.size():
		cam.position=points[i][0]
		cam.fov=points[i][2]
		cam.look_at(points[i][1])
		for k in 5:await process_frame
		await RenderingServer.frame_post_draw
		var im=root.get_texture().get_image()
		im.resize(880,558)
		im.save_jpg(ProjectSettings.globalize_path("res://../../../qa/paving_%d.jpg"%i),.95)
	quit()
