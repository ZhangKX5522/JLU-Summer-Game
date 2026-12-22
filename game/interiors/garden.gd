extends Node3D
## Window scenery only. Never instantiate the exterior world, its collision
## graph, ground-cover simulation or traffic. Precut neighbours are in outdoor
## axes, relative to the patch origin, then rotated with the tree positions.
const GRASS := ["8fa750","679142","988244","dce3e8"]
const SIZE := 512
const HEADER := 20
var soil:ShaderMaterial
var paintwork:StandardMaterial3D

func daylight(day:float):
	# Window scenery shares the room's environment but not its warm fill.
	if paintwork:paintwork.albedo_color=Color("556f95").lerp(Color.WHITE,day)

func setup(site:Array,bounds:AABB):
	# Yifu's clerestories have opaque interior glazing.
	if site[0]=="yifu":return
	var file:=FileAccess.get_file_as_bytes("res://interiors/"+site[0]+"_vista.jlu")
	if file.size()<8 or file.slice(0,4).get_string_from_ascii()!="JVG3":return
	var size:=file.decode_u32(4)
	if size<HEADER+SIZE*SIZE or size>8*1024*1024:return
	var data:=file.slice(8).decompress(size,FileAccess.COMPRESSION_DEFLATE)
	if data.size()!=size:return
	var origin:=Vector3(data.decode_float(0),data.decode_float(4),data.decode_float(8))
	var sides:=data.decode_u32(12)
	var vertices:=data.decode_u32(16)
	if size!=HEADER+SIZE*SIZE+vertices*40:return
	rotation.y=-deg_to_rad(site[5])
	position.y=-float(site[6])
	_ground(data.slice(HEADER,HEADER+SIZE*SIZE))
	if vertices>0:_neighbours(data,vertices)
	_trees(origin,sides,bounds)

func season_changed(index:int):
	if soil:soil.set_shader_parameter("grass",Color(GRASS[index]).srgb_to_linear())

func _ground(bytes:PackedByteArray):
	var chart:=Image.create_from_data(SIZE,SIZE,false,Image.FORMAT_R8,bytes)
	soil=ShaderMaterial.new()
	var shader:=Shader.new()
	shader.code="""
shader_type spatial;
global uniform vec4 campus_season;
global uniform vec4 campus_air;
uniform vec4 grass = vec4(.12,.27,.05,1.);
uniform sampler2D surface_map : filter_nearest, repeat_disable;
void fragment(){
	float parcel=round(texture(surface_map,UV).r*255.);
	vec3 col=vec3(.34,.32,.28);
	if(parcel==1.) col=grass.rgb;
	if(parcel==2.) col=vec3(.115,.113,.107);
	if(parcel==6.) col=vec3(.057,.203,.238);
	float grain=fract(sin(dot(floor(UV*2224.),vec2(44.989,43.432)))*1473.21);
	ALBEDO=mix(col,vec3(.72,.77,.88),campus_season.w*.72)*(.92+.14*grain)*(1.-campus_air.x*.31);
	ALBEDO*=mix(vec3(1.),vec3(.13,.23,.38),campus_air.z);
	ROUGHNESS=(parcel==6.)?.28:.9;
}
"""
	soil.shader=shader
	soil.set_shader_parameter("surface_map",ImageTexture.create_from_image(chart))
	var base:=MeshInstance3D.new()
	var plane:=PlaneMesh.new()
	plane.size=Vector2(256,256)
	plane.material=soil
	base.mesh=plane
	base.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(base)

func _neighbours(data:PackedByteArray,count:int):
	var v:=data.slice(HEADER+SIZE*SIZE).to_float32_array()
	var points:=PackedVector3Array()
	var normals:=PackedVector3Array()
	var paint:=PackedColorArray()
	points.resize(count)
	normals.resize(count)
	paint.resize(count)
	for i in count:
		var j:=3*i
		points[i]=Vector3(v[j],v[j+1],v[j+2])
		j+=count*3
		normals[i]=Vector3(v[j],v[j+1],v[j+2])
		j=6*count+4*i
		paint[i]=Color(v[j],v[j+1],v[j+2])
	var arrays:=[]
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX]=points
	arrays[Mesh.ARRAY_NORMAL]=normals
	arrays[Mesh.ARRAY_COLOR]=paint
	var mesh:=ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,arrays)
	paintwork=StandardMaterial3D.new()
	paintwork.cull_mode=BaseMaterial3D.CULL_DISABLED
	paintwork.vertex_color_use_as_albedo=true
	paintwork.roughness=.86
	mesh.surface_set_material(0,paintwork)
	var skyline:=MeshInstance3D.new()
	skyline.mesh=mesh
	add_child(skyline)

func _trees(origin:Vector3,sides:int,bounds:AABB):
	var bank:Resource=load("res://nature/grove.res")
	var trees:PackedFloat32Array=bank.get_meta("sites")
	var library:Array=bank.get_meta("templates")
	var material:=ShaderMaterial.new()
	material.shader=load("res://nature/canopy.gdshader")
	material.set_shader_parameter("leaf_atlas",load("res://nature/spray.png"))
	material.set_shader_parameter("branches",load("res://nature/branches.res"))
	material.set_shader_parameter("trunk_image",load("res://nature/trunk.jpg"))
	# The room is fixed. Use only the middle mesh up to 55 m and the original
	# crossed billboards beyond, without a roaming sector or a per-frame loop.
	material.set_shader_parameter("bands",Vector4(-2.,-1.,54.99,55.))
	var groups:={}
	for j in range(0,trees.size(),8):
		var p:=Vector3(trees[j]-origin.x,trees[j+1],trees[j+2]-origin.z)
		var distance:=Vector2(p.x,p.z).length()
		if distance>119.:continue
		var kind:=int(trees[j+7])
		var stage:=1 if distance<55. else 2
		var index:=kind*3+stage
		var scale3:=Vector3(trees[j+3],trees[j+4],trees[j+5])
		var angle:=trees[j+6]
		var pose:=Transform3D(Basis(Vector3.UP,angle)*Basis.from_scale(scale3),p)
		var crown:AABB=Transform3D(basis,Vector3.ZERO)*pose*library[index].get_aabb()
		# Leave room for wind and individual leader lean, even at the glass.
		var safe:=bounds.grow(2.6*maxf(1.,maxf(scale3.x,scale3.z)))
		if not ((sides&1 and crown.position.x>safe.end.x) or (sides&2 and crown.end.x<safe.position.x)
				or (sides&4 and crown.position.z>safe.end.z) or (sides&8 and crown.end.z<safe.position.z)):
			continue
		var bias:=sin(angle*12.+trees[j+2]*.307)
		var seed:=sin(trees[j]-trees[j+2])*1.75
		var hue:=Color(2.*kind+.981+.192*bias,.96+.106*bias,.963-.134*bias,seed+2.+stage*4.)
		if not groups.has(index):groups[index]=[]
		groups[index].append([pose,hue])
	for index:int in groups:
		var mm:=MultiMesh.new()
		mm.mesh=library[index]
		mm.transform_format=MultiMesh.TRANSFORM_3D
		mm.use_custom_data=true
		mm.instance_count=groups[index].size()
		for i in mm.instance_count:
			mm.set_instance_transform(i,groups[index][i][0])
			mm.set_instance_custom_data(i,groups[index][i][1])
		var batch:=MultiMeshInstance3D.new()
		batch.multimesh=mm
		batch.material_override=material
		batch.extra_cull_margin=3.65
		if index%3==2:batch.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(batch)
