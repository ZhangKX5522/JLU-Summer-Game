extends SceneTree

var geo: Dictionary
var mat: StandardMaterial3D
func image_texture(name: StringName) -> ImageTexture:
	var path = ProjectSettings.globalize_path("res://../" + name)
	var source: Image = Image.load_from_file(path)
	source.generate_mipmaps()
	return ImageTexture.create_from_image(source)

func item(parent: Node3D, label: StringName, mesh_name: StringName, loc: Vector3, near: float, far: float) -> MeshInstance3D:
	var child := MeshInstance3D.new()
	child.mesh = geo[mesh_name]
	child.name = label
	parent.add_child(child)
	child.owner = parent if not parent.owner else parent.owner
	child.position = loc
	child.visibility_range_begin = near
	child.visibility_range_end = far
	child.visibility_range_fade_mode = GeometryInstance3D.VISIBILITY_RANGE_FADE_DISABLED
	if near > 40.0:
		child.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return child

func scene(p: Node3D, file: String) -> void:
	var output = PackedScene.new()
	if output.pack(p) != OK:
		push_error("Packing failed")
	var err = ResourceSaver.save(output, "res://street/"+file+".scn",ResourceSaver.FLAG_COMPRESS)
	print("SCN ",file, " ",err)
	p.free()

func _initialize() -> void:
	mat = StandardMaterial3D.new()
	mat.resource_name = "Oak • powder coat • brushed alloy"
	mat.metallic_texture_channel = BaseMaterial3D.TEXTURE_CHANNEL_BLUE
	mat.roughness_texture_channel = BaseMaterial3D.TEXTURE_CHANNEL_GREEN
	mat.roughness = 1.0
	mat.metallic = 1.0
	mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	mat.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
	mat.albedo_texture = image_texture("paint.png")
	var packed := image_texture("finish.png")
	mat.metallic_texture = packed
	mat.roughness_texture = packed
	var err := ResourceSaver.save(mat,"res://street/enamel.res",ResourceSaver.FLAG_COMPRESS | ResourceSaver.FLAG_CHANGE_PATH)
	print("mat ",err)
	mat = ResourceLoader.load("res://street/enamel.res","StandardMaterial3D", ResourceLoader.CACHE_MODE_IGNORE)
	var f := FileAccess.open("res://../meshes.bin", FileAccess.READ)
	while f.get_position() < f.get_length():
		var mesh = ArrayMesh.new()
		var id = f.get_line()
		var count = f.get_32()
		var F = f.get_32()
		var arrays := []
		arrays.resize(Mesh.ARRAY_MAX)
		arrays[Mesh.ARRAY_VERTEX] = f.get_buffer(count * 12).to_vector3_array()
		arrays[Mesh.ARRAY_NORMAL] = f.get_buffer(count * 12).to_vector3_array()
		arrays[Mesh.ARRAY_TEX_UV] = f.get_buffer(count * 8).to_vector2_array()
		arrays[Mesh.ARRAY_INDEX] = f.get_buffer(F * 4).to_int32_array()
		mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
		mesh.surface_set_material(0, mat)
		mesh.resource_name = id
		geo[StringName(id)] = mesh
	f.close()
	var ride := Node3D.new()
	ride.name = "JLU_Campus"
	item(ride,"Frame","Frame",Vector3.ZERO,0,18)
	item(ride,"Rear","Wheel",Vector3(0,.34,.54),0,18)
	var fork := item(ride,"Fork","Fork",Vector3(0,0,-.416),0,18)
	item(fork,"Front","Wheel",Vector3(0,.34,-.124),0,18)
	var crank := item(ride,"Crank","Crank",Vector3(0,.288,.062),0,18)
	item(crank,"Right","Pedal",Vector3(.133,.167,0),0,18)
	item(crank,"Left","Pedal",Vector3(-.133,-.167,0),0,18)
	item(ride,"Stand","Stand",Vector3(-.077,.273,.136),0,18)
	item(ride,"Town","Town",Vector3.ZERO,18,45)
	item(ride,"Distant","Distant",Vector3.ZERO,45,110)
	scene(ride,"cycle")
	var seat := Node3D.new()
	seat.name = "Lake_Bench"
	item(seat,"Oak","Seat",Vector3.ZERO,0,15)
	item(seat,"Street","Street",Vector3.ZERO,15,49)
	item(seat,"District","Block",Vector3.ZERO,49,135)
	scene(seat,"furniture")
	quit()
