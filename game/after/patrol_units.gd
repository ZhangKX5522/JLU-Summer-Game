extends RefCounted
## Volunteer posts stay put until called. Each one has a single identity
## and a persistent pose even when its model is unloaded near an interior.
const Visitor=preload("res://actor/visitor.gd")
const Dye=preload("res://actor/walker.gdshader")
const Roads=preload("res://after/roads.gd")
const FONT=preload("res://ui/han.ttf")
# Survey X, -Z. Pavement just off the traffic lane, and a point to face.
# These are fictional duty stations in the after-class story.
const POSTS={
	"rixin":[-327.,861.,-338.,861.,false],
	"rixin_cycle":[-346.,862.,-328.,859.,true],
	"shenzi":[-234.,844.,-239.,843.,false],
	"shenzi_cycle":[-240.,839.1,-234.,839.,true],
	"east":[-363.,808.,-364.,820.,false],
	"west":[-254.,787.,-244.,796.,false],
	"north_east":[-387.,645.,-395.,640.,false],
	"north_west":[-285.,627.,-279.,619.,false],
	"gate_cycle":[-380.,833.,-379.,861.,true],
	"hupan":[-101.,901.,-89.,900.,false],
	"hupan_cycle":[-87.,905.,-99.,902.,true],
}
var world
var _host:Node3D
var _models:={}
var _staff:Dictionary
var _query:=PhysicsShapeQueryParameters3D.new()

static func valid_point(p)->bool:
	return p is Vector3 and p.is_finite() and absf(p.x)<2300. and absf(p.z)<2300. and absf(p.y)<50.

static func valid(staff:Dictionary)->bool:
	for id in staff:
		if not POSTS.has(id) or not staff[id] is Dictionary:return false
		var unit:Dictionary=staff[id]
		if not valid_point(unit.get("pos")) or not valid_point(unit.get("home")):return false
		if not unit.get("assigned") is bool or not unit.get("bike") is bool:return false
		var row:Array=POSTS[id]
		if unit.bike!=row[4] or absf(unit.home.x-row[0])>.001 or absf(unit.home.z+row[1])>.001:return false
		for key in ["face","start","speed","walked","turn","blocked"]:
			if not unit.get(key) is float or not is_finite(unit[key]):return false
		if unit.speed<0. or unit.speed>8. or absf(unit.turn)>.4:return false
		if absf(unit.face)>1000. or absf(unit.start)>PI or unit.walked<0.:return false
	return true

func setup(host:Node3D,game,staff:Dictionary):
	world=game
	_host=host
	_staff=staff
	_query.shape=CapsuleShape3D.new()
	_query.shape.radius=.26
	_query.shape.height=1.69
	# Restore against the static map only. A passing bicycle occupying the
	# same place for one frame should never send a responder back to base.
	_query.collision_mask=1
	for id in POSTS:
		var row:Array=POSTS[id]
		var at:=floor_at(Vector3(row[0],0.,-row[1]))
		var face:=atan2(row[0]-row[2],row[3]-row[1])
		if staff.has(id):
			var fresh:=floor_at(staff[id].pos)
			if clear(fresh,row[4]):
				staff[id].home=at
				staff[id].pos=fresh
				continue
		staff[id]={"home":at,"pos":at,"face":face,"start":face,"bike":row[4],
			"speed":0.,"walked":0.,"assigned":false,"turn":0.,"blocked":0.}
	_query.collision_mask=1|2|16

func floor_at(p:Vector3)->Vector3:
	p.y=world.town.level(p)
	return p

func clear(p:Vector3,bike:bool)->bool:
	var terrain:int=world.town.surface(p)
	if terrain not in [1,2,3]:return false
	if bike and Roads.kind(world.town,p) not in ["road","plaza"]:return false
	_query.transform.origin=p+Vector3.UP*.99
	return world.get_world_3d().direct_space_state.intersect_shape(_query,1).is_empty()

