extends Node3D
# Offline conversion retains object-space precision, then groups static triangles
# into 112 m cells. No Blender, scripts or plug-ins required by the player.
const LibrarySteps=preload("res://world/library_steps.gd")
const Grade=preload("res://world/grade.gd")
const SUN_DIR = Vector3(.82,.179,.523)
var gates=preload("res://heritage/gates.gd").new()
var doors=preload("res://facade/details.gd").new()
var swans=preload("res://world/swans.gd").new()
var lotus=preload("res://world/lotus.gd").new()
var architecture=preload("res://facade/architect20.gd").new()
var annex=preload("res://facade/architect21.gd").new()
var env: Environment
var survey: PackedByteArray
var data: PackedByteArray
var cursor := 0
var paths=preload("res://world/footways.gd").new()
var meadow=preload("res://world/meadow.gd").new()
var city := ShaderMaterial.new()
var lake := ShaderMaterial.new()
var sun := DirectionalLight3D.new()
var shafts=preload("res://world/shafts.gd").new()

# The launch screen can prepare the district across multiple frames. Direct
# scene consumers (e.g. the geometry tools) retain synchronous construction.
var staged := false
var built := false
var build_progress := 0.
var build_error := ""
var reader := Thread.new()

static func unpack_geometry() -> PackedByteArray:
	var file:=FileAccess.open("res://world/district.jlu",FileAccess.READ)
	if not file or file.get_length()<8:return PackedByteArray()
	var size:=file.get_32()
	var decoded:=file.get_buffer(file.get_length()-4).decompress(size,FileAccess.COMPRESSION_ZSTD)
	file.close()
	if decoded.size()!=size:return PackedByteArray()
	return decoded

func _exit_tree():
	if reader.is_started():reader.wait_to_finish()

