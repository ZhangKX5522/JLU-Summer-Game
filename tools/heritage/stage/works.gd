extends SceneTree
func _initialize() -> void:
	var atlas:=Image.load_from_file(ProjectSettings.globalize_path("res://iron.png"))
	atlas.generate_mipmaps()
	ResourceSaver.save(ImageTexture.create_from_image(atlas),"res://heritage/iron.res",ResourceSaver.FLAG_COMPRESS)
	var f:=FileAccess.open("res://road.bin",FileAccess.READ)
	var n:=f.get_32()
	var m:=f.get_32()
	var a:=[]
	a.resize(Mesh.ARRAY_MAX)
	a[Mesh.ARRAY_VERTEX]=f.get_buffer(n*12).to_vector3_array()
	a[Mesh.ARRAY_NORMAL]=f.get_buffer(n*12).to_vector3_array()
	a[Mesh.ARRAY_TEX_UV]=f.get_buffer(n*8).to_vector2_array()
	a[Mesh.ARRAY_TEX_UV2]=f.get_buffer(n*8).to_vector2_array()
	a[Mesh.ARRAY_INDEX]=f.get_buffer(m*4).to_int32_array()
	var mesh:=ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,a)
	ResourceSaver.save(mesh,"res://heritage/works.res",ResourceSaver.FLAG_COMPRESS)
	quit()
