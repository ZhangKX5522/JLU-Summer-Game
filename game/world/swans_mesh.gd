extends RefCounted
## One shared set of meshes for the pair. The only skinned part is the neck:
## the two profiles have corresponding radial sections and a common root.
const DOWN:=Color(.64,.685,.758)
const IVORY:=Color(.807,.816,.839)
const INK:=Color(.004,.005,.008)
const BILL:=Color(.9,.201,.034)
const UPRIGHT:=Vector3(0.,.592,-.024)
const DRINK:=Vector3(0.,.034,-.474)
var _base:=0
var body:=_body()
var neck:=_neck()
var head:=_head()
var jaw:=_jaw()
var wings:=[_wing(-1.),_wing(1.)]
var foot:=_foot()

# Each row is (z, height, half-width, half-depth) in metres.
func _loft(st:SurfaceTool,rows:Array,tint:Color,x:=0.,count:=16):
	if rows.size()>=5:
		var smooth:Array[Vector4]=[]
		for j in rows.size()-1:
			var a:Vector4=rows[maxi(0,j-1)]
			var b:Vector4=rows[j]
			var c:Vector4=rows[j+1]
			var d:Vector4=rows[mini(j+2,rows.size()-1)]
			smooth.append(b)
			smooth.append((9.*(b+c)-a-d)/16.)
		smooth.append(rows.back())
		rows=smooth
	for k in rows.size():
		var r:Vector4=rows[k]
		var diff:Vector4=rows[mini(k+1,rows.size()-1)]-rows[maxi(k-1,0)]
		var up:=Vector3(0,diff.x,-diff.y).normalized()
		for j in count:
			var a:=TAU*j/count
			var p:=Vector3(x+r.z*cos(a),r.y,r.x)+up*(r.w*sin(a))
			var light:=.77+.23*smoothstep(-.11,.12,p.y)
			st.set_color(Color(tint.r*light,tint.g*light,tint.b*light,1.))
			st.add_vertex(p)
			if k==0:continue
			var u:=_base+(k-1)*count+j
			var v:=_base+(k-1)*count+(j+1)%count
			for index in [u,u+count,v,v,u+count,v+count]:st.add_index(index)
	_base+=rows.size()*count

func _finish(st:SurfaceTool)->ArrayMesh:
	_base=0
	st.generate_normals()
	var result:=st.commit()
	var mat:=StandardMaterial3D.new()
	mat.vertex_color_use_as_albedo=true
	mat.roughness=.68
	result.surface_set_material(0,mat)
	return result

func _body()->ArrayMesh:
	var s:=SurfaceTool.new()
	s.begin(Mesh.PRIMITIVE_TRIANGLES)
	_loft(s,[Vector4(-.432,.101,.001,.001),Vector4(-.412,.096,.073,.095),
		Vector4(-.35,.086,.123,.157),Vector4(-.24,.073,.153,.176),Vector4(-.075,.069,.186,.192),
		Vector4(.088,.076,.196,.199),Vector4(.26,.086,.154,.163),Vector4(.405,.108,.107,.109),
		Vector4(.56,.151,.067,.046),Vector4(.654,.209,.001,.001)],DOWN,0.,32)
	for j in range(-2,3):
		var h:=.203-.015*absf(j)
		_loft(s,[Vector4(.284,.119,.002,.002),Vector4(.43,.131,.039,.049),
			Vector4(.55,h-.032,.031,.033),Vector4(.642,h+.016,.014,.013),
			Vector4(.692-.021*absf(j),h+.04,.001,.001)],DOWN.lerp(IVORY,.66), .027*j,12)
	return _finish(s)

func _wing(side:float)->ArrayMesh:
	var s:=SurfaceTool.new()
	s.begin(Mesh.PRIMITIVE_TRIANGLES)
	_loft(s,[Vector4(-.147,.004,.001,.001),Vector4(-.064,.021,.067,.09),
		Vector4(.074,.048,.095,.125),Vector4(.265,.076,.088,.116),
		Vector4(.425,.091,.05,.072),Vector4(.585,.119,.001,.001)],IVORY)
	# Outer primaries nest under progressively shorter, warmer coverts.
	for j in 7:
		var h:=.018+.019*j
		var length:=.424+.031*j+.015*sin(j*2.8)
		_loft(s,[Vector4(.007,h-.031,.001,.001),Vector4(.17,h-.013,.041,.053),
			Vector4(.296,h,.038,.047),Vector4(length-.082,h+.012,.024,.034),
			Vector4(length-.027,h+.027,.01,.013),Vector4(length,h+.041,.001,.001)],
			DOWN.lerp(IVORY,.24+.12*j),side*(.053-.0065*j),12)
	for j in 5:
		var h:=.021+.023*j
		var length:=.28+.039*j+.012*sin(j*2.)
		_loft(s,[Vector4(-.084,h-.059,.001,.001),Vector4(.019,h-.044,.046,.057),
			Vector4(.138,h-.008,.047,.053),Vector4(length-.071,h+.019,.025,.033),
			Vector4(length,h+.041,.001,.001)],DOWN.lerp(IVORY,.63+.08*j),side*(.054-.004*j),12)
	return _finish(s)

