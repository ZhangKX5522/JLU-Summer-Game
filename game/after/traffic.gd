extends Node3D
## Two continuous road circuits and one frontage shuttle. A courier keeps
## advancing by arc length outdoors even while its local rig is culled.
const Roads=preload("res://after/roads.gd")
const Rider=preload("res://after/traffic_rider.gd")
const BRAKE=4.1
const VIEW=80.
const NIGHT=.83
const RAIN=.75
class Courier:
	var path:Curve2D
	var index:int
	var length:float
	var offset:float
	var pace:float
	var speed:float
	var travel:=0.
	var pos:=Vector2.ZERO
	var axis:=Vector2.RIGHT
	var view:Rider
	var held:=false
	var next_bell:=0.
	func sample(distance:float)->Vector2:
		return path.sample_baked(fposmod(offset+distance,length))
	func locate():
		pos=sample(0.)
		axis=sample(-.36).direction_to(sample(.36))

var world
var s
var riders:Array[Courier]=[]
var _near:Array[Courier]=[]
var _people:=PackedVector2Array()
var _parked:=PackedVector2Array()
var _timer:=0.
var _cooldown:=0.
var _next_scan:=0.
var _previous_speed:=0.
var _lights:=false
var _pace_scale:=1.
var _sight:=14.
var _test:=PhysicsShapeQueryParameters3D.new()

func road(p:Vector3)->String:
	return Roads.kind(world.town,p)

func _ready():
	world.extras.visibility_changed.connect(_sync_visibility)
	_sync_visibility()
	var shape:=BoxShape3D.new()
	shape.size=Vector3(.63,1.5,1.93)
	_test.shape=shape
	_test.collision_mask=3
	# Never accept a position or a witness from disk. Retain only validated
	# arc lengths; rebuild all bodies, masks and sight lines in this scene.
	var old:Dictionary=s.d.traffic if s.d.traffic is Dictionary else {}
	var saved:Array=old.metres if old.get("metres") is Array else []
	var stamp:=float(s.absolute_time())
	if old.get("stamp") is float and old.stamp>=0. and old.stamp<=stamp:
		stamp=old.stamp
	for line in [[Roads.loop(Roads.FIELD,false),6,31.],[Roads.loop(Roads.FIELD,true),6,62.],
			[Roads.loop(Roads.DINING,false),4,88.],[Roads.loop(Roads.DINING,true),4,43.],
			[Roads.hupan(),3,45.]]:
		for i in line[1]:
			var r:=Courier.new()
			r.index=riders.size()
			r.path=line[0]
			r.length=r.path.get_baked_length()
			r.pace=3.45+.97*fposmod(r.index*.41,1.)
			r.speed=r.pace
			r.offset=r.length*i/line[1]+line[2]
			if r.index<saved.size() and saved[r.index] is float and saved[r.index]>=0. and saved[r.index]<r.length:
				r.offset=saved[r.index]
			r.locate()
			riders.append(r)
	s.d.traffic={"metres":[],"stamp":stamp}
	s.d.traffic.metres.resize(riders.size())
	step(0.)

func _sync_visibility():
	visible=world.extras.visible

static func survey(p:Vector3)->Vector2:
	return Vector2(p.x,-p.z)

func witness(p:Vector3)->bool:
	if not visible or not p.is_finite():return false
	for r in _near:
		if not r.view or not r.view.actor.visible:continue
		var delta:=survey(p)-r.pos
		if delta.length_squared()>_sight*_sight or delta.dot(r.axis)<-.3:continue
		var eye:=r.view.actor.position+Vector3.UP*1.48
		var ray:=PhysicsRayQueryParameters3D.create(eye,p+Vector3.UP*1.26,1)
		if get_world_3d().direct_space_state.intersect_ray(ray).is_empty():return true
	return false

func _scan(player:Vector2):
	_people.clear()
	for w in world.extras._walkers:
		if w.student and w.weight>.35:_people.append(survey(w.student.position))
	if s.patrol and s.patrol.is_node_ready():
		for p in s.patrol.positions():_people.append(survey(p))
	_parked.clear()
	for stop in world.street.all:
		if not stop.is_bike or stop==world.selected or not stop.body.collision_layer:continue
		var point:=survey(stop.pos())
		if point.distance_squared_to(player)<10000.:_parked.append(point)

# The walker already checks the lateral clearance and the pavement height.
# Feed its steering the closest obstruction, including the player vehicle.
func closest(p:Vector3,player:Vector3)->Vector3:
	var best:=minf(25.,p.distance_squared_to(player))
	for r in _near:
		if not r.view or not r.view.actor.visible:continue
		var d:=p.distance_squared_to(r.view.actor.position)
		if d<best:
			player=r.view.actor.position
			best=d
	return player

func _limit(r:Courier,p:Vector2,width:float,buffer:float,limit:float)->float:
	var delta:=p-r.pos
	var along:=delta.dot(r.axis)
	if along<-.12 or along>10. or absf(delta.cross(r.axis))>width:return limit
	return minf(limit,sqrt(2.*BRAKE*maxf(0.,along-buffer)))

