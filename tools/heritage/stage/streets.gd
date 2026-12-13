extends SceneTree

# The first building pass writes one surface per neighbourhood and material.
# The main project instantiates all neighbourhoods from this compressed scene.
func _initialize() -> void:
	var file:=FileAccess.open("res://streets.bin",FileAccess.READ)
	var container:=Node3D.new()
	container.name="StreetDetails"
	for k in file.get_32():
		var quads:=file.get_32()
		var fade:=file.get_32()>0
		var a:=[]
		a.resize(Mesh.ARRAY_MAX)
		a[Mesh.ARRAY_VERTEX]=file.get_buffer(quads*48).to_vector3_array()
		a[Mesh.ARRAY_NORMAL]=file.get_buffer(quads*48).to_vector3_array()
		a[Mesh.ARRAY_TEX_UV]=file.get_buffer(quads*32).to_vector2_array()
		a[Mesh.ARRAY_TEX_UV2]=file.get_buffer(quads*32).to_vector2_array()
		a[Mesh.ARRAY_INDEX]=file.get_buffer(quads*24).to_int32_array()
		var mesh:=ArrayMesh.new()
		mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,a)
		var block:=MeshInstance3D.new()
		block.mesh=mesh
		block.name=("Seal_" if fade else "Paving_")+str(k)
		block.visibility_range_end=165. if fade else 210.
		block.visibility_range_end_margin=5.
		block.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		container.add_child(block)
		block.owner=container
	var scene:=PackedScene.new()
	assert(file.get_position()==file.get_length())
	var packed:=scene.pack(container)
	var ok:=ResourceSaver.save(scene,"res://heritage/streets.scn",ResourceSaver.FLAG_COMPRESS)
	print("Baked street details ",container.get_child_count()," errors ",ok+packed)
	container.free()
	quit(1 if ok+packed!=0 else 0)
