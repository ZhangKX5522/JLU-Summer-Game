extends Node3D
## Local Y is measured from the south lake. Positive chainage points south.
## The upper pool, spillway lip, falling sheet and plunge pool share a mesh.
func _ready():
	position=Vector3(61,0,-633)
	var channel=SurfaceTool.new()
	channel.begin(Mesh.PRIMITIVE_TRIANGLES)
	var rows=[]
	for i in 37:rows.append(Vector3(-16.+i*.45,.944,.0))
	for i in range(1,26):
		var t=i/25.
		rows.append(Vector3(.2+.78*t,.944-.782*t*t,t))
	for i in range(1,74):
		var z=.98+i*.321
		rows.append(Vector3(z,.131+.034*exp(-.53*(z-1.)),1.))
	var n=48
	for j in rows.size():
		var q:Vector3=rows[j]
		for k in range(n+1):
			var x=lerpf(-4.38,4.38,k/float(n))
			var side=.097*sin(x*2.1)+.05*sin(x*4.9)
			var fold=sin(PI*q.z)
			var y=q.y+(.046*sin(x*4.1)+.031*cos(x*7.11))*fold
			var z=q.x+side*fold
			channel.set_normal(Vector3(0,1,.03+2.*q.z if q.z<1 else 0.).normalized())
			channel.set_uv(Vector2(x,z))
			channel.set_color(Color(fold,q.z,0.,1.))
			channel.add_vertex(Vector3(x,y,-z))
			if k==0 or j==0:continue
			var index=j*(n+1)+k
			for v in [index-n-2,index-1,index,index-n-2,index,index-n-1]:
				channel.add_index(v)
	var slab=MeshInstance3D.new()
	slab.mesh=channel.commit()
	var water=ShaderMaterial.new()
	water.shader=preload("res://world/cascade.gdshader")
	for param in ["skytex","banks"]:
		water.set_shader_parameter(param,get_parent().lake.get_shader_parameter(param))
	slab.material_override=water
	slab.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	slab.visibility_range_end=0.
	add_child(slab)
	# Ballistic droplets originate at the foot of the sheet. Noise and the
	# particle phase are fixed per instance, so a stationary camera sees no pops.
	var particles=MultiMesh.new()
	particles.transform_format=MultiMesh.TRANSFORM_3D
	particles.use_custom_data=true
	var bead=SphereMesh.new()
	bead.radius=.014
	bead.height=.037
	bead.radial_segments=5
	bead.rings=2
	particles.mesh=bead
	particles.instance_count=418
	var rng=RandomNumberGenerator.new()
	rng.seed=17146
	for i in particles.instance_count:
		var p=Vector3(rng.randf_range(-3.96,3.96),.144,-rng.randf_range(.87,1.47))
		particles.set_instance_transform(i,Transform3D(Basis.IDENTITY,p))
		particles.set_instance_custom_data(i,Color(rng.randf(),rng.randf(),rng.randf(),rng.randf()))
	var spray=MultiMeshInstance3D.new()
	spray.multimesh=particles
	spray.visibility_range_end=59.
	spray.visibility_range_end_margin=14.
	spray.visibility_range_fade_mode=GeometryInstance3D.VISIBILITY_RANGE_FADE_SELF
	spray.extra_cull_margin=1.2
	spray.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var foam=ShaderMaterial.new()
	foam.shader=preload("res://world/splash.gdshader")
	spray.material_override=foam
	add_child(spray)
