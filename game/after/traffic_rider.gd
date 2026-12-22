extends RefCounted
## Local representation of a campus courier. The bicycle uses the same
## tyre contact, pedal IK, steering and cloth rig as the other students.
const Visitor=preload("res://actor/visitor.gd")
const Fittings=preload("res://after/fleet_mesh.gd")
const PALETTE=[Color("26786d"),Color("3d6088"),Color("b66337")]
const PLATES=["校内邮递","图书流转","后勤服务"]
var actor:Visitor
var body:StaticBody3D
var lamp:StandardMaterial3D
var headlight:MeshInstance3D
var next_pose:=0.
var bell:AudioStreamPlayer3D

func _init(parent,extras,index:int):
	actor=Visitor.new()
	parent.add_child(actor)
	var service:=index%3
	var style:=2 if index%4==2 else 3
	actor.outfit(extras._kit,extras._models[style],extras._dyes[(index*5+3)%extras._dyes.size()],
		Visitor.RIDE,service,style==2,index*.117)
	actor.body.set_instance_shader_parameter("straps",false)
	actor.body.set_instance_shader_parameter("fit",.3+.06*(index%8))
	actor.exposure(1.)
	body=StaticBody3D.new()
	body.collision_layer=0
	body.collision_mask=0
	var block:=CollisionShape3D.new()
	block.shape=BoxShape3D.new()
	block.shape.size=Vector3(.54,1.5,1.76)
	block.position.y=.82
	body.add_child(block)
	parent.add_child(body)
	bell=AudioStreamPlayer3D.new()
	bell.stream=preload("res://sound/brake.wav")
	bell.max_distance=13.
	bell.unit_size=2.4
	bell.volume_db=-16.
	actor.add_child(bell)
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

func release():
	body.collision_layer=0
	actor.hide()
	next_pose=0.

func place(position:Vector3,facing:Vector3,speed:float,travel:float,turn:float,
		stopping:bool,dist:float,time:float,solid:bool,lights:bool):
	actor.visible=true
	body.transform=Transform3D(Basis.looking_at(facing),position)
	body.collision_layer=16 if solid else 0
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
