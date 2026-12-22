extends RefCounted
## Batch enamel, rubber, fittings and reflective markings into a single
## vertex-coloured mesh per moving assembly. All dimensions are in metres.
const INK=Color("182129")
const TYRE=Color("212327")
const RUBBER=Color("30373a")
const STEEL=Color("8d9ca0")
const BRIGHT=Color("cbd5da")
const CREAM=Color("f1eedd")
const BLUE=Color("046873")
const TEAL=Color("1c9797")
const JADE=Color("3cd6ce")
const GOLD=Color("f9ad35")
const RED=Color("c73533")
const WHITE=Color("fff5d5")
var v:=PackedVector3Array()
var n:=PackedVector3Array()
var tint:=PackedColorArray()
var ix:=PackedInt32Array()

func quad(a:Vector3,b:Vector3,c:Vector3,d:Vector3,color:Color):
	var count:=v.size()
	var normal:=(b-a).cross(d-a).normalized()
	for p in [a,b,c,d]:
		v.append(p)
		n.append(normal)
		tint.append(color.srgb_to_linear())
	ix.append_array(PackedInt32Array([count,count+2,count+1,count,count+3,count+2]))

func box(p:Vector3,size:Vector3,color:Color,r:=Basis.IDENTITY):
	var axes:=[r.x*size.x*.5,r.y*size.y*.5,r.z*size.z*.5]
	for i in 3:
		var a:Vector3=axes[i]
		var b:Vector3=axes[(i+1)%3]
		var c:Vector3=axes[(i+2)%3]
		quad(p+a-b-c,p+a+b-c,p+a+b+c,p+a-b+c,color)
		quad(p-a+b-c,p-a-b-c,p-a-b+c,p-a+b+c,color)

func bar(a:Vector3,b:Vector3,width:float,depth:float,color:Color):
	var up:=Vector3.FORWARD if absf(b.y-a.y)>(b-a).length()*.99 else Vector3.UP
	box((a+b)*.5,Vector3(width,depth,a.distance_to(b)),color,Basis.looking_at(b-a,up))

func tube(a:Vector3,b:Vector3,radius:float,color:Color,sides:=12):
	var axis:=a.direction_to(b)
	var arm:=axis.cross(Vector3.UP if absf(axis.y)<.9 else Vector3.RIGHT).normalized()*radius
	for i in sides:
		var next:=arm.rotated(axis,TAU/sides)
		quad(a+arm,a+next,b+next,b+arm,color)
		quad(a,a+next,a+next,a+arm,color)
		quad(b,b+arm,b+arm,b+next,color)
		arm=next

func part(parent:Node3D,at:=Vector3.ZERO)->MeshInstance3D:
	var surface:=ArrayMesh.new()
	var data:=[]
	data.resize(Mesh.ARRAY_MAX)
	data[Mesh.ARRAY_VERTEX]=v
	data[Mesh.ARRAY_NORMAL]=n
	data[Mesh.ARRAY_COLOR]=tint
	data[Mesh.ARRAY_INDEX]=ix
	surface.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,data)
	v=PackedVector3Array()
	n=PackedVector3Array()
	tint=PackedColorArray()
	ix=PackedInt32Array()
	var paint:=StandardMaterial3D.new()
	paint.vertex_color_use_as_albedo=true
	paint.roughness=.56
	paint.metallic=.11
	surface.surface_set_material(0,paint)
	var node:=MeshInstance3D.new()
	node.mesh=surface
	parent.add_child(node)
	node.position=at
	node.visibility_range_end=120.
	return node

func lettering(parent:Node3D,at:Vector3,angle:float,word:String,color:Color,h:float):
	var plate:=Label3D.new()
	plate.font=preload("res://ui/han.ttf")
	plate.font_size=60
	plate.pixel_size=h/60.
	plate.text=word
	plate.outline_size=0
	plate.modulate=color
	plate.double_sided=false
	plate.position=at
	plate.rotation.y=angle
	plate.texture_filter=BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	plate.visibility_range_end=31.
	parent.add_child(plate)

