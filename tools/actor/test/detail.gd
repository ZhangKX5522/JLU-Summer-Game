extends SceneTree
func _init():call_deferred("run")
func run():
	var world:=Node3D.new()
	root.add_child(world)
	var camera=Camera3D.new()
	world.add_child(camera)
	camera.projection=Camera3D.PROJECTION_ORTHOGONAL
	camera.size=.754
	camera.position=Vector3(0,1.65,4)
	camera.look_at(Vector3(0,1.448,0))
	camera.make_current()
	var light=DirectionalLight3D.new()
	world.add_child(light)
	light.position=Vector3(2.0,4.2,2.3)
	light.light_color=Color("#ffedda")
	light.light_energy=.97
	light.look_at(Vector3.ZERO)
	light.shadow_enabled=true
	var env=Environment.new()
	env.background_mode=Environment.BG_COLOR
	env.background_color=Color("889698")
	env.ambient_light_source=Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color=Color("#d3dfeb")
	env.ambient_light_energy=.491
	camera.environment=env
	for i in range(3):
		var actor:=preload("res://actor/student.gd").new()
		world.add_child(actor)
		actor.position.x=(i-1)*.56
		actor.rotation.y=[PI+.23,1.95,-.38][i]
		actor.pose("walk",0.,0.,0.,0.,0.,1.)
	for k in 4:await process_frame
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png("res://detail.png")
	quit()