func _yield_speed(r:Courier,player:Vector2,biking:bool)->float:
	var speed:=r.pace*_pace_scale
	# Slow down before reaching a bend, and stay at low speed throughout it.
	if r.axis.dot(r.pos.direction_to(r.sample(6.)))<.974 or r.axis.dot(r.sample(-2.).direction_to(r.pos))<.986:
		speed=minf(speed,1.7)
	speed=_limit(r,player,1.64 if biking else 1.09,3.45 if biking else 2.13,speed)
	if r.pos.distance_squared_to(player)<14.*14.:
		# The front axle reaches the crossing before the rider's centre.
		var v:=survey(-world.avatar.basis.z*world.speed if biking else world.avatar.velocity)
		speed=_limit(r,player+v*.36,1.35 if biking else .9,2.8 if biking else 1.68,speed)
	for p in _people:speed=_limit(r,p,.94,1.74,speed)
	for p in _parked:speed=_limit(r,p,1.46,2.55,speed)
	for other in _near:
		if other==r:continue
		if r.axis.dot(other.axis)<.55 and other.index>r.index:continue
		speed=_limit(r,other.pos,1.21,2.54,speed)
	return speed

func _place(r:Courier,player:Vector2):
	var gap:=r.pos.distance_to(player)
	var ground:=Vector3(r.pos.x,0.,-r.pos.y)
	ground.y=world.town.level(ground)
	var forward:=Vector3(r.axis.x,0.,-r.axis.y)
	if not r.view or not r.view.actor.visible:
		if gap<3.3:return
		_test.transform=Transform3D(Basis.looking_at(forward),ground+Vector3.UP*.84)
		if not get_world_3d().direct_space_state.intersect_shape(_test,1).is_empty():return
		if not r.view:r.view=Rider.new(self,world.extras,r.index)
	var turn:=r.sample(-.62).direction_to(r.pos).angle_to(r.pos.direction_to(r.sample(.62)))/.62
	r.view.place(ground,forward,r.speed,r.travel,turn,r.held,gap,_timer,gap<30.,_lights)

func _impact(dt:float):
	_cooldown=maxf(0.,_cooldown-dt)
	# The powered vehicles already issue one damage incident on contact.
	if world.mode=="ride" and world.selected and world.selected.kind=="bike" and _previous_speed>2.6 and _cooldown==0.:
		for i in world.avatar.get_slide_collision_count():
			var hit=world.avatar.get_slide_collision(i)
			var obstacle=hit.get_collider()
			if not is_instance_valid(obstacle) or obstacle.collision_layer!=16:continue
			_cooldown=7.
			s.incident("traffic",world.avatar.position,1)
			break
	_previous_speed=absf(world.speed) if world.mode=="ride" else 0.

# Distance at unit cruising speed, in game minutes. Integrate the first
# day's shower only once, even across a sleep or a long indoor visit.
static func _dry_clock(minute:float)->float:
	var t:=fposmod(minute,1440.)
	return floor(minute/1440.)*(780.+660.*NIGHT)+minf(t,360.)*NIGHT+clampf(t-360.,0.,780.)+maxf(0.,t-1140.)*NIGHT

func _route_clock(minute:float)->float:
	var time:=_dry_clock(minute)
	if s.d.rain:
		var start:float=s.Chapter.DEPART
		time-=(1.-RAIN)*(_dry_clock(clampf(minute,start,1200.))-_dry_clock(start))
	return time

func step(dt:float):
	_timer+=dt
	var dark:bool=s.d.minute>=1140. or s.d.minute<360.
	var wet:bool=s.wet()
	_lights=wet or dark
	_pace_scale=(NIGHT if dark else 1.)*(RAIN if wet else 1.)
	_sight=(10. if dark else 14.)*(.8 if wet else 1.)
	var state:Dictionary=s.d.traffic
	# Entering a room unloads the outdoor rigs. Advance route distances for
	# the missed interval on return, including explicit jumps to tomorrow.
	if state.get("stamp") is float and is_finite(state.stamp):
		var elapsed:float=(s.absolute_time()-state.stamp)/s.RATE
		if elapsed>dt+.001:
			var skipped:=(_route_clock(s.absolute_time()-dt*s.RATE)-_route_clock(state.stamp))/float(s.RATE)
			for r in riders:
				r.offset=fposmod(r.offset+r.pace*skipped,r.length)
				r.locate()
				if r.view:r.view.release()
			_next_scan=0.
			_previous_speed=0.
	var player:=survey(world.avatar.position)
	_impact(dt)
	if _timer>=_next_scan:
		_scan(player)
		_next_scan=_timer+.12
	_near.clear()
	for r in riders:
		if r.pos.distance_squared_to(player)<VIEW*VIEW:_near.append(r)
		elif r.view and r.view.actor.visible:r.view.release()
	for r in riders:
		var local:=r in _near
		var target:=_yield_speed(r,player,world.mode=="ride") if local else r.pace*_pace_scale
		var held:=target<r.speed-.19 or target<.6
		if held and not r.held and r.speed>2. and r.view and _timer>=r.next_bell and DisplayServer.get_name()!="headless":
			r.next_bell=_timer+2.5
			r.view.bell.play()
		r.held=held
		r.speed=move_toward(r.speed,target,dt*(BRAKE if held else 1.56))
		var distance:=r.speed*dt
		r.offset=fposmod(r.offset+distance,r.length)
		r.travel+=distance
		r.locate()
		state.metres[r.index]=r.offset
		if local:_place(r,player)
	state.stamp=s.absolute_time()