# Short corner markings keep the entrance clear and remain visible after
# the vehicle leaves. Omit corners which would hang over a raised curb.
func bay(parent:Node3D,rack:Transform3D,town,cart:bool):
	var width:=.878 if cart else .49
	var length:=1.535 if cart else 1.12
	for side in [-1.,1.]:
		for end in [-1.,1.]:
			var corner:=Vector3(side*width,0,end*length)
			var axle:=Vector3(-side*.28,0,0)
			var edge:=Vector3(0,0,-end*.42)
			var h:float=town.level(rack*corner)
			if absf(h-town.level(rack*(corner+axle)))>.024 or absf(h-town.level(rack*(corner+edge)))>.024:continue
			corner.y=h-rack.origin.y+.009
			box(corner+axle*.5,Vector3(.281,.004,.053),CREAM)
			box(corner+edge*.5,Vector3(.053,.004,.42),CREAM)
			box(corner+edge*.78+axle*.36,Vector3(.042,.005,.18),TEAL)
	if v.is_empty():return
	var lines:=part(parent)
	lines.transform=rack
	lines.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	lines.visibility_range_end=50.

func crate(parent:Node3D,p:Vector3,color:Color)->MeshInstance3D:
	# Foam-lined flight case with aluminium edging and recessed latches.
	box(Vector3(0,.169,0),Vector3(.42,.326,.49),color)
	for y in [.013,.275,.328]:
		box(Vector3(0,y,0),Vector3(.434,.018,.504),BRIGHT)
	for side in [-1.,1.]:
		for end in [-1.,1.]:
			box(Vector3(side*.209,.171,end*.244),Vector3(.017,.319,.017),STEEL)
			box(Vector3(side*.12,.275,end*.251),Vector3(.044,.062,.014),INK)
			box(Vector3(side*.12,.275,end*.263),Vector3(.025,.048,.011),BRIGHT)
		box(Vector3(.212*side,.174,0),Vector3(.013,.08,.147),INK)
		bar(Vector3(.227*side,.174,-.06),Vector3(.227*side,.174,.06),.014,.018,BRIGHT)
		box(Vector3(side*.08,.175,0),Vector3(.027,.349,.51),RUBBER)
	box(Vector3(0,.344,0),Vector3(.101,.013,.064),CREAM)
	var node:=part(parent,p)
	node.visible=false
	return node

func assist(bike:Node3D,number:=4)->MeshInstance3D:
	# Keep the original steering, pedals and fork geometry for hand and
	# shoe contact. The battery is under the deck, above the rear tyre.
	for side in [-1.,1.]:
		var x:float=side*.133
		bar(Vector3(x,.74,.36),Vector3(x,.74,.923),.027,.027,BLUE)
		for z in [.38,.8]:
			bar(Vector3(x,.739,z),Vector3(side*.095,.347,.54),.017,.024,BLUE)
		bar(Vector3(x,.74,.886),Vector3(x,.483,.877),.024,.033,BLUE)
		bar(Vector3(x,.483,.877),Vector3(x,.37,.58),.024,.033,BLUE)
		box(Vector3(side*.127,.61,.612),Vector3(.038,.207,.405),BLUE)
		box(Vector3(side*.148,.664,.612),Vector3(.012,.024,.41),JADE)
		box(Vector3(side*.151,.586,.66),Vector3(.01,.053,.24),INK)
		for i in 5:
			box(Vector3(side*.158,.586,.567+i*.045),Vector3(.006,.028,.029),JADE)
	box(Vector3(0,.778,.615),Vector3(.358,.048,.591),RUBBER)
	box(Vector3(0,.801,.615),Vector3(.397,.024,.608),TEAL)
	box(Vector3(0,.736,.925),Vector3(.292,.102,.054),INK)
	box(Vector3(0,.739,.954),Vector3(.239,.049,.012),RED)
	tube(Vector3(-.063,.34,.54),Vector3(.063,.34,.54),.10,STEEL,20)
	tube(Vector3(-.076,.34,.54),Vector3(.076,.34,.54),.078,BLUE,20)
	part(bike)
	for side in [-1.,1.]:
		lettering(bike,Vector3(side*.159,.724,.605),side*PI*.5,"助力  %02d"%number,WHITE,.042)
	return crate(bike,Vector3(0,.816,.626),GOLD)

