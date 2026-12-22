extends RefCounted
## Local representation of a campus courier. The bicycle uses the same
## tyre contact, pedal IK, steering and cloth rig as the other students.
const Visitor=preload("res://actor/visitor.gd")
const Fittings=preload("res://after/fleet_mesh.gd")
const PALETTE=[Color("26786d"),Color("3d6088"),Color("b66337"),Color("b23536"),Color("63506f"),Color("557438")]
const PLATES=["校内邮递","图书流转","后勤服务","校园送餐","校报投递","园林养护"]
const Cart=preload("res://after/fleet_cart.gd")
var cart:Cart
var lamps:Fittings.Lights
var actor:Visitor
var body:StaticBody3D
var lamp:StandardMaterial3D
var headlight:MeshInstance3D
var next_pose:=0.
var bell:AudioStreamPlayer3D

func _init(parent,extras,index:int,number:=0):
	actor=Visitor.new()
	parent.add_child(actor)
	var service:=index%3 if number or index<23 else index%PLATES.size()
	var style:=2 if index%4==2 and not number else 3
	actor.outfit(extras._kit,extras._models[style],extras._dyes[(index*5+3)%extras._dyes.size()],
		Visitor.WALK if number else Visitor.RIDE,service%3,style==2,index*.117)
	actor.body.set_instance_shader_parameter("straps",false)
	actor.body.set_instance_shader_parameter("fit",.3+.06*(index%8))
	actor.exposure(1.)
	body=StaticBody3D.new()
	body.collision_layer=0
	body.collision_mask=0
	var block:=CollisionShape3D.new()
	block.shape=BoxShape3D.new()
	block.shape.size=Cart.SIZE if number else Vector3(.54,1.5,1.76)
	block.position.y=Cart.CENTRE.y if number else .82
	body.add_child(block)
	parent.add_child(body)
	bell=AudioStreamPlayer3D.new()
	bell.stream=preload("res://sound/brake.wav")
	bell.max_distance=13.
	bell.unit_size=2.4
	bell.volume_db=-16.
	actor.add_child(bell)
	if number:
		_service_vehicle(number,service)
		return
	# Rack rails and triangulated stays clear the rear wheel and pedals.
	var fit:=Fittings.new()
	var bike:=actor.cycle_visual
	for side in [-1.,1.]:
		var x:float=.14*side
		fit.bar(Vector3(x,.74,.37),Vector3(x,.74,.9),.02,.026,Fittings.STEEL)
		for z in [.42,.81]:
			fit.bar(Vector3(x,.74,z),Vector3(side*.089,.34,.54),.02,.023,Fittings.STEEL)
		fit.bar(Vector3(x,.74,.37),Vector3(0,.68,.216),.02,.02,Fittings.INK)
		fit.lettering(bike,Vector3(.208*side,.927,.666),side*PI*.5,PLATES[service],Fittings.CREAM,.061)
	fit.box(Vector3(0,.918,.666),Vector3(.41,.325,.464),PALETTE[service])
	fit.box(Vector3(0,1.085,.666),Vector3(.428,.044,.483),Fittings.INK)
	fit.box(Vector3(0,1.011,.666),Vector3(.416,.03,.47),Fittings.GOLD)
	fit.box(Vector3(0,.831,.666),Vector3(.416,.014,.47),Fittings.CREAM)
	for x in [-.151,.151]:
		fit.box(Vector3(x,.908,.905),Vector3(.044,.074,.019),Fittings.BRIGHT)
		fit.box(Vector3(x,1.047,.905),Vector3(.046,.108,.018),Fittings.RUBBER)
	fit.lettering(bike,Vector3(0,.924,.905),0.,"JL %02d"%(index+1),Fittings.CREAM,.071)
	_cargo(fit,service)
	fit.part(bike)
	fit.box(Vector3(0,.782,.904),Vector3(.173,.04,.018),Color.WHITE)
	var lens:=fit.part(bike)
	lamp=StandardMaterial3D.new()
	lamp.albedo_color=Color("ba3020")
	lamp.emission_enabled=true
	lamp.emission=Color("ff2f1d")
	lamp.emission_energy_multiplier=.3
	lens.material_override=lamp
	# Fit the existing lens under the basket to the steering fork. Emissive
	# glass reads at distance without allocating a shadow light per bicycle.
	var lens_pos:=Vector3(0,.752,-.831)-bike._fork.position
	fit.tube(lens_pos,lens_pos+Vector3.FORWARD*.003,.032,Color.WHITE)
	headlight=fit.part(bike._fork)
	var light:=StandardMaterial3D.new()
	light.emission_enabled=true
	light.emission=Color("fff3cc")
	light.emission_energy_multiplier=4.
	headlight.material_override=light