func _ready():
	var then := Time.get_ticks_msec()
	if staged:reader.start(unpack_geometry)
	Grade.prepare()
	paths.prepare()
	setup_light()
	shafts.toward_sun=SUN_DIR.normalized()
	add_child(shafts)
	add_child(preload("res://world/leaf_fall.gd").new())
	for gate in gates.get_children():
		if gate is Node3D:gate.position.y+=Grade.at(gate.position)
	add_child(gates)
	add_child(architecture)
	add_child(annex)
	add_child(doors)
	if staged:
		build_progress=.06
		await get_tree().process_frame
	add_child(preload("res://heritage/streetworks.gd").new())
	survey = FileAccess.get_file_as_bytes("res://world/survey.jlu").decompress(6144*4096*2, FileAccess.COMPRESSION_ZSTD)
	add_child(meadow)
	meadow.prepare()
	add_child(lotus)
	add_child(swans)
	city.shader=preload("res://world/city.gdshader")
	city.set_shader_parameter("t_road",preload("res://world/aerial_asphalt_01_Diffuse.jpg"))
	city.set_shader_parameter("t_stone",preload("res://world/concrete_pavement_02_Diffuse.jpg"))
	city.set_shader_parameter("granite_albedo",preload("res://world/materials/granite_tile_03_diff_1k.jpg"))
	city.set_shader_parameter("granite_relief",preload("res://world/materials/granite_tile_03_nor_gl_1k.jpg"))
	city.set_shader_parameter("granite_wear",preload("res://world/materials/granite_tile_03_rough_1k.jpg"))
	city.set_shader_parameter("plaster_albedo",preload("res://world/materials/white_plaster_02_diff_1k.jpg"))
	city.set_shader_parameter("plaster_relief",preload("res://world/materials/white_plaster_02_nor_gl_1k.jpg"))
	city.set_shader_parameter("plaster_wear",preload("res://world/materials/white_plaster_02_rough_1k.jpg"))
	city.set_shader_parameter("cement_albedo",preload("res://world/materials/concrete_wall_004_diff_1k.jpg"))
	city.set_shader_parameter("cement_relief",preload("res://world/materials/concrete_wall_004_nor_gl_1k.jpg"))
	city.set_shader_parameter("cement_wear",preload("res://world/materials/concrete_wall_004_rough_1k.jpg"))
	city.set_shader_parameter("wood_albedo",preload("res://world/materials/weathered_brown_planks_diff_1k.jpg"))
	city.set_shader_parameter("wood_relief",preload("res://world/materials/weathered_brown_planks_nor_gl_1k.jpg"))
	city.set_shader_parameter("wood_wear",preload("res://world/materials/weathered_brown_planks_rough_1k.jpg"))
	city.set_shader_parameter("t_grass",preload("res://world/leafy_grass_Diffuse.jpg"))
	city.set_shader_parameter("t_brick",preload("res://world/brick_wall_001_Diffuse.jpg"))
	city.set_shader_parameter("inscription",preload("res://world/insc.jpg"))
	city.set_shader_parameter("school_ink",preload("res://world/school_ink.png"))
	var blocked=FileAccess.get_file_as_bytes("res://world/skylight.jlu").decompress(3072*2048*4,FileAccess.COMPRESSION_ZSTD)
	var field=Image.create_from_data(3072,2048,false,Image.FORMAT_RGBA8,blocked)
	field.generate_mipmaps()
	city.set_shader_parameter("sky_obstruction",ImageTexture.create_from_image(field))
	city.set_shader_parameter("asphalt_n",preload("res://world/road_normal.png"))
	city.set_shader_parameter("brick_n",preload("res://world/masonry_normal.png"))
	city.set_shader_parameter("slabs_n",preload("res://world/paving_normal.png"))
	city.set_shader_parameter("leaf_n",preload("res://world/lawn_normal.png"))
	city.set_shader_parameter("skytex",preload("res://world/sunset.hdr"))
	city.set_shader_parameter("reflected_campus",preload("res://world/local_sky.jpg"))
	var shade=FileAccess.get_file_as_bytes("res://world/crown.jlu").decompress(3072*2048,FileAccess.COMPRESSION_ZSTD)
	var canopy=Image.create_from_data(3072,2048,false,Image.FORMAT_R8,shade)
	canopy.generate_mipmaps()
	city.set_shader_parameter("crown",ImageTexture.create_from_image(canopy))
	city.set_shader_parameter("grade",Grade.chart)
	if staged:
		build_progress=.14
		await get_tree().process_frame
	meadow.build(city)
	lake.shader=preload("res://world/lake.gdshader")
	lake.set_shader_parameter("skytex",preload("res://world/sunset.hdr"))
	lake.set_shader_parameter("banks",preload("res://world/waterline.jpg"))
	add_child(preload("res://world/cascade.gd").new())
	var wood=ShaderMaterial.new()
	wood.shader=preload("res://world/pier.gdshader")
	wood.set_shader_parameter("fibre",preload("res://world/materials/weathered_brown_planks_diff_1k.jpg"))
	wood.set_shader_parameter("crown",canopy)
	build_progress=.22
	if reader.is_started():
		while reader.is_alive():
			await get_tree().process_frame
		data=reader.wait_to_finish()
	else:
		data=unpack_geometry()
	if data.size()<4:
		build_error="校园模型读取失败，请检查游戏文件是否完整"
		return
	var count=number()
	var slice_start:=Time.get_ticks_usec()
	for c in count:
		if staged and Time.get_ticks_usec()-slice_start>5800:
			build_progress=.25+.63*c/count
			await get_tree().process_frame
			slice_start=Time.get_ticks_usec()
		var flags:=number()
		var kind:=flags & 0x7fffffff
		var total=number()
		var arr=[]
		arr.resize(Mesh.ARRAY_MAX)
		arr[Mesh.ARRAY_VERTEX]=slice_data(total*12).to_vector3_array()
		arr[Mesh.ARRAY_NORMAL]=slice_data(total*12).to_vector3_array()
		arr[Mesh.ARRAY_COLOR]=slice_data(total*16).to_color_array()
		arr[Mesh.ARRAY_TEX_UV]=slice_data(total*8).to_vector2_array()
		if kind in [3,5]: arr[Mesh.ARRAY_TEX_UV2]=slice_data(total*8).to_vector2_array()
		# Only surfaces that benefit use an index buffer. Old batches and
		# the collision stream retain their existing representation.
		if flags & 0x80000000:
			var corners:=number()
			arr[Mesh.ARRAY_INDEX]=slice_data(corners*4).to_int32_array()
		var am=ArrayMesh.new()
		am.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,arr)
		var node=MeshInstance3D.new()
		node.mesh=am
		node.material_override=wood if kind==7 else (lake if kind==2 else city)
		node.visibility_range_end=[860.,165.,640.,395.,220.,685.,94.,460.][kind]
		# The shared terrain plane spans the entire campus including the east gate.
		if am.get_aabb().size.x>1500.:node.visibility_range_end=0.
		# In Forward+ the margin is otherwise just a hysteresis value. Never
		# swap a whole street or entrance at the distance threshold.
		if node.visibility_range_end>0.:
			var radius:=am.get_aabb().size.length()*.5
			node.visibility_range_end+=minf(64.,radius*.48)
			node.visibility_range_end_margin=clampf(node.visibility_range_end*.159,21.,86.)
			node.visibility_range_fade_mode=GeometryInstance3D.VISIBILITY_RANGE_FADE_SELF
		if kind in [2,4,6]: node.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		node.name="Tile_%03d"%c
		add_child(node)
	if staged:
		build_progress=.9
		await get_tree().process_frame
	var body=StaticBody3D.new()
	var cs=CollisionShape3D.new()
	var shape=ConcavePolygonShape3D.new()
	shape.backface_collision=true
	shape.set_faces(slice_data(number()*12).to_vector3_array())
	cs.shape=shape
	body.add_child(cs)
	add_child(body)
	assert(cursor==data.size())
	data=PackedByteArray()
	build_progress=1.
	built=true
	print("Campus geometry ready: ",count," batches in ",Time.get_ticks_msec()-then," ms")