func wheel(parent:Node3D,x:float,z:float)->Node3D:
	var side:=signf(x)
	var up:=Vector3.UP
	for i in 32:
		var next:=up.rotated(Vector3.RIGHT,TAU/32.)
		var profile:=[Vector2(.066,.135),Vector2(.094,.211),Vector2(.066,.252),Vector2(-.066,.252),Vector2(-.094,.211),Vector2(-.066,.135)]
		for j in range(1,profile.size()):
			var p:Vector2=profile[j-1]
			var q:Vector2=profile[j]
			quad(Vector3.RIGHT*p.x+up*p.y,Vector3.RIGHT*q.x+up*q.y,
				Vector3.RIGHT*q.x+next*q.y,Vector3.RIGHT*p.x+next*p.y,
				RUBBER if i%2==0 and j==3 else TYRE)
		up=next
	tube(Vector3.LEFT*.075,Vector3.RIGHT*.075,.144,STEEL,24)
	tube(Vector3.LEFT*.080,Vector3.RIGHT*.080,.122,INK,20)
	for i in 6:
		var rot:=Basis(Vector3.RIGHT,i*TAU/6)
		box(Vector3.RIGHT*.082*side+rot.y*.081,Vector3(.013,.092,.041),BRIGHT,rot)
		var hub:=rot.y*.033
		tube(hub+Vector3.RIGHT*.096*side,hub+Vector3.RIGHT*.105*side,.008,INK,6)
	tube(Vector3.LEFT*.095,Vector3.RIGHT*.095,.053,BRIGHT)
	var pivot:=Node3D.new()
	parent.add_child(pivot)
	pivot.position=Vector3(x,.252,z)
	part(pivot)
	return pivot