func _neck()->ArrayMesh:
	var s:=SurfaceTool.new()
	s.begin(Mesh.PRIMITIVE_TRIANGLES)
	_loft(s,[Vector4(.011,-.05,.106,.099),Vector4(-.026,.056,.083,.091),
		Vector4(-.041,.123,.066,.074),Vector4(-.035,.196,.052,.058),
		Vector4(-.008,.29,.047,.049),Vector4(.034,.395,.042,.046),
		Vector4(.06,.48,.042,.046),Vector4(.069,.53,.043,.047),
		Vector4(.056,.579,.045,.046),Vector4(.024,.605,.047,.048),
		Vector4(-.015,.606,.045,.044),Vector4(-.024,.592,.012,.011)],IVORY,0.,20)
	var rest:=_finish(s)
	s=SurfaceTool.new()
	s.begin(Mesh.PRIMITIVE_TRIANGLES)
	_loft(s,[Vector4(.011,-.05,.106,.099),Vector4(-.044,.056,.083,.091),
		Vector4(-.08,.12,.066,.074),Vector4(-.12,.186,.052,.058),
		Vector4(-.179,.225,.047,.049),Vector4(-.254,.238,.042,.046),
		Vector4(-.335,.228,.042,.046),Vector4(-.402,.192,.043,.047),
		Vector4(-.448,.141,.045,.047),Vector4(-.465,.09,.049,.051),
		Vector4(-.472,.047,.045,.044),Vector4(-.474,.034,.012,.011)],IVORY,0.,20)
	var shape:=_finish(s).surface_get_arrays(0)
	shape[Mesh.ARRAY_COLOR]=null
	shape[Mesh.ARRAY_INDEX]=null
	var result:=ArrayMesh.new()
	result.add_blend_shape("Drink")
	result.blend_shape_mode=Mesh.BLEND_SHAPE_MODE_NORMALIZED
	result.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,rest.surface_get_arrays(0),[shape])
	result.surface_set_material(0,rest.surface_get_material(0))
	return result

func _head()->ArrayMesh:
	var s:=SurfaceTool.new()
	s.begin(Mesh.PRIMITIVE_TRIANGLES)
	_loft(s,[Vector4(.074,.012,.001,.001),Vector4(.041,.012,.047,.053),
		Vector4(.005,.006,.055,.062),Vector4(-.035,0,.052,.054),
		Vector4(-.067,-.009,.041,.042),Vector4(-.087,-.013,.019,.019)],IVORY,0.,24)
	# Black mask, cere and knob, orange upper and lower bill with a dark nail.
	_loft(s,[Vector4(-.039,.002,.027,.023),Vector4(-.065,-.003,.043,.038),
		Vector4(-.082,-.018,.037,.037),Vector4(-.11,-.025,.026,.023)],INK)
	_loft(s,[Vector4(-.058,.014,.001,.001),Vector4(-.078,.011,.026,.019),
		Vector4(-.094,.004,.021,.016),Vector4(-.102,-.002,.001,.001)],INK)
	_loft(s,[Vector4(-.078,-.018,.029,.024),Vector4(-.102,-.024,.028,.021),
		Vector4(-.138,-.042,.022,.012),Vector4(-.163,-.048,.019,.008),
		Vector4(-.175,-.05,.012,.005)],BILL)
	_loft(s,[Vector4(-.16,-.048,.017,.008),Vector4(-.176,-.05,.013,.006),
		Vector4(-.181,-.051,.001,.001)],INK)
	_loft(s,[Vector4(-.071,-.034,.029,.008),Vector4(-.102,-.042,.028,.003),
		Vector4(-.158,-.055,.019,.004),Vector4(-.174,-.054,.008,.003)],INK)
	for side in [-1.,1.]:
		_loft(s,[Vector4(-.079,-.002,.001,.001),Vector4(-.047,.006,.012,.011),
			Vector4(-.032,.012,.012,.01),Vector4(-.02,.015,.001,.001)],INK,.044*side,12)
		_loft(s,[Vector4(-.047,.012,.001,.001),Vector4(-.036,.012,.011,.01),
			Vector4(-.027,.012,.001,.001)],Color(.027,.019,.016),.051*side,16)
		_loft(s,[Vector4(-.042,.015,.001,.001),Vector4(-.039,.015,.0025,.0025),
			Vector4(-.037,.015,.001,.001)],IVORY,.062*side,10)
		_loft(s,[Vector4(-.125,-.022,.001,.001),Vector4(-.118,-.02,.003,.003),
			Vector4(-.11,-.019,.001,.001)],INK,.018*side,10)
	return _finish(s)

func _jaw()->ArrayMesh:
	var s:=SurfaceTool.new()
	s.begin(Mesh.PRIMITIVE_TRIANGLES)
	_loft(s,[Vector4(.001,-.003,.023,.008),Vector4(-.035,-.012,.022,.006),
		Vector4(-.081,-.021,.016,.004),Vector4(-.092,-.019,.001,.001)],BILL.darkened(.31))
	return _finish(s)

func _foot()->ArrayMesh:
	var s:=SurfaceTool.new()
	s.begin(Mesh.PRIMITIVE_TRIANGLES)
	var slate:=Color(.041,.035,.033)
	_loft(s,[Vector4(0,.01,.026,.018),Vector4(.012,.042,.019,.016),
		Vector4(.042,.098,.022,.02),Vector4(.025,.166,.035,.034),
		Vector4(-.015,.219,.044,.051)],slate,0.,12)
	_loft(s,[Vector4(.026,.015,.002,.002),Vector4(.003,.016,.026,.014),
		Vector4(-.069,.011,.046,.008),Vector4(-.121,.009,.057,.006),
		Vector4(-.146,.01,.001,.001)],slate,0.,12)
	for side in [-1.,0.,1.]:
		_loft(s,[Vector4(-.056,.011,.005,.005),Vector4(-.11,.016,.01,.008),
			Vector4(-.16+.018*absf(side),.009,.003,.003)],slate.lightened(.034),side*.04,8)
	return _finish(s)
