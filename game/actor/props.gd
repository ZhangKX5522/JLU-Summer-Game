extends RefCounted
## Small original props in metres, one shared surface per object.
const METAL=Color(.055,.061,.082)
const BINDING=Color(.045,.136,.17)
var _surface:=SurfaceTool.new()
var _canopies:Array[Mesh]=[]
var book:Mesh
var ball:Mesh
var vapour:Mesh
var ponytail:Mesh

func _init():
	for tone in ["315879","b96955","e2bb70","657e74","eee7d1","625f83"]:
		_canopies.append(_canopy(Color(tone).srgb_to_linear()))
	book=_paperback()
	ball=SphereMesh.new()
	ball.radius=.119
	ball.height=.238
	ball.radial_segments=24
	ball.rings=14
	var leather:=ShaderMaterial.new()
	leather.shader=preload("res://actor/basket.gdshader")
	ball.material=leather
	vapour=_cloud()
	ponytail=_tail()

func _start():
	_surface.clear()
	_surface.begin(Mesh.PRIMITIVE_TRIANGLES)

func _mesh(gloss:=.74)->Mesh:
	_surface.generate_normals()
	_surface.index()
	var material:=StandardMaterial3D.new()
	material.cull_mode=BaseMaterial3D.CULL_DISABLED
	material.vertex_color_use_as_albedo=true
	material.roughness=gloss
	_surface.set_material(material)
	return _surface.commit()

func _tri(a:Vector3,b:Vector3,c:Vector3,tone:Color):
	_surface.set_color(tone)
	_surface.add_vertex(a)
	_surface.add_vertex(b)
	_surface.add_vertex(c)

func _quad(a:Vector3,b:Vector3,c:Vector3,d:Vector3,tone:Color):
	_tri(a,b,c,tone)
	_tri(a,c,d,tone)

func _shaft(a:Vector3,b:Vector3,r:float,tone:Color,n:=7):
	var forward=a.direction_to(b)
	var side=forward.cross(Vector3.FORWARD if absf(forward.z)<.9 else Vector3.UP).normalized()*r
	for i in n:
		var u=side.rotated(forward,TAU*i/n)
		var v=side.rotated(forward,TAU*(i+1)/n)
		_quad(a+u,b+u,b+v,a+v,tone)
		_tri(a,a+u,a+v,tone)
		_tri(b,b+v,b+u,tone)

func _dome(r:float,a:float)->Vector3:
	var fold=absf(sin(4.*a))
	var wide=.556*r*(1.-.046*fold)
	return Vector3(cos(a)*wide,.945-.252*r*r-.035*r-.017*fold*r,sin(a)*wide)

func _canopy(tone:Color)->Mesh:
	_start()
	_shaft(Vector3(0,-.095,0),Vector3(0,.97,0),.0065,METAL,9)
	_shaft(Vector3(0,-.107,0),Vector3(0,.047,0),.016,Color(.132,.072,.04),11)
	_shaft(Vector3(0,.94,0),Vector3(0,.978,0),.016,METAL)
	for i in 40:
		var a=TAU*i/40.
		var b=TAU*(i+1)/40.
		var cloth=tone*(.915 if i%10<5 else 1.)
		for j in 6:
			var u=j/6.
			var v=(j+1)/6.
			if j==0:_tri(_dome(0,a),_dome(v,a),_dome(v,b),cloth)
			else:_quad(_dome(u,a),_dome(v,a),_dome(v,b),_dome(u,b),cloth)
			if i%5==0:
				_shaft(_dome(u,a)-Vector3.UP*.004,_dome(v,a)-Vector3.UP*.004,.0026,METAL,4)
		if i%5==0:_shaft(Vector3(0,.63,0),_dome(.57,a),.0026,METAL,4)
		_quad(_dome(.981,a),_dome(1.,a),_dome(1.,b),_dome(.981,b),tone.lerp(Color.WHITE,.37))
	return _mesh(.47)

func _paperback()->Mesh:
	_start()
	# Pages bow upwards from the binding. Thin grouped strokes suggest type.
	for sign_x in [-1.,1.]:
		for k in 7:
			var left=k/7.
			var right=(k+1)/7.
			var a=Vector3(sign_x*.142*left,.021*sin(left*2.15)+.02*left,-.104)
			var b=Vector3(sign_x*.142*right,.021*sin(right*2.15)+.02*right,-.104)
			var thick=Vector3.UP*.013
			var depth=Vector3.BACK*.208
			_quad(a,b,b+depth,a+depth,Color(.83,.791,.676)*(.76+.24*right))
			_quad(a-thick,b-thick,b,a,Color(.67,.64,.53))
			_quad(a+depth-thick,a+depth,b+depth,b+depth-thick,Color(.67,.64,.53))
			_quad(b-thick,a-thick,a+depth-thick,b+depth-thick,BINDING)
			if k==6:_quad(b,b-thick,b+depth-thick,b+depth,Color(.77,.72,.64))
			if k in [0,6]:continue
			for i in 18:
				if i==2 or i%5==0 and k==5:continue
				var d=Vector3(0,.00038,.02+i*.0092)
				var line=Vector3.BACK*(.004 if i==0 else .0014)
				_quad(a+d,b+d,b+d+line,a+d+line,Color(.28,.24,.19))
	return _mesh()

func _tail()->Mesh:
	_start()
	for j in 17:
		var a=TAU*j/17.
		var tone=Color(.026,.014,.011)*(.82+.37*sin(j*7.8))
		var p=Vector3(0.,.191,.105)
		for i in 8:
			var u=(i+1)/8.
			var r=.012+.017*sin(u*PI)
			var q=Vector3(r*cos(a)+.018*u,.192-.19*u+.028*sin(PI*u),.103+.076*u+r*sin(a))
			_shaft(p,q,.011-u*.006,tone,4)
			p=q
	_shaft(Vector3(0,.196,.084),Vector3(0,.187,.109),.026,Color(.28,.094,.067))
	return _mesh(.55)

func _cloud()->Mesh:
	_start()
	for i in 3:
		_surface.set_color(Color(i*.5,0,0))
		for p in [Vector2.ZERO,Vector2.RIGHT,Vector2.ONE,Vector2.ONE,Vector2.DOWN,Vector2.ZERO]:
			_surface.set_uv(p)
			_surface.add_vertex(Vector3(p.x-.5,p.y-.5,0.))
	var mist:=ShaderMaterial.new()
	mist.shader=preload("res://actor/breath.gdshader")
	_surface.set_material(mist)
	return _surface.commit()

func part(parent:Node3D,model:Mesh)->MeshInstance3D:
	var prop:=MeshInstance3D.new()
	prop.mesh=model
	parent.add_child(prop)
	return prop

func breath(parent:Node3D,seed:float)->MeshInstance3D:
	var prop:=part(parent,vapour)
	prop.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	prop.extra_cull_margin=.64
	prop.set_instance_shader_parameter("seed",seed)
	prop.visibility_range_end=22.
	return prop
