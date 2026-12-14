extends SceneTree

func _initialize() -> void:
	run.call_deferred()

func run() -> void:
	var detail = load("res://facade/architect20.gd").new()
	root.add_child(detail)
	assert(detail.get_child_count() == 8 and detail.lamps.size() == 18)
	var count := 0
	for node in detail.get_children():
		var mesh: ArrayMesh = node.mesh
		var vertices := mesh.surface_get_array_len(0)
		assert(vertices > 0 and vertices%3 == 0 and mesh.get_aabb().get_volume() > 0.)
		count += vertices/3
		var name_label := String(node.name)
		if name_label.begins_with("Tower"):
			assert(absf(mesh.get_aabb().end.y - 49.37) < .03)
			var arrays := mesh.surface_get_arrays(0)
			assert(arrays[Mesh.ARRAY_TEX_UV2].size() == vertices)
			var glass_count := 0
			for c: Color in arrays[Mesh.ARRAY_COLOR]:
				if roundi(c.a*255.) == 5: glass_count += 1
			assert(glass_count == 7*7*6)
		if name_label.begins_with("Gym"):
			assert(mesh.get_aabb().position.y > 14. and mesh.get_aabb().end.y < 15.2)
		print(name_label, " ", vertices/3, " triangles ", mesh.get_aabb())
	var survey := FileAccess.get_file_as_bytes("res://world/survey.jlu").decompress(
			6144*4096*2,FileAccess.COMPRESSION_ZSTD)
	var failures := 0
	for lamp in detail.lamps:
		var p: Vector3 = lamp
		if p.x < -1200.:
			# The lantern hangs 0.776 m along the arm towards the path.
			p -= Vector3(.425, 0., -.649)
		var offset := 2*(6144*roundi((256.-p.z)*2.)+roundi((p.x+1792.)*2.))
		if survey[offset+1] != 1:
			print("Outside lawn ",p, " surface ", survey[offset+1])
			failures += 1
	print("Exterior ", count, " triangles, lamp bases off lawn ",failures)
	quit(1 if failures else 0)
