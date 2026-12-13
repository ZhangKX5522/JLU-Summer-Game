extends SceneTree
func _initialize() -> void:
	for key in ["west", "east", "library", "portico", "jingxin", "central", "rixin", "yifu", "yifu_library", "lakeside", "tang"]:
		var f:=FileAccess.open(ProjectSettings.globalize_path("res://../"+key+".raw"),FileAccess.READ)
		var n:=f.get_32()
		var count:=f.get_32()
		var far_count:=f.get_32()
		var a:=[]
		a.resize(Mesh.ARRAY_MAX)
		a[Mesh.ARRAY_VERTEX]=f.get_buffer(12*n).to_vector3_array()
		a[Mesh.ARRAY_NORMAL]=f.get_buffer(12*n).to_vector3_array()
		a[Mesh.ARRAY_COLOR]=f.get_buffer(16*n).to_color_array()
		a[Mesh.ARRAY_TEX_UV]=f.get_buffer(8*n).to_vector2_array()
		a[Mesh.ARRAY_INDEX]=f.get_buffer(4*count).to_int32_array()
		var far:=f.get_buffer(4*far_count).to_int32_array()
		assert(f.get_position()==f.get_length())
		var baked:=ArrayMesh.new()
		baked.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,a,[],{.021:far})
		var target:=ProjectSettings.globalize_path("res://../../../game/facade/"+key+".res")
		if ResourceSaver.save(baked,target,ResourceSaver.FLAG_COMPRESS)!=OK:
			quit(1)
			return
		print(key," bounds ",baked.get_aabb())
	quit()