func _separated(unit:Dictionary,next:Vector3)->bool:
	for peer in _staff.values():
		if is_same(unit,peer):continue
		var gap:=1.44 if peer.bike or unit.bike else .78
		if next.distance_squared_to(peer.pos)<minf(gap*gap,unit.pos.distance_squared_to(peer.pos)):return false
	return true

func visible_from(spot:Vector3,p:Vector3)->bool:
	var ray:=PhysicsRayQueryParameters3D.create(spot+Vector3.UP*1.56,p+Vector3.UP*1.19,3)
	return world.get_world_3d().direct_space_state.intersect_ray(ray).is_empty()

func sees(unit:Dictionary,p:Vector3,weather:bool)->bool:
	var delta:Vector3=p-unit.pos
	var distance:=delta.length()
	var horizon:=33. if unit.assigned else 17.
	if weather:horizon*=.75
	if distance>horizon:return false
	if distance>3.8:
		var front:=Vector3.FORWARD.rotated(Vector3.UP,unit.face)
		if front.dot(delta.normalized())<(-.48 if unit.assigned else -.13):return false
	return visible_from(unit.pos,p)

func halt_distance(unit:Dictionary)->float:
	if not unit.assigned:return .22
	if world.mode in ["ride","mount","dismount"]:
		# Leave room for the front tyre behind the utility cart's rear bed.
		if unit.bike and world.selected and world.selected.kind=="cart":return 2.62
		return 2.18
	return 1.88 if unit.bike else 1.1

func _step(unit:Dictionary,goal:Vector3,dt:float):
	var diff:Vector3=goal-unit.pos
	diff.y=0.
	var distance:=diff.length()
	var bike:bool=unit.bike
	var halt:=halt_distance(unit)
	var requested:=atan2(-diff.x,-diff.z)
	var turning:=clampf(angle_difference(unit.face,requested),-PI,PI)
	var speed:float=(7.3 if bike else 3.86) if unit.assigned else (3.2 if bike else 1.4)
	if bike:
		speed=minf(speed,sqrt(maxf(0.,7.8*(distance-halt))))
		speed*=1.-smoothstep(.65,1.63,absf(turning))
	unit.speed=move_toward(unit.speed,speed,dt*3.8)
	if distance<=halt:
		unit.speed=0.
		if not unit.assigned:requested=unit.start
		unit.face=rotate_toward(unit.face,requested,dt*2.6)
		unit.turn=0.
		return
	var omega:=3. if not bike else clampf(5./maxf(.5,unit.speed),.6,2.34)
	var facing:=rotate_toward(unit.face,requested,dt*omega)
	var stride:=minf(distance-halt,unit.speed*dt)
	# Probe the swept footprint, including the front and rear tyres. A
	# foot patrol can negotiate the stairs, a mounted one waits by the road.
	for theta in ([0.,.25,-.25] if bike else [0.,.56,-.56,1.13,-1.13]):
		var yaw:float=facing+theta
		var axis:=Vector3.FORWARD.rotated(Vector3.UP,yaw)
		var proposed:=floor_at(unit.pos+axis*stride)
		if not _separated(unit,proposed):continue
		if absf(proposed.y-unit.pos.y)>(.18 if bike else .227) or not clear(proposed,bike):continue
		if bike and (not clear(floor_at(proposed+axis*.62),true) or not clear(floor_at(proposed-axis*.61),true)):continue
		unit.walked+=stride
		unit.turn=clampf(turning,-.37,.37) if bike else 0.
		unit.face=yaw
		unit.pos=proposed
		unit.blocked=0.
		return
	unit.speed=0.
	unit.blocked+=dt
	unit.turn=0.

func move(unit:Dictionary,goal:Vector3,dt:float):
	# Bound step size separately from the rendering frame rate.
	while dt>.0001:
		_step(unit,goal,minf(dt,.025))
		dt-=.025

