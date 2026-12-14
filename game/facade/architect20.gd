extends Node3D
## Eight district-scale batches in already graded world space. The source
## meshes and the centres of their lamp shades come from JLU.blend.
var lamps := PackedVector3Array()

func _ready() -> void:
	var source := FileAccess.open("res://facade/architect20.jlu", FileAccess.READ)
	if not source:
		push_error("JLU Campus 2.0 exterior data unavailable")
		return
	var size := source.get_32()
	var raw := source.get_buffer(source.get_length()-4).decompress(size, FileAccess.COMPRESSION_ZSTD)
	if raw.size() != size or size < 4:
		push_error("JLU Campus 2.0 exterior data truncated")
		return
	var data := StreamPeerBuffer.new()
	data.data_array = raw
	var finish := ShaderMaterial.new()
	finish.shader = preload("res://facade/architect20.gdshader")
	for index in data.get_u32():
		var length := data.get_u32()
		var distance := data.get_u32()
		var lights := data.get_u32()
		var node := MeshInstance3D.new()
		node.name = data.get_string(length)
		if lights:
			lamps.append_array(data.get_data(12*lights)[1].to_vector3_array())
		var count := data.get_u32()
		var arrays := []
		arrays.resize(Mesh.ARRAY_MAX)
		arrays[Mesh.ARRAY_VERTEX] = data.get_data(count*12)[1].to_vector3_array()
		arrays[Mesh.ARRAY_NORMAL] = data.get_data(count*12)[1].to_vector3_array()
		arrays[Mesh.ARRAY_COLOR] = data.get_data(count*16)[1].to_color_array()
		arrays[Mesh.ARRAY_TEX_UV] = data.get_data(count*8)[1].to_vector2_array()
		var tower := String(node.name).begins_with("Tower")
		if tower:
			arrays[Mesh.ARRAY_TEX_UV2] = data.get_data(count*8)[1].to_vector2_array()
		var mesh := ArrayMesh.new()
		mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
		node.mesh = mesh
		# District assigns its shared shader after adding this layer.
		var host := get_parent()
		node.material_override = host.city if tower and "city" in host else finish
		node.visibility_range_end = 0 if tower else distance
		node.visibility_range_end_margin = 34.
		node.visibility_range_fade_mode = GeometryInstance3D.VISIBILITY_RANGE_FADE_SELF
		add_child(node)
	assert(data.get_available_bytes() == 0)
