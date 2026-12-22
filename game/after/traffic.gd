extends Node3D
## Keep the 3.3 roster first for saved distances. Distant vehicles retain
## only their route and odometer; interaction and rigs belong to local lanes.
const Campus=preload("res://after/roads_campus.gd")
const Roads=preload("res://after/roads.gd")
const Rider=preload("res://after/traffic_rider.gd")
const BRAKE=4.1
const VIEW=80.
const NIGHT=.83
const RAIN=.75
class Courier:
	var path:Curve2D
	var index:int
	var plate:=0
	var shift:=0
	var local:=false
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
var _trucks:=PackedVector2Array()
var _next_lanes:=0.
var _anchor:=Vector2.INF
var _bike_shape:=BoxShape3D.new()
var _cart_shape:=BoxShape3D.new()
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
	_bike_shape.size=Vector3(.63,1.5,1.93)
	_cart_shape.size=Rider.Cart.SIZE
	_test.collision_mask=3|8|16
	# Never accept a position or a witness from disk. Retain only validated
	# arc lengths; rebuild all bodies, masks and sight lines in this scene.
	var old:Dictionary=s.d.traffic if s.d.traffic is Dictionary else {}
	var saved:Array=old.metres if old.get("metres") is Array else []
	var stamp:=float(s.absolute_time())
	if old.get("stamp") is float and old.stamp>=0. and old.stamp<=stamp:
		stamp=old.stamp
	var number:=50
	for line in [[Roads.loop(Roads.FIELD,false),6,31.],[Roads.loop(Roads.FIELD,true),6,62.],
			[Roads.loop(Roads.DINING,false),4,88.],[Roads.loop(Roads.DINING,true),4,43.],
			[Roads.hupan(),3,45.]]+Campus.lines():
		for i in line[1]:
			var r:=Courier.new()
			r.index=riders.size()
			if line.size()>3:
				if line[4] and i==0:
					r.plate=number
					number+=1
				# One late courier on every line, plus daytime and peak runs.
				if i!=1:r.shift=2 if i>1 and i%3==0 else 1
			r.path=line[0]
			r.length=r.path.get_baked_length()
			r.pace=3.45+.97*fposmod(r.index*.41,1.)
			if r.plate:r.pace=4.75
			r.speed=r.pace
			r.offset=fposmod(r.length*i/line[1]+line[2],r.length)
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
	_trucks.clear()
	for stop in world.street.all:
		if not stop.is_bike or stop==world.selected or not stop.body.collision_layer:continue
		var point:=survey(stop.pos())
		if point.distance_squared_to(player)>=10000.:continue
		if stop.kind=="cart":_trucks.append(point)
		else:_parked.append(point)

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
	if r.plate:
		width+=.41
		buffer+=.65
	if along<-.12 or along>10. or absf(delta.cross(r.axis))>width:return limit
	return minf(limit,sqrt(2.*BRAKE*maxf(0.,along-buffer)))

# At an unsignalled crossing, compare arrival times at the intersection
# of the two projected headings. Keep the junction clear for whoever is
# already there; use a stable ordering only when both arrivals coincide.
func _crossing(r:Courier,other:Courier,speed:float)->float:
	var delta:=other.pos-r.pos
	if delta.length_squared()>16.*16.:return speed
	var cross:=r.axis.cross(other.axis)
	if absf(cross)>.45:
		var here:=delta.cross(other.axis)/cross
		var there:=delta.cross(r.axis)/cross
		if here>0. and here<11. and there>=-1.9 and there<11.:
			var stop:=3.58 if r.plate or other.plate else 2.8
			var wait:=there<1.85
			if not wait and other.speed>.45 and here>1.9:
				var lead:=here/maxf(r.speed,1.)-there/other.speed
				wait=lead<1.45 and (lead>.35 or (lead>=-.35 and other.index<r.index))
			if wait:return minf(speed,sqrt(2.*BRAKE*maxf(0.,here-stop)))
			return speed
	if r.axis.dot(other.axis)<.55 and other.index>r.index and other.speed>.3:return speed
	if other.plate:return _limit(r,other.pos,1.65,3.14,speed)
	return _limit(r,other.pos,1.21,2.54,speed)

