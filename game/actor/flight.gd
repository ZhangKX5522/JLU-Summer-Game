extends RefCounted
## A separate pilot state. The character, its seat or bike and its follow
## camera stay put while the gimbal, momentum and lens move independently.
const Keys=preload("res://ui/bindings.gd")
const CEILING:=120.
const MAX_TILT:=1.553
var active:=false
var cruising:=false
var anchor:=Vector3.INF
var velocity:=Vector3.ZERO
var ground_speed:=0.
var height:=0.
var yaw:=0.
var pitch:=0.
var roll:=0.
var fov:=49.
var to_yaw:=0.
var to_pitch:=0.
var to_fov:=49.
var help_time:=0.
var lens_time:=0.
var slow:=false
var _saved:Transform3D
var _saved_fov:=54.
var _saved_visible:=true
var _cruise_speed:=0.
var _wait_release:=false
var _turn_speed:=0.
var _acquiring:=false

func toggle(g):
	if active:
		active=false
		stop()
		g.cam.transform=_saved
		g.cam.fov=_saved_fov
		g.hero.visible=_saved_visible
		g.look_delay=maxf(g.look_delay,.42)
		g.settle=.18
	elif g.mode not in ["walk","ride","sit"] or g.stopping or (g.mode=="sit" and g.phase<1.):
		g.inform("请在动作结束后起飞")
		return
	else:
		active=true
		_saved=g.cam.transform
		_saved_fov=g.cam.fov
		_saved_visible=g.hero.visible
		g.avatar.velocity=Vector3.ZERO
		g.speed=0.
		g.near=null
		g.greet_ready=false
		g.hero.hide()
		if g.mode=="ride":
			g.lean=0.
			g.steer=0.
			g.selected.visual.rotation.z=0.
		g.update_pose(0.)
		place(g,g.avatar.position,g.yaw,2.65)
		help_time=11.
	lens_time=0.
	g.request=false
	g.message_time=0.
	g.cam.reset_physics_interpolation()
	g.photo._stream()
	g.extras.update_local(.016,g.cam.position if active else g.avatar.position,g.town)

func place(g,feet:Vector3,heading:float,lift:=5.2):
	stop()
	yaw=heading
	to_yaw=yaw
	pitch=-.11
	to_pitch=pitch
	roll=0.
	_turn_speed=0.
	fov=49.
	to_fov=fov
	var origin:=feet+Vector3.UP*1.5
	var p:Vector3=g.clearance.fly(g,origin,feet+Vector3.UP*lift)
	height=p.y-g.clearance.floor_y(g,p)
	g.cam.transform=Transform3D(Basis.from_euler(Vector3(pitch,yaw,0)),p)
	g.cam.fov=fov
	g.hero.hide()

func hover():
	cruising=false
	ground_speed=0.
	velocity=Vector3.ZERO
	to_yaw=yaw
	to_pitch=pitch
	_acquiring=false

func stop():
	hover()
	anchor=Vector3.INF

func aim(delta:Vector2,sensitivity:float):
	if anchor.is_finite():return
	var scale_factor:=sensitivity*clampf(tan(deg_to_rad(fov*.5))/.456,.25,1.4)
	to_yaw-=delta.x*.00245*scale_factor
	to_pitch=clampf(to_pitch-delta.y*.00223*scale_factor,-MAX_TILT,MAX_TILT)

func input(g,e:InputEvent):
	if e is InputEventMouseMotion and Input.mouse_mode==Input.MOUSE_MODE_CAPTURED:
		aim(e.screen_relative,g.look_speed)
	elif e is InputEventMouseButton and e.pressed:
		match e.button_index:
			MOUSE_BUTTON_LEFT:
				if Input.mouse_mode==Input.MOUSE_MODE_CAPTURED:help_time=0. if help_time>0. else 10.
				elif not g.headless_test:Input.mouse_mode=Input.MOUSE_MODE_CAPTURED
			MOUSE_BUTTON_WHEEL_UP,MOUSE_BUTTON_WHEEL_DOWN:
				lens_time=1.8
				to_fov=clampf(to_fov+(-3. if e.button_index==MOUSE_BUTTON_WHEEL_UP else 3.),16.,68.)
			MOUSE_BUTTON_RIGHT:_acquiring=true
			MOUSE_BUTTON_MIDDLE:
				if anchor.is_finite():return
				cruising=not cruising
				_wait_release=Keys.held("forward")
				var horizontal:=Vector2(velocity.x,velocity.z).length()
				_cruise_speed=clampf(horizontal,2.,28.) if horizontal>1. else 11.
	elif e is InputEventKey and e.pressed and not e.echo:
		if Keys.matches(e,"alternate"):
			anchor=Vector3.INF
			to_pitch=0.
		elif Keys.matches(e,"brake"):cruising=false

func _target(g):
	if anchor.is_finite():
		anchor=Vector3.INF
		to_yaw=yaw
		to_pitch=pitch
		return
	var p:Vector3=g.cam.position
	var ray:Vector3=-g.cam.basis.z
	var query:=PhysicsRayQueryParameters3D.create(p,p+ray*450.,8)
	var hit:Dictionary=g.get_world_3d().direct_space_state.intersect_ray(query)
	var range_m:float=p.distance_to(hit.position) if hit else 450.
	var found:=not hit.is_empty()
	# Include water and the rolling terrain, which have no physics bodies.
	var i:=.25
	while i<range_m:
		var test:=p+ray*i
		if test.y<=g.clearance.floor_y(g,test):
			range_m=i
			found=true
			break
		i+=clampf(i*.023,.3,1.65)
	if not found or range_m<2.:
		g.inform("将取景框对准稍远的地面或建筑")
		return
	anchor=p+ray*range_m
	cruising=false

