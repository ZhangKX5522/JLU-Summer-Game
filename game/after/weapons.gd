extends Node3D
## Outdoor equipment controller. Inventory is shared with the shop, while
## animation, trigger and charge timers are local to this scene.
const Catalog=preload("res://after/armory.gd")
const Keys=preload("res://ui/bindings.gd")
const NAMES=Catalog.NAMES
const CAPS=Catalog.CAPS
const COST=Catalog.COST
const INFO=Catalog.INFO
const COOLDOWN=[0.,.31,.105,.79,.62]
const RELOAD=[0.,1.03,1.37,1.62,0.]
const REACH=[0.,51.,74.,152.,1.65]
const SPREAD=[0.,.012,.024,.033,0.]
const MASK=1|2|16
const SWING_TIME=.49
var world
var s
var d:Dictionary
var rig
var response
var hud
var fx=preload("res://after/paint_fx.gd").new()
var mission
var wheel:=false
var cursor:=0
var slot:=0
var aim:=0.
var kick:=0.
var hit:=0.
var ready_hint:=1.
var reload_amount:=0.
var swing:=0.
var _wheel_key:Key
var _reload_key:Key
var _offset:=Vector2.ZERO
var _trigger:=false
var _request:=false
var _sight:=false
var _cool:=0.
var _keep:=0.
var _rng:=RandomNumberGenerator.new()
var range_m:=-1.
var _zoom_index:=1
var _sample_time:=0.
var _save_delay:=0.
var inspector

func _available_key(k:Key)->bool:
	for action in Keys.ACTIONS:
		if action!="descend" and Keys.code(action)==k:return false
	return true

func _shortcut(preferred:Key,other:Key)->Key:
	if _available_key(preferred):return preferred
	for k in range(KEY_Z,KEY_A-1,-1):
		if k!=other and _available_key(k):return k
	return KEY_NONE

func _ready():
	d=s.d.armory
	_wheel_key=_shortcut(KEY_Q,KEY_R)
	_reload_key=_shortcut(KEY_R,_wheel_key)
	add_child(fx)
	response=load("res://after/weapon_response.gd").new()
	response.s=s
	response.world=world
	add_child(response)
	mission=load("res://after/repair_flight.gd").new()
	mission.w=self
	add_child(mission)
	hud=load("res://after/weapon_hud.gd").new()
	hud.w=self
	add_child(hud)

func _label(key:Key)->String:
	return String.chr(key)

func wheel_label()->String:return _label(_wheel_key)
func reload_label()->String:return _label(_reload_key)
func start_job(id:int)->bool:return mission.start(id)
func mission_text()->String:return mission.title()

func scope_power()->int:return [2,4,8][_zoom_index]
func scoped()->bool:return slot==3 and aim>.86 and reload_amount==0. and not wheel

func fov()->float:
	if slot==3 and reload_amount==0.:
		return rad_to_deg(2.*atan(tan(deg_to_rad(27.))/lerpf(1.,scope_power(),smoothstep(.54,.92,aim))))
	return lerpf(54.,43.,aim)

func _available()->bool:
	return is_instance_valid(s.panel) and world.mode=="walk" and not world.waiting_for_intro \
		and not world.flight.active and not world.photo.active and not world.folio.visible \
		and not world.atlas.visible and not s.phone_open() and not get_tree().paused

func overlay()->bool:
	return _available() and s.panel.visible and (world.hud.visible or wheel) and not s.carrying() \
		and (wheel or slot!=0 or d.job>=0 or ready_hint>0.)

func _process(_dt:float):
	if not is_instance_valid(s.panel):
		hud.hide()
		return
	var busy:=not _available()
	if busy and (wheel or _trigger or _request or _sight or swing>0. or reload_amount>0.):cancel()
	if rig:rig.visible=not busy and slot!=0 and world.hero.visible and not s.carrying() and not world.stride.airborne
	fx.visible=not world.photo.active and not world.folio.visible
	hud.refresh()

func _notification(what):
	if what==NOTIFICATION_APPLICATION_FOCUS_OUT and is_instance_valid(world) and not world.headless_test:
		cancel()

func cancel():
	_close_inspect()
	wheel=false
	_trigger=false
	_request=false
	_sight=false
	_keep=0.
	reload_amount=0.
	swing=0.
	aim=0.

func _ensure_rig():
	if rig:return
	rig=load("res://after/weapon_rig.gd").new()
	add_child(rig)
	rig.setup(world)

func equip(index:int):
	cancel()
	if index==0 or s.carrying():
		slot=0
		if index!=0:s.say("先放下手里的物品")
		return
	if index<0 or index>=NAMES.size() or not d.owned[index]:
		s.say("到校园市集的装备工坊购买  ·  已标记最近摊位")
		s.community.mark(s.community.nearby("shop"))
		return
	_ensure_rig()
	slot=index
	kick=0.
	ready_hint=0.
	fx.cue(0)

func _close_inspect():
	if inspector:
		inspector.queue_free()
		inspector=null