func slice_data(n:int) -> PackedByteArray:
	cursor+=n
	return data.slice(cursor-n,cursor)
func number() -> int:
	cursor+=4
	return data.decode_u32(cursor-4)
func lookup(p:Vector3) -> int:
	var x=clampi(roundi((p.x+1792.)*2.),0,6143)
	var y=clampi(roundi((-p.z+256.)*2.),0,4095)
	return 2*(y*6144+x)
func rise(p:Vector3)->float:
	return meadow.rise(p)+Grade.at(p)
func step_level(p:Vector3) -> float:
	if p.x< -900.:return LibrarySteps.level(p)
	# Jingxin's treads are narrower than the 0.5 m survey grid. Sample
	# the local tread rectangles precisely, including their stepped ends.
	if absf(p.x-116.)<6. and absf(p.z+823.)<5.:
		var off:=(Vector2(p.x,-p.z)-Vector2(157.8,881.7)).rotated(deg_to_rad(35.3))
		var d:=-off.y/.917
		var u:=absf(off.x/.85+.55)
		for i in 3:
			if d>=77.5 and d<=78.71+.325*i and u<=3.805+.2*i:
				return .012+.16*(3-i)
	return 0.

func level(p:Vector3) -> float:
	var step_height:=step_level(p)
	if step_height>0.:return step_height
	var path:Vector2=paths.sample(p)
	if path.y>0.:return path.x
	return (float(survey[lookup(p)])-23.)*.0025+.012+rise(p)
func surface(p:Vector3) -> int:
	var h:=step_level(p)
	if h>0.:return 3
	if h<0.:return 4
	var path:Vector2=paths.sample(p)
	if path.y>0.:return int(path.y)
	return survey[lookup(p)+1]

func setup_light():
	var world=WorldEnvironment.new()
	env=Environment.new()
	env.background_mode=Environment.BG_SKY
	var sky=Sky.new()
	var pano=ShaderMaterial.new()
	pano.shader=preload("res://world/evening.gdshader")
	pano.set_shader_parameter("skytex",preload("res://world/sunset.hdr"))
	sky.process_mode=Sky.PROCESS_MODE_REALTIME
	sky.sky_material=pano
	sky.radiance_size=Sky.RADIANCE_SIZE_256
	env.sky=sky
	env.background_energy_multiplier=.816
	env.ambient_light_source=Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color=Color("d6d9ff")
	env.ambient_light_energy=.471
	env.ambient_light_sky_contribution=.23
	env.reflected_light_source=Environment.REFLECTION_SOURCE_SKY
	env.tonemap_mode=Environment.TONE_MAPPER_ACES
	env.tonemap_exposure=.895
	env.tonemap_white=6.9
	env.ssao_enabled=true
	# Short contacts, local diffuse bounce, and the long-range roof field
	# cover different distances. Keep AO off the direct solar disk.
	env.ssao_radius=.87
	env.ssao_intensity=2.26
	env.ssao_power=1.41
	env.ssao_detail=.76
	env.ssil_enabled=true
	env.ssil_radius=2.75
	env.ssil_intensity=.79
	env.ssil_sharpness=.82
	env.ssil_normal_rejection=1.1
	env.ssr_enabled=true
	env.ssr_max_steps=48
	env.ssr_depth_tolerance=.51
	env.fog_enabled=true
	env.fog_density=.00109
	env.fog_light_color=Color("ffd0bd")
	env.fog_light_energy=.412
	env.fog_sun_scatter=.086
	env.fog_sky_affect=.012
	env.glow_enabled=true
	env.glow_intensity=.421
	env.glow_hdr_threshold=1.21
	env.glow_bloom=.039
	env.adjustment_enabled=true
	env.adjustment_saturation=1.009
	env.adjustment_contrast=1.046
	world.environment=env
	add_child(world)
	sun.light_color=Color("ffca80")
	sun.light_energy=2.64
	sun.shadow_enabled=true
	sun.shadow_bias=.027
	sun.shadow_normal_bias=.63
	# Keep high-resolution near cascades. Fade the last split near the
	# distant foliage switch, where the roof and canopy fields take over.
	sun.directional_shadow_max_distance=126.
	sun.directional_shadow_blend_splits=true
	sun.directional_shadow_mode=DirectionalLight3D.SHADOW_PARALLEL_4_SPLITS
	sun.directional_shadow_split_1=.105
	sun.directional_shadow_split_2=.258
	sun.directional_shadow_split_3=.537
	sun.light_angular_distance=.54
	add_child(sun)
	sun.look_at(-SUN_DIR,Vector3.UP)