# Small cargo differences stay in the existing batched rack mesh.
func _cargo(fit:Fittings,service:int):
	match service:
		3: # Thermal bag with reinforced closure and carrying handles.
			fit.box(Vector3(0,1.146,.668),Vector3(.396,.083,.435),PALETTE[3])
			fit.box(Vector3(0,1.187,.668),Vector3(.4,.025,.438),Fittings.GOLD)
			for x in [-.113,.113]:
				for z in [.566,.758]:
					fit.box(Vector3(x,1.226,z),Vector3(.027,.06,.014),Fittings.RUBBER)
				fit.box(Vector3(x,1.254,.662),Vector3(.027,.016,.204),Fittings.RUBBER)
		4: # Bound stacks of the campus paper.
			for i in 5:
				var y:=1.12+i*.025
				fit.box(Vector3(0,y,.681),Vector3(.344,.024,.384),Fittings.CREAM)
				fit.box(Vector3(0,y+.009,.681),Vector3(.345,.004,.385),Fittings.STEEL)
			for x in [-.107,.107]:
				fit.box(Vector3(x,1.159,.681),Vector3(.027,.17,.395),Fittings.RED)
				fit.box(Vector3(x,1.245,.681),Vector3(.026,.007,.393),Fittings.RED)
			fit.box(Vector3(0,1.233,.536),Vector3(.155,.007,.043),Fittings.INK)
			for k in 7:fit.box(Vector3(0,1.233,.594+k*.03),Vector3(.149,.007,.009),Fittings.STEEL)
		5: # Four nursery pots held in a shallow retaining tray.
			fit.box(Vector3(0,1.138,.681),Vector3(.371,.072,.4),PALETTE[5])
			for x in [-.088,.088]:
				for z in [.586,.778]:
					var p:=Vector3(x,1.168,z)
					fit.tube(p,p+Vector3.UP*.06,.061,Color("a96546"))
					fit.tube(p+Vector3.UP*.052,p+Vector3.UP*.074,.067,Color("c98158"))
					fit.tube(p+Vector3.UP*.073,p+Vector3.UP*.077,.054,Color("45332b"))
					for i in 7:
						var a:=p+Vector3.UP*.078
						var b:=a+Vector3(.066,.06+.085*(i%2),0).rotated(Vector3.UP,i*2.39)
						var leaf:=Color("78aa51") if i%2==0 else Color("367442")
						fit.bar(a,b,.043,.012,leaf)

func release():
	body.collision_layer=0
	actor.hide()
	next_pose=0.

func place(position:Vector3,facing:Vector3,speed:float,travel:float,turn:float,
		stopping:bool,dist:float,time:float,solid:bool,lights:bool):
	actor.visible=true
	body.transform=Transform3D(Basis.looking_at(facing),position)
	body.collision_layer=16 if solid else 0
	if cart:
		actor.transform=body.transform
		if time<next_pose:return
		next_pose=time+(.09 if dist>39. else .042 if dist>16. else 0.)
		var steer:=clampf(atan(turn*1.62),-.55,.55)
		actor.drive(1.,steer,time,1.)
		cart.roll(fposmod(travel/.252,TAU),0.,steer,false)
		lamps.toggle(lights,stopping)
		lamps.beam.visible=lights and dist<28.
		actor.body.cast_shadow=1 if dist<37. else 0
		return
	var lean:=clampf(atan(turn*speed*speed/9.81)*.68,-.3,.3)
	actor.transform=Transform3D(body.basis*Basis(Vector3.BACK,lean),position)
	if time<next_pose:return
	next_pose=time+(.08 if dist>39. else .035 if dist>16. else 0.)
	actor.animate(Visitor.RIDE,speed,fposmod(travel/(.34*2.3),TAU),travel,turn,time,0.,0.,false,.8,dist<20.)
	actor.body.cast_shadow=1 if dist<37. else 0
	lamp.emission_energy_multiplier=3.4 if stopping else 1.4 if lights else .3
	headlight.visible=lights
	if speed<.58:
		# Put one foot on the street when waiting for traffic.
		var hip:=actor.rig.get_bone_pose(0)
		var ankle:=actor.rig.get_bone_pose(5).origin
		ankle=ankle.lerp(Vector3(-.264,.084,.09),1.-smoothstep(.06,.58,speed))
		actor._leg(3,-1.,hip*Vector3(-.093,0,0),ankle,Basis.IDENTITY,.2)

# Service vehicles share the fleet chassis and tyre geometry. The cargo
# module, branch livery, plate series and driver distinguish occupied vans.
func _service_vehicle(number:int,service:int):
	cart=Cart.new(number)
	actor.add_child(cart)
	actor.patch.hide()
	for crate in cart.boxes:crate.hide()
	for node in cart.get_children():
		if node is Label3D:
			if node.position.z>1.3:node.text="校 务 车"
			elif node.position.z>.3:node.text=PLATES[service]+"   /   %02d"%number
	var fit:=Fittings.new()
	var paint:Color=PALETTE[service]
	fit.box(Vector3(0,1.032,.805),Vector3(1.132,.742,.934),paint)
	fit.box(Vector3(0,1.414,.805),Vector3(1.165,.047,.962),Fittings.CREAM)
	for side in [-1.,1.]:
		var x:float=.574*side
		fit.box(Vector3(x,1.126,.805),Vector3(.015,.033,.926),Fittings.GOLD)
		fit.lettering(cart,Vector3(x,1.262,.805),PI*.5*side,PLATES[service],Fittings.CREAM,.124)
		fit.box(Vector3(x*.97,1.032,1.283),Vector3(.03,.742,.019),Fittings.STEEL)
		fit.box(Vector3(.097*side,1.012,1.296),Vector3(.041,.174,.051),Fittings.INK)
		fit.box(Vector3(.272*side,.863,1.282),Vector3(.489,.039,.016),Fittings.GOLD)
		fit.box(Vector3(x*.87,1.05,1.286),Vector3(.115,.028,.015),Fittings.STEEL)
		fit.box(Vector3(x*.87,1.296,1.286),Vector3(.115,.028,.015),Fittings.STEEL)
	fit.box(Vector3(0,1.032,1.279),Vector3(.016,.742,.019),Fittings.INK)
	fit.lettering(cart,Vector3(.26,1.2,1.281),0.,"JLU",Fittings.CREAM,.114)
	fit.part(cart)
	lamps=Fittings.Lights.new(cart,true)
