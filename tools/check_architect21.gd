extends SceneTree
## Run with godot --headless --path game -s "$PWD/tools/check_architect21.gd"

func _initialize() -> void:
	run.call_deferred()

func run() -> void:
	var details = load("res://facade/architect21.gd").new()
	root.add_child(details)
	assert(details.get_child_count() == 16 and details.lamps.size() == 3)
	var triangles := 0
	var indexed := 0
	var panels := 0
	for node: MeshInstance3D in details.get_children():
		assert(node.visibility_range_end == 0.)
		var mesh: ArrayMesh = node.mesh
		var arrays := mesh.surface_get_arrays(0)
		var vertices: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
		var index: PackedInt32Array = arrays[Mesh.ARRAY_INDEX]
		assert(vertices.size() > 0 and index.size()%3 == 0)
		assert(index.size() >= vertices.size())
		assert(mesh.get_aabb().get_volume() > 0.)
		for i in index:
			assert(i >= 0 and i < vertices.size())
		for i in vertices.size():
			assert(vertices[i].is_finite())
			var color: Color = arrays[Mesh.ARRAY_COLOR][i]
			if roundi(color.a * 8.) == 1:
				panels += 1
				assert(vertices[i].y >= -.002 and vertices[i].y < 3.43)
		triangles += index.size()/3
		indexed += vertices.size()
		print(node.name, " ", index.size()/3, " faces")
	assert(panels == (6 + 6 + 16) * 4)
	assert(triangles > 45000 and indexed < triangles * 2.5)
	for lamp: Vector3 in details.lamps:
		assert(absf(lamp.y - 8.83) < .01 and lamp.distance_to(details.get_node("LibraryNorth").position) < 5.7)
	var rack: MeshInstance3D = details.get_node("NanyuanRack")
	assert(rack.position.distance_to(Vector3(-55.9037, -.1, -993.74765)) < .01)
	assert(rack.get_aabb().size.y < .54)
	print("Near views verified, ", triangles, " triangles, ", indexed, " vertices")
	quit()
