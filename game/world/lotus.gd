extends Node3D
## Small, irregular aquatic beds at Yan Lake. Each fan is modelled from
## the stem outwards. Three template meshes share one seasonal material.
const SITES=[Vector2(-1338,-1107),Vector2(-1346,-1112),Vector2(-1351,-1113),
	Vector2(-1329,-1100),Vector2(-1404,-1124),Vector2(-1307,-1079)]
var _rng:=RandomNumberGenerator.new()

func _ready():
	_rng.seed=12612
	var water=get_parent()
	var mat:=ShaderMaterial.new()
	mat.shader=preload("res://world/lotus.gdshader")
	var models:=[_model(0),_model(1),_model(2)]
	for site in SITES:
		var positions:Array[Vector2]=[]
		var groups:=[[],[],[]]
		for i in 235:
			var offset:=Vector2.from_angle(_rng.randf()*TAU)*sqrt(_rng.randf())*Vector2(4.64,2.18)
			var base:Vector2=site+offset.rotated(-.59)
			var p:=Vector3(base.x,.135,base.y)
			if water.surface(p)!=6 or water.surface(p+Vector3.FORWARD*.6)!=6:continue
			if water.surface(p+Vector3.BACK*.6)!=6:continue
			var size:=_rng.randf_range(.62,1.17)
			var overlap:=false
			for other in positions:
				if base.distance_squared_to(other)<.146*size:
					overlap=true
					break
			if overlap:continue
			positions.append(base)
			var kind:=2 if _rng.randf()<.116 else int(_rng.randf()<.43)
			var rot:=Basis(Vector3.UP,_rng.randf()*TAU)
			var local:Vector2=base-site
			var tr:=Transform3D(rot.scaled(Vector3(size,_rng.randf_range(.72,1.38),size)),Vector3(local.x,0,local.y))
			groups[kind].append(tr)
		for kind in 3:
			var mm:=MultiMesh.new()
			mm.mesh=models[kind]
			mm.transform_format=MultiMesh.TRANSFORM_3D
			mm.instance_count=groups[kind].size()
			for j in groups[kind].size():mm.set_instance_transform(j,groups[kind][j])
			var patch:=MultiMeshInstance3D.new()
			patch.position=Vector3(site.x,.135,site.y)
			patch.multimesh=mm
			patch.material_override=mat
			patch.visibility_range_end=74. if kind!=2 else 52.
			patch.extra_cull_margin=.4
			add_child(patch)

func _fan(st:SurfaceTool, origin:Vector3, kind:int, angle:float):
	var petal:=kind>=2
	var width:=6 if petal else 36
	var depth:=5 if petal else 3
	var radial:=Vector3(cos(angle),0,sin(angle))
	var side:=radial.cross(Vector3.UP)
	var rows:=[]
	for j in depth+1:
		var t:=j/float(depth)
		var row:=[]
		for i in width+1:
			var u:=i/float(width)
			var p:=origin
			if petal:
				var curve:=(u-.5)*pow(maxf(0.,sin(PI*pow(t,1.21))),.64)
				p+=side*curve*.091+radial*(.009+t*(.131 if kind==2 else .063)+.014*sin(t*PI))
				p.y+=.067*curve*curve+.071*pow(t,1.5)+(.073*t if kind==3 else 0.)+.019*t*sin(angle*1.42)
			else:
				var a:=u*6.13
				var r:=(.256+.017*sin(a*5.))*t
				p+=Vector3(cos(a)*r,0,sin(a)*r)
				p.y+=r*(.057 if kind==0 else .18+.135*cos(a))+.013*sin(7.*a)*t
			row.append([p,Vector2(u,t),float(kind)])
		rows.append(row)
	for j in depth:
		for i in width:
			for tri in [[0,1,2],[2,3,0]]:
				if j==0 and tri[0]==2:continue # radial origin
				if petal and j==depth-1 and tri[0]==0:continue # joined tip
				var corners=[rows[j][i],rows[j+1][i],rows[j+1][i+1],rows[j][i+1]]
				for k in tri:
					var v=corners[k]
					st.set_uv(v[1])
					st.set_uv2(Vector2(v[2],0))
					st.add_vertex(v[0])

func _model(kind:int)->Mesh:
	var st:=SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var top:Vector3=Vector3.UP*[.024,.182,.375][kind]
	if kind>0:
		for i in 6:
			for uv in [Vector2.ZERO,Vector2.RIGHT,Vector2.ONE,Vector2.ONE,Vector2.DOWN,Vector2.ZERO]:
				var angle:float=TAU*(i+uv.x)/6.
				st.set_uv(uv)
				st.set_uv2(Vector2(4.,0))
				st.add_vertex(Vector3(.006*cos(angle),lerpf(-.04,top.y,uv.y),.006*sin(angle)))
	if kind==2:
		for k in 17:_fan(st,top,2 if k<9 else 3,2.4*k)
	else:_fan(st,top,kind,0.)
	st.index()
	st.generate_normals()
	return st.commit()
