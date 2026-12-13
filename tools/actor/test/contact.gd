extends SceneTree
func _init() -> void: call_deferred("run")
func run() -> void:
	var world=Node3D.new()
	root.add_child(world)
	var camera=Camera3D.new()
	world.add_child(camera)
	camera.projection=Camera3D.PROJECTION_ORTHOGONAL
	camera.size=2.13
	camera.position=Vector3(0,1.18,5.8)
	camera.look_at(Vector3(0,.905,0))
	camera.make_current()
	var light=DirectionalLight3D.new()
	world.add_child(light)
	light.position=Vector3(2.0,3.2,1.9)
	light.light_energy=.98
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
	var B=preload("res://street/bike.gd")
	var C=preload("res://street/bench.gd")
	var students=[]
	for j in 2:
		var pivot:=Node3D.new()
		world.add_child(pivot)
		pivot.position.x=-1.08+2.16*j
		var h=M.new()
		pivot.add_child(h)
		var b=B.new()
		pivot.add_child(b)
		var c=C.new()
		pivot.add_child(c)
		students.append([pivot,h,b,c])
	var n=0
	for q in [["ride",0.,0.,2.],["ride",0.,1.57,2.],["ride",0.,3.14,2.],["ride",0.,4.71,2.],["mount",.32,3.14,0.],["mount",.48,3.14,0.],["mount",.68,3.14,0.],["mount",.82,3.14,0.],["sit",1.,0.,0.],["sit",.55,0.,0.],["sit",.14,0.,0.],["mount",.53,3.14,0.],["mount",.59,3.14,0.],["mount",.632,3.14,0.]]:
		for j in 2:
			var x=students[j]
			var h=x[1]
			x[0].rotation.y=1.57 if j==0 else (.85 if n <4 or n>7 else -.55)
			x[2].visible=q[0]!="sit";x[3].visible=not x[2].visible
			x[2].roll(0,q[2],0,q[0]!="ride")
			h.position=Vector3(-.64,0.,.1)*(1.-smoothstep(0.,1.,q[1])) if q[0]=="mount" else Vector3.ZERO
			if q[0]=="sit":
				h.position.z=-.275*(1.-smoothstep(0.,.39,q[1]))
			h.pose(q[0],q[1],q[2],q[3],0.,0.,1.0)
		for k in 3:await process_frame
		await RenderingServer.frame_post_draw
		root.get_texture().get_image().save_png("res://frame_%02d.png"%(20+n))
		n+=1
	quit()