func poll(g,dt:float):
	if _acquiring:
		_acquiring=false
		_target(g)
	var up:bool=Keys.held("interact") or g.key(KEY_PAGEUP)
	var down:bool=Keys.held("descend") or g.key(KEY_PAGEDOWN)
	var move:=Vector3(float(Keys.held("right"))-float(Keys.held("left")),float(up)-float(down),
		float(Keys.held("backward"))-float(Keys.held("forward")))
	var pan:=Vector2(float(g.key(KEY_RIGHT))-float(g.key(KEY_LEFT)),float(g.key(KEY_DOWN))-float(g.key(KEY_UP)))
	slow=g.key(KEY_CTRL)
	aim(pan*dt*(187. if slow else 540.),g.look_speed)
	step(g,dt,move,Keys.held("run"),Keys.held("brake"))

func step(g,dt:float,stick:Vector3,fast:bool,brake:bool):
	help_time=maxf(0.,help_time-dt)
	lens_time=maxf(0.,lens_time-dt)
	var p:Vector3=g.cam.position
	var max_speed:=2.15 if slow else (28. if fast else 10.5)
	var locked:=anchor.is_finite()
	# Engaging cruise with W held should survive releasing that key.
	if stick.z>=0.:_wait_release=false
	if brake or stick.z>0. or (stick.z<0. and not _wait_release):cruising=false
	var local:=stick.limit_length()*max_speed
	if cruising:
		local.z=-minf(_cruise_speed,max_speed) if slow else -_cruise_speed
		local=local.limit_length(max_speed if slow else maxf(_cruise_speed,max_speed))
	local.y*=.65
	var axis:=Basis(Vector3.UP,yaw)
	if locked:
		var radial:=Vector3(p.x-anchor.x,0,p.z-anchor.z)
		var radius:=radial.length()
		if radius>.03:axis=Basis(Vector3.UP,atan2(radial.x,radial.z))
		# Limit angular rate at close range. The moving frame keeps a
		# constant radius during a pure strafe, even after a speed change.
		local.x=clampf(local.x,-radius*.73,radius*.73)
		local.z=maxf(local.z,-maxf(0.,radius-2.)*1.85)
	var damp:=1.-exp(-dt*(17. if brake else 4.8 if stick!=Vector3.ZERO else 3.85))
	var inertial:=axis.inverse()*velocity
	inertial=inertial.lerp(Vector3.ZERO if brake else local,damp)
	if inertial.length()<.012:inertial=Vector3.ZERO
	velocity=axis*inertial
	var desired:=velocity
	if locked:
		var radius:=Vector2(p.x-anchor.x,p.z-anchor.z).length()
		desired-=axis.z*(.5*dt*inertial.x*inertial.x/maxf(radius,1.))
	velocity.y=minf(velocity.y,maxf(0.,CEILING-p.y)*2.2)
	desired.y=velocity.y
	desired=g.boundary.guide(p,desired,true)
	var next:Vector3=g.clearance.fly(g,p,p+desired*dt)
	next=g.boundary.limit(next)
	next.y=clampf(next.y,g.clearance.floor_y(g,next)+.34,CEILING)
	var real:Vector3=(next-p)/dt
	# Erase velocity only into a contact normal, never along the wall.
	var lost:=desired-real
	if lost.length_squared()>.01:
		var normal:=lost.normalized()
		velocity-=normal*maxf(0.,velocity.dot(normal))
	ground_speed=lerpf(ground_speed,real.length(),1.-exp(-dt*10.))
	height=next.y-g.clearance.floor_y(g,next)
	if locked:
		var delta:=anchor-next
		var horizontal:=Vector2(delta.x,delta.z).length()
		if horizontal>.04:
			to_yaw=atan2(-delta.x,-delta.z)
			velocity=Basis(Vector3.UP,angle_difference(axis.get_euler().y,to_yaw))*velocity
		to_pitch=clampf(atan2(delta.y,horizontal),-MAX_TILT,MAX_TILT)
	var angle:=angle_difference(yaw,to_yaw)
	var turn:=angle* (1.-exp(-dt*10.4))
	turn=clampf(turn,-dt*2.55,dt*2.55)
	if locked:turn=clampf(angle,-dt*2.8,dt*2.8)
	yaw=wrapf(yaw+turn,-PI,PI)
	to_yaw=wrapf(to_yaw,-PI,PI)
	pitch=move_toward(pitch,lerpf(pitch,to_pitch,1. if locked else 1.-exp(-dt*10.4)),dt*2.15)
	_turn_speed=lerpf(_turn_speed,turn/dt,1.-exp(-dt*6.))
	var bank:=clampf(_turn_speed*.055-.0026*inertial.x,-.067,.067)
	roll=lerpf(roll,bank*smoothstep(.6,9.,ground_speed),1.-exp(-dt*5.))
	fov=lerpf(fov,to_fov+smoothstep(12.,28.,ground_speed)*3.5,1.-exp(-dt*6.))
	g.cam.transform=Transform3D(Basis.from_euler(Vector3(pitch,yaw,roll)),next)
	g.cam.fov=fov
	g.hero.visible=next.distance_squared_to(g.avatar.position+Vector3.UP)>1.44
