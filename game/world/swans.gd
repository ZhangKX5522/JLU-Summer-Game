extends Node3D
## Qing Lake. The local forward axis is -Z. Cross sections follow the
## sagittal curve, with separate geometry for folded wings and facial marks.
const CENTER:=Vector3(102.,.948,-598.)
const DOWN:=Color(.625,.698,.803)
const IVORY:=Color(.794,.809,.825)
const INK:=Color(.006,.007,.009)
const BILL:=Color(.87,.217,.051)
var birds:Array[Node3D]=[]
var elapsed:=0.
var _habitat:=true
var _base:=0

func _ready():
	var body:=_body()
	var neck:=_neck()
	var wake:=PlaneMesh.new()
	wake.size=Vector2(1.76,2.8)
	wake.subdivide_width=12
	wake.subdivide_depth=18
	var surface:=ShaderMaterial.new()
	surface.shader=preload("res://world/swans.gdshader")
	wake.material=surface
	for i in 2:
		var bird:=Node3D.new()
		add_child(bird)
		birds.append(bird)
		var torso:=_part(bird,body)
		if i==1:torso.scale=Vector3.ONE*.927
		var head:=_part(torso,neck)
		head.position=Vector3(0,.117,-.281)
		var trail:=_part(bird,wake)
		trail.position.z=.56
		trail.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		trail.visibility_range_end=68.
	seek(0.)

func _part(parent:Node3D,mesh:Mesh)->MeshInstance3D:
	var part:=MeshInstance3D.new()
	part.mesh=mesh
	part.visibility_range_end=171.
	part.visibility_range_end_margin=31.
	part.visibility_range_fade_mode=GeometryInstance3D.VISIBILITY_RANGE_FADE_SELF
	parent.add_child(part)
	return part

func set_climate(weights:Vector4,air:Vector4):
	visible=_habitat and weights.w<.18 and air.z<.36

static func route(t:float,i:int)->Vector3:
	var a:=t*.031-.215*i
	var radius:=11.-i*1.47+.37*sin(3.*a)
	return CENTER+Vector3(radius*sin(a),0,-radius*cos(a))

func seek(t:float):
	elapsed=t
	for i in 2:
		var bird:=birds[i]
		var p:=route(t,i)
		if get_parent().surface(p)!=6:
			_habitat=false
			hide()
			return
		bird.position=p
		bird.look_at(route(t+.15,i))
		var body:=bird.get_child(0) as Node3D
		body.position.y=.008*sin(t*1.29+2.*i)
		body.rotation.x=.017*sin(.98*t+i)
		var head:=body.get_child(0) as Node3D
		head.rotation.y=.18*sin(.47*t+3.2*i)
		head.rotation.x=-.047+.049*sin(.62*t+i)-.17*i-.51*pow(maxf(0.,sin(.23*t+1.17*i)),5.)

func _process(dt:float):
	if not visible:return
	var cam:=get_viewport().get_camera_3d()
	if cam and cam.global_position.distance_squared_to(CENTER)>185.*185.:return
	seek(elapsed+dt)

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
			var light:=.67+.33*smoothstep(-.064,.23,p.y)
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
	_loft(s,[Vector4(-.416,.079,.001,.001),Vector4(-.399,.073,.073,.081),
		Vector4(-.35,.079,.115,.143),Vector4(-.24,.073,.153,.176),Vector4(-.075,.069,.186,.192),
		Vector4(.088,.076,.196,.199),Vector4(.26,.086,.154,.163),Vector4(.405,.108,.107,.109),
		Vector4(.56,.151,.067,.046),Vector4(.654,.209,.001,.001)],DOWN,0.,24)
	for side in [-1.,1.]:
		_loft(s,[Vector4(-.238,.114,.001,.001),Vector4(-.15,.133,.069,.095),
			Vector4(.015,.158,.092,.131),Vector4(.156,.176,.081,.121),Vector4(.317,.19,.059,.083),
			Vector4(.497,.22,.001,.001)],IVORY,side*.115)
		for j in 5:
			var h:=.082+.029*j
			_loft(s,[Vector4(-.088,h,.001,.001),Vector4(.102,h,.029,.046),
				Vector4(.22,h+.018,.028,.038),Vector4(.314+.018*j,h+.045,.016,.017),Vector4(.372+.025*j,h+.061,.001,.001)],
				DOWN.lerp(IVORY,.14*j),side*(.18-.012*j),10)
	return _finish(s)

func _neck()->ArrayMesh:
	var s:=SurfaceTool.new()
	s.begin(Mesh.PRIMITIVE_TRIANGLES)
	_loft(s,[Vector4(.011,-.05,.106,.099),Vector4(-.026,.056,.083,.091),
		Vector4(-.041,.123,.066,.074),Vector4(-.035,.196,.052,.058),
		Vector4(-.008,.29,.047,.049),Vector4(.034,.395,.042,.046),
		Vector4(.06,.48,.042,.046),Vector4(.068,.535,.043,.047),Vector4(.058,.58,.045,.047),
		Vector4(.025,.61,.05,.049),Vector4(-.015,.614,.052,.054),Vector4(-.05,.605,.05,.052),
		Vector4(-.082,.586,.037,.039),Vector4(-.09,.583,.011,.013)],IVORY,0.,20)
	_loft(s,[Vector4(-.058,.585,.03,.035),Vector4(-.094,.575,.031,.03),
		Vector4(-.114,.565,.028,.024),Vector4(-.127,.56,.018,.016)],INK)
	_loft(s,[Vector4(-.075,.595,.001,.001),Vector4(-.095,.594,.026,.024),
		Vector4(-.111,.586,.018,.014),Vector4(-.117,.584,.001,.001)],INK)
	_loft(s,[Vector4(-.095,.575,.027,.024),Vector4(-.116,.557,.026,.021),
		Vector4(-.167,.533,.021,.011),Vector4(-.191,.525,.015,.007)],BILL)
	_loft(s,[Vector4(-.18,.528,.018,.008),Vector4(-.193,.524,.014,.007),
		Vector4(-.198,.523,.001,.001)],INK)
	for side in [-1.,1.]:
		_loft(s,[Vector4(-.106,.588,.001,.001),Vector4(-.07,.6,.012,.01),
			Vector4(-.054,.607,.01,.009),Vector4(-.036,.608,.001,.001)],INK,.041*side,10)
		_loft(s,[Vector4(-.065,.608,.001,.001),Vector4(-.055,.608,.009,.009),
			Vector4(-.046,.608,.001,.001)],INK,.048*side,12)
		_loft(s,[Vector4(-.059,.611,.001,.001),Vector4(-.057,.611,.002,.002),
			Vector4(-.055,.611,.001,.001)],IVORY,.055*side,8)
	return _finish(s)