func _new(id:String,unit:Dictionary):
	var actor:=Visitor.new()
	_host.add_child(actor)
	var cloth:=ShaderMaterial.new()
	cloth.shader=Dye
	cloth.set_shader_parameter("shirt",Color("ffbd42") if unit.bike else Color("c1dc59"))
	cloth.set_shader_parameter("jeans",Color("233749"))
	cloth.set_shader_parameter("pack",Color("233749"))
	actor.outfit(world.extras._kit,world.extras._models[3],cloth,Visitor.RIDE if unit.bike else Visitor.WALK,1,false,.42)
	actor.exposure(1.)
	actor.body.set_instance_shader_parameter("straps",false)
	var label:=Label3D.new()
	label.font=FONT
	label.font_size=66
	label.outline_size=21
	label.outline_modulate=Color("14202b")
	label.billboard=BaseMaterial3D.BILLBOARD_ENABLED
	label.position.y=2.02
	actor.add_child(label)
	# Orange armband follows the upper arm bone while running or riding.
	var band:=MeshInstance3D.new()
	var mesh:=CylinderMesh.new()
	mesh.top_radius=.084
	mesh.bottom_radius=.078
	mesh.height=.069
	mesh.rings=0
	mesh.radial_segments=16
	var mat:=StandardMaterial3D.new()
	mat.albedo_color=Color("d94a29")
	mesh.material=mat
	band.mesh=mesh
	actor.add_child(band)
	var body:=StaticBody3D.new()
	body.collision_layer=0
	body.collision_mask=0
	var col:=CollisionShape3D.new()
	col.shape=CapsuleShape3D.new()
	col.shape.radius=.23
	col.shape.height=1.65
	col.position.y=.91
	body.add_child(col)
	_host.add_child(body)
	_models[id]={"actor":actor,"band":band,"label":label,"body":body,"next":-1.}

func labels_off():
	for model in _models.values():model.label.hide()

func show_unit(id:String,unit:Dictionary,t:float,title:String,alert:bool):
	var range_to_eye:float=unit.pos.distance_to(world.cam.position)
	if range_to_eye>68.:
		if _models.has(id):
			_models[id].actor.hide()
			_models[id].body.collision_layer=0
		return
	if not _models.has(id):_new(id,unit)
	var m:Dictionary=_models[id]
	var rider:Visitor=m.actor
	rider.show()
	rider.position=unit.pos
	rider.rotation.y=unit.face
	m.body.position=unit.pos
	# A unit newly loaded on top of a restored player never pins them.
	if unit.pos.distance_squared_to(world.avatar.position)>.46:m.body.collision_layer=8
	var label:Label3D=m.label
	label.visible=range_to_eye<(28. if alert else 11.) and world.hud.visible and not world.photo.active
	if label.visible:
		label.text=title
		label.pixel_size=clampf(range_to_eye*.00042,.00082,.007)
		label.modulate=Color("ff9d72") if alert else Color("ceffca")
	if t<m.next:return
	m.next=t+(.11 if range_to_eye>26. else (.07 if unit.speed<.01 else 0.))
	var gait:float=unit.walked*TAU/lerpf(1.4,2.7,smoothstep(2.25,4.35,unit.speed))
	var style:=Visitor.RUN if unit.speed>2.4 else Visitor.WALK
	if unit.bike:
		style=Visitor.RIDE
		gait=unit.walked/(.34*2.3)
	rider.animate(style,unit.speed,gait,unit.walked,tan(unit.turn)/1.08,t,0.,0.,false,.8,false)
	if unit.bike and unit.speed<.4:
		var hip:=rider.rig.get_bone_pose(0)
		rider._leg(3,-1.,hip*Vector3(-.093,0,0),Vector3(-.276,.078,.152),Basis.IDENTITY,.3)
	m.band.transform=rider.rig.get_bone_pose(6).translated_local(Vector3.DOWN*.182)