func _wheel_input(e):
	if e is InputEventMouseButton and e.pressed:
		if inspector:
			if e.button_index==MOUSE_BUTTON_RIGHT:_close_inspect()
			elif e.button_index==MOUSE_BUTTON_WHEEL_UP:inspector.zoom(1)
			elif e.button_index==MOUSE_BUTTON_WHEEL_DOWN:inspector.zoom(-1)
		elif e.button_index==MOUSE_BUTTON_LEFT and cursor!=0:
			_ensure_rig()
			inspector=load("res://after/weapon_inspect.gd").new()
			inspector.w=self
			add_child(inspector)
		return
	if e is InputEventMouseMotion:
		if inspector:
			inspector.turn(e.relative)
			return
		_offset=(_offset+e.relative).limit_length(260.)
		cursor=hud.pick(_offset)
	elif e is InputEventKey and not e.echo:
		var k:=Keys.event_code(e)
		if not e.pressed:
			if (e.physical_keycode if e.physical_keycode else e.keycode)==_wheel_key:equip(cursor)
		elif k==KEY_ESCAPE:cancel()
		elif inspector:return
		elif k in [KEY_UP,KEY_RIGHT,KEY_DOWN,KEY_LEFT]:cursor=1+[KEY_UP,KEY_RIGHT,KEY_DOWN,KEY_LEFT].find(k)
		elif k>=KEY_0 and k<=KEY_4:cursor=k-KEY_0

func _input(e):
	if not is_instance_valid(s.panel) or not _available():return
	if wheel:
		_wheel_input(e)
		get_viewport().set_input_as_handled()
		return
	if e is InputEventKey:
		if not e.pressed or e.echo:return
		var k:=Keys.event_code(e)
		if k==KEY_ESCAPE or k==KEY_TAB or Keys.matches(e,"map") or Keys.matches(e,"photo") or Keys.matches(e,"flight") or Keys.matches(e,"folio"):
			cancel()
			return
		if k==_wheel_key and not world.stride.airborne:
			if s.carrying():s.say("先放下手里的物品")
			else:
				cancel()
				cursor=0
				_offset=Vector2.ZERO
				wheel=true
				ready_hint=0.
		elif k>=KEY_0 and k<=KEY_4 and _available_key(k):
			equip(k-KEY_0)
		elif k==_reload_key and slot in [1,2,3]:reload_mag()
		else:return
	elif e is InputEventMouseButton and slot!=0:
		if not world.headless_test and Input.mouse_mode!=Input.MOUSE_MODE_CAPTURED:return
		if e.button_index==MOUSE_BUTTON_LEFT:
			_trigger=e.pressed
			if e.pressed and not world.stride.airborne and reload_amount==0.:_request=true
		elif e.button_index==MOUSE_BUTTON_RIGHT:_sight=e.pressed
		elif slot==3 and _sight and e.button_index in [MOUSE_BUTTON_WHEEL_UP,MOUSE_BUTTON_WHEEL_DOWN]:
			if e.pressed:_zoom_index=clampi(_zoom_index+(1 if e.button_index==MOUSE_BUTTON_WHEEL_UP else -1),0,2)
		else:return
	else:return
	get_viewport().set_input_as_handled()

func reload_mag():
	if not slot in [1,2,3] or reload_amount>0. or world.stride.airborne:return
	_request=false
	if d.mag[slot]>=CAPS[slot]:return
	if d.reserve[slot]<=0:
		s.say("没有备弹  ·  市集装备工坊可补给")
		_trigger=false
		return
	reload_amount=.001
	fx.cue(5)

func aligned()->bool:
	return slot!=0 and not wheel and (_sight or _request or _trigger or _keep>0. or swing>0.)

func _tick(dt:float):
	if reload_amount>0.:
		reload_amount+=dt/RELOAD[slot]
		if reload_amount>=1.:
			var count:=mini(CAPS[slot]-d.mag[slot],d.reserve[slot])
			d.reserve[slot]-=count
			d.mag[slot]+=count
			reload_amount=0.
			s.changed()
			fx.cue(0)
	if swing>0.:
		var previous:=swing
		swing+=dt/SWING_TIME
		if previous<.48 and swing>=.48:_strike()
		if swing>=1.:swing=0.
	if not (_request or (_trigger and slot==2)) or reload_amount>0.:return
	_request=false
	if _cool>0.:return
	if slot==4:
		if s.d.community.energy<9. or s.d.community.tired:
			s.say("体力不足，先休息一下")
			return
		s.d.community.energy-=9.
		swing=.001
		fx.cue(4)
	elif d.mag[slot]<=0:
		reload_mag()
		return
	else:
		d.mag[slot]-=1
		_keep=.33
		rig.pose(slot,-world.cam.global_basis.z,1.,0.,0.,0.)
		_shoot()
		kick=1.
		fx.cue(slot)
	_cool=COOLDOWN[slot]
	d.shots+=1
	# Coalesce automatic fire into one backup rotation after the burst.
	# Purchases, mission progress, pause and transitions still save immediately.
	_save_delay=.38

