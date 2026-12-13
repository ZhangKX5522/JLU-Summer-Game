extends SceneTree

## Standalone CPU tests for the project data, culling and collision API.
func _initialize() -> void:
	call_deferred("verify")

func verify() -> void:
	var tree_bank: Resource = load("res://nature/grove.res")
	var plant_bank: Resource = load("res://nature/garden.res")
	var site_array: PackedFloat32Array = tree_bank.get_meta("sites")
	var sites: Array = plant_bank.get_meta("sectors")
	assert(site_array.size() == 6590*8)
	assert(tree_bank.get_meta("templates").size() == 18)
	assert(plant_bank.get_meta("templates").size() == 5)
	var totals := [0,0,0,0,0]
	for row: Array in sites:
		var floats: PackedFloat32Array = row[2]
		assert(floats.size() % 16 == 0)
		totals[row[0]] += floats.size() >> 4
		if row[0] == 3:continue
		for j in range(0,floats.size(),16):
			var origin: Vector3 = row[1]+Vector3(floats[j+3],floats[j+7],floats[j+11])
			assert(not (origin.x > 45 and origin.x < 74 and origin.z < -782 and origin.z > -795))
	var grove = preload("res://nature/groves.gd").new()
	root.add_child(grove)
	await physics_frame
	await physics_frame
	var world: PhysicsDirectSpaceState3D = grove.get_world_3d().direct_space_state
	for i in range(0,site_array.size(),8):
		var p := Vector3(site_array[i],site_array[i+1],site_array[i+2])
		assert(not grove.tree_clear(p,.1))
		if i % (8*100) == 0:
			var query := PhysicsRayQueryParameters3D.create(p+Vector3.UP*5,p,1)
			assert(not world.intersect_ray(query).is_empty())
	assert(grove.tree_clear(Vector3(15.8,.047,-86.3),.7))
	assert(grove.tree_clear(Vector3(56,0.,-788),1.5))
	for pos in [Vector3(56,1,-790),Vector3(-1575,0,-1126),Vector3(15.8,1,-86.3)]:
		grove.update_view(pos)
		await process_frame
		var count := 0
		for node in grove.get_children():
			var mm := node as MultiMeshInstance3D
			if mm:count += mm.multimesh.instance_count
		assert(count > 50 and count < 6590)
		print("Visible radius at ",pos," contains ",count," trees.")
	print("Checked all 6590 trunk positions and 66 sampled colliders. Groundcover counts ",totals)
	quit()
