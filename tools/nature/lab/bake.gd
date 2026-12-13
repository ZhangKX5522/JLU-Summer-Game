extends SceneTree
func _initialize() -> void:
	var start := Time.get_ticks_msec()
	var target := Resource.new()
	var keep_sites := "--keep-sites" in OS.get_cmdline_user_args()
	var input := FileAccess.open(ProjectSettings.globalize_path("res://../trees.mesh"),FileAccess.READ)
	assert(input != null,"Missing trees.mesh; run grow.py in this folder first.")
	var library: Array[ArrayMesh] = []
	for index in range(6*3+5):
		var vertex_count := input.get_32()
		var index_count := input.get_32()
		var verts := input.get_buffer(vertex_count * 4 * 12).to_float32_array()
		var indices := input.get_buffer(index_count * 4).to_int32_array()
		var v_out := PackedVector3Array()
		var u_out := PackedVector2Array()
		var n_out := PackedVector3Array()
		var c_out := PackedColorArray()
		for i in range(0,verts.size(),12):
			v_out.append(Vector3(verts[i],verts[i+1],verts[i+2]))
			n_out.append(Vector3(verts[i+3],verts[i+4],verts[i+5]))
			u_out.append(Vector2(verts[i+6],verts[i+7]))
			c_out.append(Color(verts[i+8],verts[i+9],verts[i+10],verts[i+11]))
		var arrays := []
		arrays.resize(Mesh.ARRAY_MAX)
		arrays[Mesh.ARRAY_VERTEX] = v_out
		arrays[Mesh.ARRAY_INDEX] = indices
		arrays[Mesh.ARRAY_NORMAL] = n_out
		arrays[Mesh.ARRAY_TEX_UV] = u_out
		arrays[Mesh.ARRAY_COLOR] = c_out
		var mesh := ArrayMesh.new()
		mesh.resource_name = ["白蜡","榆树","杨树","槭树","紫叶李","垂柳"][int(index/3)] + " L" + str(index % 3) if index<18 else ["绿篱","羊茅","野菊","花境","湖岸苇丛"][index-18]
		mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
		library.append(mesh)
	input.close()
	var raw := FileAccess.get_file_as_bytes(ProjectSettings.globalize_path("res://../adjusted.raw"))
	var sites := raw.to_float32_array()
	if keep_sites:sites = load("res://nature/grove.res").get_meta("sites")
	assert(sites.size() == 6590*8)
	target.set_meta("templates",library.slice(0,18))
	target.set_meta("sites",sites)
	print("Geometry: 18 tree profiles, ",library.size()-18," groundcover forms, ",sites.size()/8," tree placements.")
	print(ResourceSaver.save(target, "res://nature/grove.res",ResourceSaver.FLAG_COMPRESS))
	var garden := Resource.new()
	garden.set_meta("templates",library.slice(18))
	input = FileAccess.open(ProjectSettings.globalize_path("res://../garden.raw"),FileAccess.READ)
	var placements := []
	for _i in input.get_32():
		var kind := input.get_32()
		var anchor := Vector3(input.get_float(),0,input.get_float())
		var size := input.get_32()
		placements.append([kind,anchor,input.get_buffer(size*16*4).to_float32_array()])
	if keep_sites:placements = load("res://nature/garden.res").get_meta("sectors")
	garden.set_meta("sectors",placements)
	input.close()
	print(ResourceSaver.save(garden,"res://nature/garden.res",ResourceSaver.FLAG_COMPRESS))
	print("Build took ",Time.get_ticks_msec()-start,"ms")
	quit()