func step(dt:float):
	if _save_delay>0.:
		_save_delay=maxf(0.,_save_delay-dt)
		if _save_delay==0.:s.changed()
	fx.step(dt)
	response.step(dt)
	_cool=maxf(0.,_cool-dt)
	_keep=maxf(0.,_keep-dt)
	kick=maxf(0.,kick-dt*6.8)
	hit=maxf(0.,hit-dt*4.6)
	mission.step(dt)
	if not _available() or s.carrying() or world.stride.airborne:
		cancel()
		if s.carrying() or world.mode!="walk":slot=0
		if rig:rig.pose(0,Vector3.FORWARD,0.,0.,0.,0.)
		return
	ready_hint=maxf(0.,ready_hint-dt*.105)
	if not wheel and slot!=0:
		aim=move_toward(aim,1. if _sight else 0.,dt*6.)
		_sample_time-=dt
		if scoped() and _sample_time<=0.:
			var ray:=_reticle()
			range_m=world.avatar.position.distance_to(ray.point) if ray.solid else -1.
			_sample_time=.076
		elif not scoped():range_m=-1.
		_tick(dt)
	if rig:rig.pose(slot,-world.cam.global_basis.z,maxf(aim,minf(1.,_keep*7.)),kick,reload_amount,swing)


# The campus heightfield is a survey, not a physics collider. Follow the
# ray across it as well as the walls, furniture, vehicles and real actors.
func _world_ray(a:Vector3,b:Vector3)->Dictionary:
	var test:=PhysicsRayQueryParameters3D.create(a,b,MASK)
	test.hit_from_inside=true
	var body:=get_world_3d().direct_space_state.intersect_ray(test)
	var end:Vector3=body.get("position",b)
	var distance:=a.distance_to(end)
	var scans:=maxi(1,ceili(distance/.38))
	for i in range(1,scans+1):
		var pos:=a.lerp(end,float(i)/scans)
		if pos.y<=world.town.level(pos):
			var left:=a.lerp(end,float(i-1)/scans)
			for j in 6:
				var q:=left.lerp(pos,.5)
				if q.y<world.town.level(q):pos=q
				else:left=q
			return {"point":pos,"normal":Vector3.UP,"solid":true,"paint":world.town.surface(pos)!=6}
	return {"point":end,"normal":body.get("normal",Vector3.ZERO),"solid":not body.is_empty(),
		"paint":not body.is_empty() and body.collider.collision_layer==1}

func cast(a:Vector3,b:Vector3)->Dictionary:
	var result:=_world_ray(a,b)
	var drone:int=mission.intercept(a,result.point)
	if drone>=0:
		result.point=Geometry3D.get_closest_point_to_segment(mission.center(drone),a,result.point)
		result.solid=true
	var actor:Dictionary=response.trace(a,result.point)
	if not actor.is_empty():
		result.point=actor.point
		result.solid=true
		drone=-1
	result.person=actor
	result.drone=drone
	return result

func _reticle()->Dictionary:
	var cam:Camera3D=world.cam
	var a:=cam.global_position
	var axis:Vector3=-cam.global_basis.z
	# Ignore bystanders behind the player's shoulder in the camera boom.
	var near:float=maxf(0.,(world.avatar.position+Vector3.UP*1.32-a).dot(axis)-.12)
	return cast(a+axis*near,a+axis*(near+REACH[slot]))

func _shoot():
	var eye:Vector3=world.avatar.position+Vector3.UP*1.36
	var tip:Vector3=rig.muzzle()
	var paint:Color=Catalog.TINT[slot]
	var view:=_reticle()
	var sight:Basis=world.cam.global_basis
	var direction:=tip.direction_to(view.point)
	if direction.dot(-sight.z)<.1:direction=-sight.z
	var jitter:float=SPREAD[slot]*(1.+kick*1.7)*(1.-aim)
	if slot==2:jitter+=kick*.008
	var ring:=Vector2.from_angle(_rng.randf()*TAU)*sqrt(_rng.randf())*jitter
	direction=(direction+sight.x*ring.x+sight.y*ring.y).normalized()
	# A long prop can protrude through a fence even when the view is clear.
	var path:=cast(eye,tip)
	if path.solid:tip=eye
	else:path=cast(tip,tip+direction*REACH[slot])
	fx.flash(tip,paint,.085)
	fx.line(tip,path.point,paint,.017 if slot!=3 else .026)
	_result(path,eye)

func _strike():
	var origin:Vector3=world.avatar.position+Vector3.UP*1.32
	var front:=Basis(Vector3.UP,world.yaw)
	var path:=cast(origin,origin-front.z*REACH[4])
	for turn in [-.24,.24,-.46,.46]:
		if not path.person.is_empty() or path.drone>=0:break
		var candidate:=cast(origin,origin-front.z.rotated(Vector3.UP,turn)*REACH[4])
		if not candidate.person.is_empty() or candidate.drone>=0:path=candidate
	_result(path,origin)

func _result(path:Dictionary,eye:Vector3):
	if path.solid:fx.flash(path.point,Catalog.TINT[slot],.165)
	if path.drone>=0:
		hit=1.
		mission.tag(path.drone,slot)
		return
	if not path.person.is_empty():hit=1.
	elif path.paint:fx.splash(path.point,path.normal,slot)
	response.respond(slot,eye,path.point,path.person)
