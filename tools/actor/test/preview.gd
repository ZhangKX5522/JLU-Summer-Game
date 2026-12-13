extends SceneTree
func _init() -> void: call_deferred("run")
func run() -> void:
	var world=Node3D.new()
	root.add_child(world)
	var camera=Camera3D.new()
	world.add_child(camera)
	camera.projection=Camera3D.PROJECTION_ORTHOGONAL
	camera.size=2.12
	camera.position=Vector3(0,1.,4.5)
	camera.look_at(Vector3(0,.928,0))
	camera.make_current()
	var light=DirectionalLight3D.new()
	world.add_child(light)
	light.position=Vector3(2.0,3.2,1.9)
	light.light_energy=.945
	light.look_at(Vector3.ZERO)
	light.shadow_enabled=true
	var env=Environment.new()
	env.background_mode=Environment.BG_COLOR
	env.background_color=Color("9db1bb")
	env.ambient_light_source=Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color=Color("#d3dfeb")
	env.ambient_light_energy=.531
	env.tonemap_mode=Environment.TONE_MAPPER_LINEAR
	camera.environment=env
	var ground=MeshInstance3D.new()
	ground.mesh=PlaneMesh.new()
	ground.mesh.size=Vector2(21,21)
	ground.material_override=StandardMaterial3D.new()
	ground.material_override.albedo_color=Color("#969598")
	world.add_child(ground)
	var M=preload("res://actor/student.gd")
	var students=[]
	for j in 3:
		var h=M.new()
		world.add_child(h)
		h.position.x=(j-1)*.978
		students.append(h)
	var n=0
	for q in [["walk",0.,0.,0.],["walk",0.,.09,2.2],["walk",0.,2.57,5.2],["sit",1.,0.,0.],["ride",0.,2.,2.],["scan",.48,1.,0.],["sit",.51,0.,0.],["mount",.499,1.,0.],["walk",0.,.26,1.8]]:
		for j in 3:
			var h=students[j]
			h.rotation.y=[3.14,1.57,.18][j]
			h.pose(q[0],q[1],q[2],q[3],0.,0.,1.0)
		for k in 3:await process_frame
		await RenderingServer.frame_post_draw
		var im=root.get_texture().get_image()
		im.save_png("res://frame_%02d.png"%n)
		n+=1
	quit()
