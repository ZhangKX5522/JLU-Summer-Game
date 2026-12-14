extends Node3D
## A fixed set of nested grass grids follows the viewer in whole-cell steps.
## Every tuft is anchored to a world-space hash, so recycling does not slide it.
var control:PackedByteArray
var chart:ImageTexture
var patches:Array[Node3D]=[]
const DENSITY=[.168,.35,.793,.371]
const CELLS=[23,25,21,16]
const GRID=5
const BLADES=[17,14,13]
func prepare():
	control=FileAccess.get_file_as_bytes("res://world/land.jlu").decompress(3072*2048*4,FileAccess.COMPRESSION_ZSTD)
	var im=Image.create_from_data(3072,2048,false,Image.FORMAT_RGBA8,control)
	chart=ImageTexture.create_from_image(im)
func rise(p:Vector3)->float:
	var x=p.x+1792.
	var z=256.-p.z
	var i=floori(x)
	var j=floori(z)
	if i<0 or j<0 or i>=3071 or j>=2047:return 0.
	var u=x-i
	var v=z-j
	var at=(i+3072*j)*4
	var a=control[at]
	var b=control[at+4]
	var c=control[at+12288]
	var d=control[at+12292]
	return .01*lerpf(lerpf(a,b,u),lerpf(c,d,u),v)
func build(ground:ShaderMaterial):
	ground.set_shader_parameter("survey",chart)
	var parcel=PlaneMesh.new()
	parcel.size=Vector2(64.,64.)
	parcel.subdivide_width=63
	parcel.subdivide_depth=63
	var surface=ShaderMaterial.new()
	surface.shader=preload("res://world/turf.gdshader")
	for key in ["t_grass","survey","crown","grade"]:
		surface.set_shader_parameter(key,ground.get_shader_parameter(key))
	for x in range(-1536,384,64):
		for z in range(-1408,64,64):
			var field=MeshInstance3D.new()
			field.position=Vector3(x+32,0,z+32)
			field.mesh=parcel
			field.material_override=surface
			field.extra_cull_margin=10.5
			# 298 m of displacement + 45.26 m tile diagonal radius + margin.
			field.visibility_range_end=361.
			field.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			add_child(field)
	for ring in DENSITY.size():
		var pitch:float=DENSITY[ring]
		var count:int=CELLS[ring]
		var layer=Node3D.new()
		var plants=MultiMesh.new()
		plants.mesh=tuft(ring) if ring<3 else flowers()
		plants.transform_format=MultiMesh.TRANSFORM_3D
		plants.instance_count=count*count
		var s=ShaderMaterial.new()
		if ring==3:
			s.shader=preload("res://world/bloom.gdshader")
			s.set_shader_parameter("flower",preload("res://nature/zinnia.png"))
		else:s.shader=preload("res://world/blade.gdshader")
		s.set_shader_parameter("survey",chart)
		s.set_shader_parameter("grade",ground.get_shader_parameter("grade"))
		s.set_shader_parameter("pitch",pitch)
		s.set_shader_parameter("reach",pitch*float(count*GRID)*.477)
		for x in count:
			for z in count:
				var p=Vector3(x-(count>>1),0,z-(count>>1))*pitch
				plants.set_instance_transform(x*count+z,Transform3D(Basis.IDENTITY,p))
		# One shared instance buffer, many small bounds. Tall grass behind
		# the viewer should never pay a full grid of vertex shader work.
		var span=pitch*float(count)
		plants.custom_aabb=AABB(Vector3(-span*.5-.65,-.26,-span*.5-.65),Vector3(span+1.3,11.5,span+1.3))
		for x in GRID:
			for z in GRID:
				var patch=MultiMeshInstance3D.new()
				patch.position=Vector3(x-(GRID>>1),0,z-(GRID>>1))*span
				patch.multimesh=plants
				patch.material_override=s
				patch.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
				layer.add_child(patch)
		add_child(layer)
		patches.append(layer)
func follow(eye:Vector3):
	# Grass is already below the pixel footprint from a high aerial view.
	var altitude:=eye.y
	var hide_grids:=altitude>63.
	for i in DENSITY.size():
		patches[i].visible=not hide_grids
		if hide_grids:continue
		var step:float=DENSITY[i]
		patches[i].position=Vector3(roundf(eye.x/step)*step,0.,roundf(eye.z/step)*step)
func tuft(which:int)->ArrayMesh:
	var rng=RandomNumberGenerator.new()
	rng.seed=6310+which
	var positions=PackedVector3Array()
	var indices=PackedInt32Array()
	var colors=PackedColorArray()
	for i in BLADES[which]:
		var theta=rng.randf()*TAU
		var d=Vector3(sin(theta),0,cos(theta))
		var o=Vector3(rng.randf()-.5,0,rng.randf()-.5)*DENSITY[which]*1.15
		var h=rng.randf_range(.142,.318)
		var side=Vector3(d.z,0,-d.x)*rng.randf_range(.0042,.0095)*[1.,2.72,5.38][which]
		var mid=o+Vector3.UP*h*.56+d*h*.121
		var tip=o+Vector3.UP*h+d*h*rng.randf_range(.23,.78)
		var tint=rng.randf()
		var k=positions.size()
		if which>0:
			positions.append_array([o-side,o+side,tip])
			for v in [0.,0.,1.]:colors.append(Color(tint,v,rng.randf(),1.))
			indices.append_array([k,k+1,k+2])
			continue
		for v in [o-side,o+side,mid-side*.68,mid+side*.68,tip]:
			positions.append(v)
			colors.append(Color(tint,v.y/h,rng.randf(),1.))
		for j in [0,1,2,1,3,2,2,3,4]:indices.append(k+j)
	var data=[]
	data.resize(Mesh.ARRAY_MAX)
	data[Mesh.ARRAY_VERTEX]=positions
	data[Mesh.ARRAY_INDEX]=indices
	data[Mesh.ARRAY_COLOR]=colors
	var m=ArrayMesh.new()
	m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,data)
	return m

# Two small, asymmetrical flower heads share the existing border texture.
func flowers()->ArrayMesh:
	var m=SurfaceTool.new()
	m.begin(Mesh.PRIMITIVE_TRIANGLES)
	for branch in 2:
		var tip=Vector3(.044,.326,.0) if branch==0 else Vector3(-.071,.273,.046)
		var normal=Vector3(.4,.86,-.17).normalized() if branch==0 else Vector3(-.47,.69,.42).normalized()
		var right=normal.cross(Vector3.FORWARD).normalized()*(.058 if branch==0 else .045)
		var along=normal.cross(right)
		for face in 3:
			for uv in [Vector2.ZERO,Vector2.RIGHT,Vector2.ONE,Vector2.ZERO,Vector2.ONE,Vector2.DOWN]:
				if face==2:
					m.set_normal(normal)
					m.set_uv(uv)
					m.add_vertex(tip+right*(uv.x-.5)+along*(uv.y-.5))
				else:
					m.set_normal(Vector3.UP)
					m.set_uv(Vector2(-1.,0.))
					m.add_vertex(tip*uv.y+(.0043*(uv.x-.5))*(Vector3.RIGHT if face==0 else Vector3.FORWARD))
	return m.commit()
