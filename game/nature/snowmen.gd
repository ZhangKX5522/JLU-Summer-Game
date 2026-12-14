extends Node3D
## Temporary snow sculptures. Footprints are deliberately outside paths and
## parking areas. Their positions and hats are interpretations of the photos.
const PITCH:=Vector3(-110.1,0.,-619.34)
const LAW:=Vector3(-579.7,0.,-956.22)
var town
var _material:=ShaderMaterial.new()
var _snow:=Color("f5f8fc")
var _coal:=Color("30231c")
var _wood:=Color("70452a")
var _surface:SurfaceTool
var _solid:=false
var _weight:=-1.

func _ready():
	_material.shader=preload("res://nature/drift.gdshader")
	_build(PITCH,1.0,-1.67,false)
	_build(LAW,.81,-1.47,true)
	set_winter(0.)

func _piece(mesh:PrimitiveMesh,p:Vector3,s:Vector3,tint:Color,rot:Basis=Basis.IDENTITY):
	var xform:=rot*Basis.from_scale(s)
	var normal:=xform.inverse().transposed()
	var arrays:=mesh.get_mesh_arrays()
	for index in arrays[Mesh.ARRAY_INDEX]:
		_surface.set_normal((normal*arrays[Mesh.ARRAY_NORMAL][index]).normalized())
		_surface.set_color(tint)
		_surface.add_vertex(xform*arrays[Mesh.ARRAY_VERTEX][index]+p)

func _lump(p:Vector3,r:Vector3,c:Color):
	var ball:=SphereMesh.new()
	ball.radius=1.
	ball.height=2.
	ball.radial_segments=32 if r.x>.12 else 12
	ball.rings=20 if r.x>.12 else 7
	_piece(ball,p,r,c)

func _twig(a:Vector3,b:Vector3,r:float,c:Color,ratio:=.5):
	var twig:=CylinderMesh.new()
	twig.height=1.
	twig.top_radius=ratio
	twig.bottom_radius=1.
	twig.radial_segments=9
	_piece(twig,(a+b)*.5,Vector3(r,a.distance_to(b),r),c,Basis(Quaternion(Vector3.UP,(b-a).normalized())))

func _build(p:Vector3,height:float,angle:float,hat:bool):
	p.y=town.level(p)-.014
	var body:=StaticBody3D.new()
	body.position=p
	body.rotation.y=angle
	body.collision_layer=0
	body.collision_mask=0
	add_child(body)
	var block:=CollisionShape3D.new()
	var shape:=CylinderShape3D.new()
	shape.radius=.434*height
	shape.height=1.18*height
	block.shape=shape
	block.position.y=shape.height*.5
	body.add_child(block)
	_surface=SurfaceTool.new()
	_surface.begin(Mesh.PRIMITIVE_TRIANGLES)
	_lump(Vector3(.01,.003,0.),Vector3(.598,.12,.532),_snow)
	for j in 26:
		var f:=j*2.399
		var r:=.433+.157*cos(f*3.9)
		var size:=.096+.058*sin(f*4.7)
		_lump(Vector3(cos(f)*r,.003,sin(f)*r),Vector3(size,.094+.045*cos(f*5.6),size),_snow)
	_lump(Vector3(0.,.325,0.),Vector3(.43,.46,.435),_snow)
	_lump(Vector3(.021,.894,.015),Vector3(.302,.302,.293),_snow)
	for sign_x in [-1.,1.]:
		_lump(Vector3(.025+.091*sign_x,.946+.004*sign_x,.29),Vector3(.026,.025,.016),_coal)
		var elbow:=Vector3(sign_x*.46,.544+.05*sign_x,.005)
		var tip:=Vector3(sign_x*.715,.78+.095*sign_x,-.05)
		_twig(Vector3(sign_x*.232,.437,0.),elbow,.016,_wood,.83)
		_twig(elbow,tip,.013,_wood,.34)
		_twig(elbow.lerp(tip,.58),tip+Vector3(.12*sign_x,-.104,.018),.006,_wood)
		_twig(elbow.lerp(tip,.31),elbow+Vector3(.066*sign_x,.228,.056),.007,_wood)
	_twig(Vector3(.018,.878,.262),Vector3(.031,.85,.46),.041,Color("ef792e"),.13)
	for i in range(-3,4):
		_lump(Vector3(.019+i*.033,.79+i*i*.0037,.289-i*i*.0012),Vector3(.012,.012,.012),_coal)
	for i in 3:
		var h:=.232+.151*i
		var z:=.433*sqrt(1.-pow((h-.325)/.46,2.))
		_lump(Vector3(.01,h,z),Vector3(.027,.026,.022),_coal)
	if hat:
		var red:=Color("b72736")
		_lump(Vector3(.025,1.088,.016),Vector3(.257,.167,.25),red)
		_twig(Vector3(.02,1.158,.013),Vector3(.158,1.445,-.015),.207,red,.13)
		_lump(Vector3(.158,1.445,-.015),Vector3(.065,.061,.065),_snow)
		var brim:=TorusMesh.new()
		brim.inner_radius=.203
		brim.outer_radius=.315
		brim.rings=36
		brim.ring_segments=12
		_piece(brim,Vector3(.02,1.071,.016),Vector3.ONE,_snow,Basis(Vector3.BACK,-.096))
	_surface.index()
	var statue:=MeshInstance3D.new()
	statue.mesh=_surface.commit()
	statue.material_override=_material
	statue.visibility_range_end=144.
	statue.visibility_range_end_margin=24.
	statue.visibility_range_fade_mode=GeometryInstance3D.VISIBILITY_RANGE_FADE_SELF
	statue.extra_cull_margin=.12
	statue.set_meta("height",height)
	body.add_child(statue)
	_surface=null

func set_winter(weight:float):
	if weight==_weight:return
	_weight=weight
	var active:=weight>.24
	if not active and not visible:return
	visible=active
	var amount:=smoothstep(.24,.8,weight)
	for body:StaticBody3D in get_children():
		if (amount>.68)!=_solid:body.collision_layer=1 if amount>.68 else 0
		var model:MeshInstance3D=body.get_child(1)
		model.scale=Vector3.ONE*maxf(.001,amount)*float(model.get_meta("height"))
	_solid=amount>.68