func hull(parent:Node3D,number:=3):
	# Centre steering console, low running boards and independent rear bed.
	box(Vector3(0,.254,.03),Vector3(1.014,.153,2.52),INK)
	box(Vector3(0,.341,-.435),Vector3(1.166,.052,1.47),RUBBER)
	box(Vector3(0,.496,-.012),Vector3(1.089,.305,.455),BLUE)
	box(Vector3(0,.496,-.947),Vector3(1.15,.334,.526),BLUE)
	box(Vector3(0,.73,-.958),Vector3(1.234,.27,.675),TEAL)
	box(Vector3(0,.894,-.928),Vector3(1.232,.082,.616),CREAM)
	box(Vector3(0,.931,-.94),Vector3(1.14,.025,.44),TEAL)
	box(Vector3(0,.344,-1.308),Vector3(1.278,.16,.131),INK)
	box(Vector3(0,.603,-1.298),Vector3(.704,.148,.052),INK)
	for row in 3:
		box(Vector3(0,.55+row*.05,-1.326),Vector3(.666,.009,.015),STEEL)
	lettering(parent,Vector3(0,.784,-1.298),PI,"J L U   /   %02d"%number,WHITE,.073)
	for side in [-1.,1.]:
		var x:float=side*.553
		box(Vector3(side*.471,.672,-1.3),Vector3(.238,.132,.052),INK)
		box(Vector3(side*.46,.674,-1.332),Vector3(.164,.094,.029),WHITE)
		box(Vector3(side*.567,.674,-1.332),Vector3(.043,.094,.03),GOLD)
		for z in [-.81,.81]:
			for i in 10:
				var angle:=PI*(i-4.5)/10.
				box(Vector3(x,.25,.0+z)+Vector3(0,.294,0).rotated(Vector3.RIGHT,angle),
					Vector3(.233,.026,.096),INK,Basis(Vector3.RIGHT,angle))
		box(Vector3(x,.232,-.19),Vector3(.228,.058,.585),STEEL)
		for i in 7:
			box(Vector3(x,.266,-.43+i*.078),Vector3(.21,.012,.033),RUBBER)
		box(Vector3(side*.249,.681,0),Vector3(.477,.092,.417),INK)
		box(Vector3(side*.249,.731,-.015),Vector3(.462,.026,.371),RUBBER)
		# Leave room between the driver's seat and backrest for the pack.
		var back:=.307 if side<0. else .174
		if side<0.:box(Vector3(side*.249,.688,.24),Vector3(.46,.087,.148),INK)
		box(Vector3(side*.249,.959,back),Vector3(.452,.452,.083),RUBBER,Basis(Vector3.RIGHT,.103))
		# Roof rails and view mirrors.
		bar(Vector3(x,.912,-.975),Vector3(x,1.865,-.729),.039,.05,INK)
		bar(Vector3(x,.663,.236),Vector3(x,1.865,.236),.041,.052,INK)
		bar(Vector3(x,1.197,-.902),Vector3(x*1.18,1.284,-.91),.017,.017,INK)
		box(Vector3(x*1.18,1.312,-.91),Vector3(.061,.145,.051),INK)
		box(Vector3(x*1.18,1.312,-.882),Vector3(.053,.133,.01),STEEL)
	box(Vector3(0,1.841,-.309),Vector3(1.295,.045,1.335),INK)
	box(Vector3(0,1.886,-.309),Vector3(1.329,.06,1.352),CREAM)
	box(Vector3(0,1.924,-.309),Vector3(1.22,.018,1.234),CREAM)
	# Cargo deck and slatted tailgate.
	box(Vector3(0,.616,.798),Vector3(1.288,.084,1.081),RUBBER)
	box(Vector3(0,.721,1.302),Vector3(1.278,.146,.074),TEAL)
	box(Vector3(0,.399,1.294),Vector3(1.303,.105,.103),INK)
	for side in [-1.,1.]:
		box(Vector3(side*.61,.764,.77),Vector3(.068,.216,1.029),BLUE)
		for z in [.3,1.276]:
			box(Vector3(.61*side,.869,z),Vector3(.046,.388,.047),STEEL)
		bar(Vector3(.61*side,1.06,.274),Vector3(.61*side,1.06,1.305),.043,.047,STEEL)
		bar(Vector3(.61*side,.967,.274),Vector3(.61*side,.967,1.305),.018,.024,STEEL)
		lettering(parent,Vector3(.646*side,.774,.783),side*PI*.5,"校 园 器 材   /   %02d"%number,CREAM,.091)
		box(Vector3(.476*side,.516,1.281),Vector3(.246,.112,.113),INK)
		box(Vector3(.439*side,.515,1.343),Vector3(.141,.087,.018),RED)
		box(Vector3(.55*side,.515,1.343),Vector3(.052,.087,.018),GOLD)
		for i in 4:
			box(Vector3(side*(.31+i*.071),.723,1.342),Vector3(.068,.046,.01),RED if i%2 else WHITE)
	lettering(parent,Vector3(0,.723,1.342),0.,"器 材 车",WHITE,.091)
	tube(Vector3(-.248,.71,-.639),Vector3(-.248,1.06,-.475),.028,INK)
	box(Vector3(0,.898,-.642),Vector3(1.219,.119,.182),INK)
	for i in 3:
		box(Vector3(-.355+i*.105,.929,-.547),Vector3(.085,.046,.015),JADE if i==0 else STEEL)
	part(parent)
	# One lightly tinted windshield. Preserve the sightline to the driver.
	var glass:=BoxMesh.new()
	glass.size=Vector3(1.08,.842,.012)
	var tint_mat:=StandardMaterial3D.new()
	tint_mat.albedo_color=Color(.37,.66,.74,.18)
	tint_mat.transparency=BaseMaterial3D.TRANSPARENCY_ALPHA
	tint_mat.cull_mode=BaseMaterial3D.CULL_DISABLED
	glass.material=tint_mat
	var pane:=MeshInstance3D.new()
	pane.mesh=glass
	pane.position=Vector3(0,1.37,-.854)
	pane.rotation.x=.253
	pane.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	pane.visibility_range_end=65.
	parent.add_child(pane)

