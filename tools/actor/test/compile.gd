extends SceneTree
func _init() -> void:
	var file:=FileAccess.open("res://hero.bin",FileAccess.READ)
	var n:=file.get_32()
	var m:=file.get_32()
	var nb:=file.get_32()
	var anchor:=PackedVector3Array()
	for i in nb:anchor.append(Vector3(file.get_float(),file.get_float(),file.get_float()))
	var data:=file.get_buffer(n*12*4).to_float32_array()
	var idx:=file.get_buffer(m*3*4).to_int32_array()
	var verts:=PackedVector3Array()
	var norms:=PackedVector3Array()
	var shades:=PackedColorArray()
	# Bind-space fabric coordinates stay attached when the skeleton animates.
	var cloth_uv:=PackedVector2Array()
	var cloth_z:=PackedVector2Array()
	var skin:=PackedInt32Array()
	var weights:=PackedFloat32Array()
	for i in n:
		var j:=i*12
		verts.append(Vector3(data[j],data[j+1],data[j+2]))
		cloth_uv.append(Vector2(data[j],data[j+1]))
		cloth_z.append(Vector2(data[j+2],0.))
		norms.append(Vector3(data[j+3],data[j+4],data[j+5]).normalized())
		shades.append(Color(data[j+6],data[j+7],data[j+8],data[j+9]/8.0))
		var b:=roundi(data[j+10])
		skin.append(b%64)
		skin.append(b>>6)
		skin.append(0)
		skin.append(0)
		weights.append(1.-data[j+11])
		weights.append(data[j+11])
		weights.append(0.)
		weights.append(0.)
	var attrs:=[]
	attrs.resize(Mesh.ARRAY_MAX)
	attrs[Mesh.ARRAY_VERTEX]=verts
	attrs[Mesh.ARRAY_INDEX]=idx
	attrs[Mesh.ARRAY_NORMAL]=norms
	attrs[Mesh.ARRAY_COLOR]=shades
	attrs[Mesh.ARRAY_TEX_UV]=cloth_uv
	attrs[Mesh.ARRAY_TEX_UV2]=cloth_z
	attrs[Mesh.ARRAY_BONES]=skin
	attrs[Mesh.ARRAY_WEIGHTS]=weights
	var mesh:=ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,attrs)
	mesh.set_meta("anchor",anchor)
	var fiber:=Image.create_from_data(256,256,false,Image.FORMAT_RGBA8,file.get_buffer(256*256*4))
	fiber.generate_mipmaps()
	mesh.set_meta("fiber",ImageTexture.create_from_image(fiber))
	mesh.resource_name="Summer fieldwear"
	var status:=ResourceSaver.save(mesh,"res://actor/student.res",ResourceSaver.FLAG_COMPRESS)
	print("Saved skinned character with ",n," vertices and ",m," triangles, status ",error_string(status))
	quit(status)
