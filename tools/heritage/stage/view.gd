extends SceneTree
const Model := preload("res://heritage/gates.gd")
var src:=Model.new()
func _initialize() -> void:
	call_deferred("test")
func test():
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
	sun.look_at(-Vector3(.73,.41,.55),Vector3.UP)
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
	var points=[
	[0,Vector3(-1.,1.89,10.),Vector3(0,1.41,0),39.],
	[0,Vector3(-2.3,1.66,2.87),Vector3(-1.04,1.39,1.102),46.],
	[0,Vector3(6.68,3.31,5.18),Vector3(1.1,1.31,0),47.],
	[1,Vector3(1.5,2.9,16.),Vector3(0,1.6,0),40.],
	[1,Vector3(-7.67,2.47,5.),Vector3(-2.4,1.49,0),43.],
	[0,Vector3(0,1.7,22.),Vector3(0,1.36,0),34.]]
	for i in points.size():
		var row=points[i]
		var here=src.get_child(row[0])
		ground.position=here.position
		ground.position.y=.24 if row[0]==0 else .019
		ground.material_override.albedo_color=Color("7b8846") if row[0]==0 else Color("626468")
		cam.fov=row[3]
		cam.position=here.to_global(row[1])
		cam.look_at(here.to_global(row[2]))
		for k in 5:await process_frame
		await RenderingServer.frame_post_draw
		var im=root.get_texture().get_image()
		im.resize(1024,650)
		im.save_jpg(ProjectSettings.globalize_path("res://../a%d.jpg"%i),.945)
	quit()