func steering(parent:Node3D)->MeshInstance3D:
	var arm:=Vector3.UP*.165
	for i in 24:
		var next:=arm.rotated(Vector3.BACK,TAU/24.)
		tube(arm,next,.014,INK,6)
		if i%8==0:bar(Vector3.ZERO,arm,.022,.016,STEEL)
		arm=next
	tube(Vector3.FORWARD*.024,Vector3.BACK*.024,.047,INK)
	return part(parent,Vector3(-.248,1.074,-.475))

# One low dipped beam per rig. On the e-bike both the reflector and the
# beam follow the steering fork. The stop light is separate from dusk mode.
class Lights:
	var beam:=SpotLight3D.new()
	var head:=StandardMaterial3D.new()
	var tail:=StandardMaterial3D.new()
	var left:=StandardMaterial3D.new()
	var right:=StandardMaterial3D.new()
	var reverse:=StandardMaterial3D.new()
	var _state:=-1

	func _lamp(parent:Node3D,p:Vector3,size:Vector3,paint:StandardMaterial3D):
		var cover:=BoxMesh.new()
		cover.size=size
		cover.material=paint
		var node:=MeshInstance3D.new()
		node.mesh=cover
		node.position=p
		node.visibility_range_end=70.
		node.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		parent.add_child(node)

	func _init(vehicle,cart:bool):
		for paint in [head,tail]:
			paint.albedo_color=Color("ffedd3") if paint==head else Color("d52323")
			paint.emission_enabled=true
			paint.emission=paint.albedo_color
		for paint in [left,right,reverse]:
			paint.albedo_color=Color("ffa31f") if paint!=reverse else Color("c9dbe7")
			paint.emission_enabled=true
			paint.emission=paint.albedo_color
		if cart:
			for side in [-1.,1.]:
				var turn:=left if side<0. else right
				_lamp(vehicle,Vector3(side*.55,.515,1.354),Vector3(.05,.083,.006),turn)
				_lamp(vehicle,Vector3(side*.567,.674,-1.347),Vector3(.043,.09,.008),turn)
				_lamp(vehicle,Vector3(side*.348,.514,1.341),Vector3(.034,.068,.009),reverse)
				_lamp(vehicle,Vector3(side*.46,.674,-1.347),Vector3(.155,.087,.008),head)
				_lamp(vehicle,Vector3(side*.439,.515,1.353),Vector3(.139,.083,.006),tail)
			vehicle.add_child(beam)
			beam.position=Vector3(0,.68,-1.39)
		else:
			var p:Vector3=Vector3(0,.85,-.756)-vehicle._fork.position
			_lamp(vehicle,Vector3(-.131,.739,.957),Vector3(.023,.057,.009),left)
			_lamp(vehicle,Vector3(.131,.739,.957),Vector3(.023,.057,.009),right)
			_lamp(vehicle._fork,p,Vector3(.122,.063,.037),head)
			_lamp(vehicle,Vector3(0,.739,.961),Vector3(.228,.044,.005),tail)
			vehicle._fork.add_child(beam)
			beam.position=p+Vector3.FORWARD*.052
		beam.rotation.x=-.184
		beam.spot_range=13. if cart else 9.5
		beam.spot_angle=29.
		beam.spot_attenuation=.66
		beam.light_color=Color("ffe7be")
		beam.light_energy=6. if cart else 3.1
		toggle(false,false)

	func toggle(dipped:bool,braking:bool,backing:=false,indicator:=0):
		var now:=int(dipped)+int(braking)*2+int(backing)*4+(indicator+1)*8
		if now==_state:return
		_state=now
		beam.visible=dipped
		head.emission_energy_multiplier=4. if dipped else 0.
		tail.emission_energy_multiplier=5. if braking else (1. if dipped else 0.)
		left.emission_energy_multiplier=6. if indicator<0 else 0.
		right.emission_energy_multiplier=6. if indicator>0 else 0.
		reverse.emission_energy_multiplier=3. if backing else 0.