func _yield_speed(r:Courier,player:Vector2,biking:bool)->float:
	var speed:=r.pace*_pace_scale
	# Slow down before reaching a bend, and stay at low speed throughout it.
	if r.axis.dot(r.pos.direction_to(r.sample(6.)))<.974 or r.axis.dot(r.sample(-2.).direction_to(r.pos))<.986:
		speed=minf(speed,1.7)
	if biking and world.selected and world.selected.kind=="cart":
		speed=_limit(r,player,2.02,4.12,speed)
	else:
		speed=_limit(r,player,1.64 if biking else 1.09,3.45 if biking else 2.13,speed)
	if r.pos.distance_squared_to(player)<14.*14.:
		# The front axle reaches the crossing before the rider's centre.
		var v:=survey(-world.avatar.basis.z*world.speed if biking else world.avatar.velocity)
		speed=_limit(r,player+v*.36,1.35 if biking else .9,2.8 if biking else 1.68,speed)
	for p in _people:speed=_limit(r,p,.94,1.74,speed)
	for p in _parked:speed=_limit(r,p,1.46,2.55,speed)
	for p in _trucks:speed=_limit(r,p,1.92,3.12,speed)
	# A rider waiting for a clear spawn point cannot block a live lane.
	for other in _near:
		if other!=r and other.view and other.view.actor.visible:
			speed=_crossing(r,other,speed)
	return speed

func _place(r:Courier,player:Vector2):
	var gap:=r.pos.distance_to(player)
	var ground:=Vector3(r.pos.x,0.,-r.pos.y)
	ground.y=world.town.level(ground)
	var forward:=Vector3(r.axis.x,0.,-r.axis.y)
	if not r.view or not r.view.actor.visible:
		if gap<3.9:return
		# A distant lane may merge into an occupied one after fast travel.
		for other in _near:
			if other==r or not other.view or not other.view.actor.visible:continue
			var space:=2.94 if r.plate or other.plate else 2.
			if r.pos.distance_squared_to(other.pos)<space*space:return
		_test.shape=_cart_shape if r.plate else _bike_shape
		_test.transform=Transform3D(Basis.looking_at(forward),ground+Vector3.UP*(.998 if r.plate else .84))
		if not get_world_3d().direct_space_state.intersect_shape(_test,1).is_empty():return
		if not r.view:r.view=Rider.new(self,world.extras,r.index,r.plate)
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

# Exact odometers are cheap. Re-evaluate distant lane positions in batches,
# immediately refreshing on teleport, load or a jump in the campaign clock.
func _lanes(player:Vector2):
	_next_lanes=_timer+.48
	_anchor=player
	_near.clear()
	var minute:float=s.d.minute
	var duty:=1 if minute>=390. and minute<1290. else 0
	if (minute>=440. and minute<530.) or (minute>=670. and minute<805.) or (minute>=990. and minute<1170.):duty=2
	for r in riders:
		if not r.local:r.pos=r.sample(0.)
		var gap:=r.pos.distance_squared_to(player)
		var in_view:bool=r.view and r.view.actor.visible
		var on_shift:=r.shift<=duty or (in_view and gap<65.*65.)
		r.local=gap<VIEW*VIEW and on_shift
		if r.local:
			r.locate()
			_near.append(r)
		elif r.view:
			r.view.release()
			if gap>110.*110. or not on_shift:
				r.view.actor.queue_free()
				r.view.body.queue_free()
				r.view=null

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
			_next_lanes=0.
			_previous_speed=0.
	var player:=survey(world.avatar.position)
	_impact(dt)
	var moved:=player.distance_squared_to(_anchor)>64.
	if _timer>=_next_scan or moved or dt==0.:
		_scan(player)
		_next_scan=_timer+.12
	if _timer>=_next_lanes or moved or dt==0.:_lanes(player)
	for r in riders:
		if not r.local:
			r.speed=r.pace*_pace_scale
			r.offset=fposmod(r.offset+r.speed*dt,r.length)
			state.metres[r.index]=r.offset
			continue
		var target:=_yield_speed(r,player,world.mode=="ride")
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
		_place(r,player)
	state.stamp=s.absolute_time()
