extends Node3D
## Collection 19 in JLU.blend. Each mesh keeps a local origin and all its
## indices, including at telephoto distances. The renderer culls by frustum.
var lamps := PackedVector3Array()

func _ready() -> void:
	var source := FileAccess.open("res://facade/architect21.jlu", FileAccess.READ)
	if not source or source.get_length() < 8:
		push_error("JLU Campus detail file missing")
		return
	var size := source.get_32()
	var raw := source.get_buffer(source.get_length() - 4).decompress(size, FileAccess.COMPRESSION_ZSTD)
	if raw.size() != size:
		push_error("JLU Campus detail file truncated")
		return
	var stream := StreamPeerBuffer.new()
	stream.data_array = raw
	var finish := ShaderMaterial.new()
	finish.shader = preload("res://facade/architect21.gdshader")
	finish.set_shader_parameter("skytex", preload("res://world/sunset.hdr"))
	finish.set_shader_parameter("reflected_campus", preload("res://world/local_sky.jpg"))
	finish.set_shader_parameter("granite", preload("res://world/materials/granite_tile_03_diff_1k.jpg"))
	finish.set_shader_parameter("granite_n", preload("res://world/materials/granite_tile_03_nor_gl_1k.jpg"))
	for _part in stream.get_u32():
		var length := stream.get_u32()
		var lights := stream.get_u32()
		var vertices := stream.get_u32()
		var indices := stream.get_u32()
		var node := MeshInstance3D.new()
		node.name = stream.get_string(length)
		node.position = stream.get_data(12)[1].to_vector3_array()[0]
		if lights:
			lamps.append_array(stream.get_data(lights * 12)[1].to_vector3_array())
		var arrays := []
		arrays.resize(Mesh.ARRAY_MAX)
		arrays[Mesh.ARRAY_VERTEX] = stream.get_data(vertices * 12)[1].to_vector3_array()
		arrays[Mesh.ARRAY_NORMAL] = stream.get_data(vertices * 12)[1].to_vector3_array()
		arrays[Mesh.ARRAY_COLOR] = stream.get_data(vertices * 16)[1].to_color_array()
		arrays[Mesh.ARRAY_TEX_UV] = stream.get_data(vertices * 8)[1].to_vector2_array()
		arrays[Mesh.ARRAY_INDEX] = stream.get_data(indices * 4)[1].to_int32_array()
		var mesh := ArrayMesh.new()
		mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
		node.mesh = mesh
		node.material_override = finish
		add_child(node)
	assert(stream.get_available_bytes() == 0)
