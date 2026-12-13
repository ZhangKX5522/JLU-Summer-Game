extends SceneTree

# Standalone detail test. Keep one tree and one bed in memory, leaving the
# source .res files untouched. The fixed lens makes the three levels comparable.
class Slope:
	extends RefCounted
	var visits := 0
	func rise(p: Vector3) -> float:
		visits += 1
		return .25+sin(.081*p.x)*.22*cos(p.z*.094)

class Plot:
	extends Node3D
	var town := Slope.new()

func _initialize() -> void:
	call_deferred("test")

func test() -> void:
	var plot := Plot.new()
	root.add_child(plot)
	var script = load("res://nature/groves.gd")
	var trees: Resource = script.TREE_BANK
	var garden: Resource = load("res://nature/garden.res")
	var old_pos: PackedFloat32Array = trees.get_meta("sites")
	var old_beds: Array = garden.get_meta("sectors")
	var first: PackedFloat32Array = old_beds[0][2]
	var orig_y := first[7]
	var original := script.new() as Node3D
	var start := Time.get_ticks_msec()
	plot.add_child(original)
	print("Terrain setup, ",plot.town.visits," calls, ",Time.get_ticks_msec()-start,"ms.")
	var total_positions := old_pos.size() >> 3
	for row: Array in old_beds:
		total_positions += row[2].size() >> 4
	assert(plot.town.visits == total_positions)
	var first_node := original.get_child(0).get_child(0) as MultiMeshInstance3D
	var p: Vector3 = old_beds[0][1]+Vector3(first[3],first[7],first[11])
	assert(abs(first_node.multimesh.get_instance_transform(0).origin.y-orig_y-plot.town.rise(p))<.0001)
	assert(is_equal_approx(first[7],orig_y))
	original.free()
	trees.set_meta("sites",PackedFloat32Array([0.,.016,0.,1.,1.,1.,.738,0.]))
	garden.set_meta("sectors",[])
	var grove = script.new()
	plot.add_child(grove)
	grove._material.set_shader_parameter("wind_strength",0.)
	var sun := DirectionalLight3D.new()
	sun.light_color = Color("ffe2b1")
	sun.light_energy=1.65
	sun.shadow_enabled=true
	sun.directional_shadow_max_distance=70.
	plot.add_child(sun)
	sun.look_at(Vector3(-.75,-.42,-.47))
	var env := Environment.new()
	env.background_mode=Environment.BG_COLOR
	env.background_color=Color("b9d4e0")
	env.ambient_light_source=Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_energy=.55
	env.ambient_light_color=Color("c9e2ff")
	env.tonemap_mode=Environment.TONE_MAPPER_ACES
	var camera := Camera3D.new()
	camera.environment=env
	plot.add_child(camera)
	camera.current=true
	camera.fov=58.
	camera.position=Vector3(0,1.65,12.)
	camera.look_at(Vector3(0,5.,0))
	var n := 0
	for d in [20.,24.,27.5,31.,34.5,38.,44.,87.,102.,117.,122.]:
		grove.update_view(Vector3(0,1.65,d))
		for j in 2:await RenderingServer.frame_post_draw
		var levels := []
		for node in grove.get_children():
			if node is MultiMeshInstance3D:
				levels.append(node.multimesh.mesh.resource_name)
				assert(abs(node.multimesh.get_instance_transform(0).origin.y-.266)<.0001)
		var output := root.get_texture().get_image()
		output.save_png("res://../seam_%02d.png"%n)
		print(d," m, ",levels)
		n+=1
	camera.position=Vector3(.1,1.8,1.76)
	camera.look_at(Vector3(-.15,2.15,0.))
	grove.update_view(camera.position)
	for j in 3:await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png("res://../bark_check.png")
	trees.set_meta("sites",old_pos)
	garden.set_meta("sectors",old_beds)
	quit()
