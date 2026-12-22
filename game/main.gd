extends Node3D
## JLU Campus | Jilin University. Outdoor traversal in metres, Y-up.
signal entering(title:String)
const Doors=preload("res://interiors/doors.gd")
var doorway:=""
var session
var trip
var stride
const Bindings=preload("res://ui/bindings.gd")
const Stops = preload("res://street/stops.gd")
const HOME := Vector3(15.8,0,-86.3)
const START := .133
var town = preload("res://world/district.gd").new()
var trees = preload("res://nature/groves.gd").new()
var extras = preload("res://actor/ambience.gd").new()
var street = Stops.new()
var hero = preload("res://actor/student.gd").new()
var avatar := CharacterBody3D.new()
var cam := Camera3D.new()
var hud
var atlas=preload("res://ui/atlas.gd").new()
var audio
var tracks=preload("res://world/tracks.gd").new()
var climate=preload("res://world/climate.gd").new()
var photo=preload("res://ui/photo.gd").new()
var folio=preload("res://ui/folio/book.gd").new()
var memories=preload("res://ui/memories.gd").new()
var swifts=preload("res://world/swifts.gd").new()
var flight=preload("res://actor/flight.gd").new()
var clearance=preload("res://world/camera_clearance.gd").new()
var boundary=preload("res://world/campus_boundary.gd").new()
var mode := "walk"
var phase := 0.
var clock := 0.
var gait := 0.
var speed := 0.
var steer := 0.
var lean := 0.
var yaw := START
var heading := START
var pitch := -.071
var look_delay := 0.
var zoom := 1.
var boom := 4.16
var shoulder := .41
var elevator := 1.405
var focus := HOME
var selected: Stops.Stop
var near: Stops.Stop
var route: Array[Vector3]=[]
var request := false
var stopping := false
var contact=preload("res://world/contact.gd").new(1.21,.905,.47)
var settle := 0.
var blocked := 0.
var ready_to_play := false
var greet_ready:=false
var message := ""
var message_time:=0.
var capsule := CapsuleShape3D.new()
var front_wheel := CollisionShape3D.new()
var rear_wheel := CollisionShape3D.new()
var test_shape := PhysicsShapeQueryParameters3D.new()
var headless_test:=false
var launch_time:=0
var staged:=false
var start_music:=true
var waiting_for_intro:=false
var look_speed:=1.
var build_progress:=0.

func _ready():
	if session:stride=preload("res://after/stride.gd").new()
	launch_time=Time.get_ticks_msec()
	headless_test=OS.get_cmdline_user_args().has("--check")
	if not staged and not headless_test and DisplayServer.get_name()!="headless":
		var usable=DisplayServer.screen_get_usable_rect(get_window().current_screen)
		var window=get_window()
		var scale_factor=minf(1.,minf((usable.size.y-52.)/window.size.y,(usable.size.x-24.)/window.size.x))
		if scale_factor<1.:
			window.size=Vector2i(Vector2(window.size)*scale_factor)
			window.position=usable.position+(usable.size-window.size)/2
	town.staged=staged
	add_child(town)
	if staged:
		while not town.built:
			if town.build_error!="":return
			build_progress=town.build_progress*.74
			await get_tree().process_frame
		build_progress=.74
		await get_tree().process_frame
	clearance.prepare(self)
	add_child(trees)
	if staged:
		build_progress=.84
		await get_tree().process_frame
	add_child(street)
	add_child(extras)
	add_child(swifts)
	avatar.motion_mode=CharacterBody3D.MOTION_MODE_FLOATING
	avatar.collision_layer=4
	avatar.collision_mask=3
	avatar.wall_min_slide_angle=.16
	avatar.safe_margin=.009
	add_child(avatar)
	capsule.radius=.296
	capsule.height=1.69
	var shape=CollisionShape3D.new()
	shape.shape=capsule
	shape.position.y=.91
	avatar.add_child(shape)
	for wheel in [front_wheel,rear_wheel]:
		wheel.shape=CapsuleShape3D.new()
		wheel.shape.height=.82
		wheel.shape.radius=.28
		wheel.position=Vector3(0,.47,-.54 if wheel==front_wheel else .54)
		wheel.disabled=true
		avatar.add_child(wheel)
	test_shape.shape=capsule
	test_shape.collision_mask=3
	avatar.position=HOME
	avatar.position.y=town.level(HOME)
	add_child(hero)
	hero.add_child(contact)
	hero.position=avatar.position
	hero.rotation.y=heading
	add_child(cam)
	cam.fov=54.
	cam.near=.056
	cam.far=1170.
	cam.current=true
	focus=avatar.position
	follow(.016)
	trees.update_view(cam.position)
	town.meadow.follow(cam.position)
	await get_tree().physics_frame
	build_progress=.93
	street.fill(town,trees,HOME,START)
	# Services own their resources, while traversal owns the input state.
	var layer=CanvasLayer.new()
	add_child(layer)
	hud=preload("res://ui/hud.gd").new()
	hud.game=self
	layer.add_child(hud)
	atlas.game=self
	layer.add_child(atlas)
	if DisplayServer.get_name()!="headless":
		audio=preload("res://sound/summer.gd").new()
		audio.music_enabled=start_music
		add_child(audio)
	photo.game=self
	layer.add_child(photo)
	memories.game=self
	layer.add_child(memories)
	memories.connect_studio()
	folio.game=self
	layer.add_child(folio)
	add_child(tracks)
	add_child(climate)
	build_progress=1.
	ready_to_play=true
	if not waiting_for_intro and not headless_test:Input.mouse_mode=Input.MOUSE_MODE_CAPTURED
	print("Play ready ",Time.get_ticks_msec()-launch_time,"ms")
func _notification(what):
	if what==NOTIFICATION_APPLICATION_FOCUS_OUT and ready_to_play and not headless_test:
		if flight.active:flight.hover()
		Input.mouse_mode=Input.MOUSE_MODE_VISIBLE

func _unhandled_input(e):
	if not ready_to_play or waiting_for_intro or atlas.visible or photo.active or folio.visible:return
	if e is InputEventKey and e.pressed and not e.echo:
		if flight.active:e=Bindings.pilot_event(e)
		if stride and stride.airborne and (Bindings.matches(e,"flight") or Bindings.matches(e,"photo")):return
		if Bindings.matches(e,"flight"):
			flight.toggle(self)
			get_viewport().set_input_as_handled()
		elif Bindings.matches(e,"photo"):
			request=false
			photo.enter()
			get_viewport().set_input_as_handled()
		elif Bindings.matches(e,"map"):
			atlas.show_chart()
			get_viewport().set_input_as_handled()
		elif Bindings.event_code(e)==KEY_ESCAPE:
			Input.mouse_mode=Input.MOUSE_MODE_VISIBLE
		elif Bindings.matches(e,"fullscreen"):
			var win=get_window()
			win.mode=Window.MODE_WINDOWED if win.mode==Window.MODE_FULLSCREEN else Window.MODE_FULLSCREEN
		elif flight.active and not Bindings.matches(e,"hud"):
			flight.input(self,e)
		elif stride and mode=="walk" and Bindings.matches(e,"brake"):
			stride.request(self)
		elif Bindings.matches(e,"interact") or Bindings.matches(e,"alternate"):
			request=true
		elif Bindings.matches(e,"hud") and hud:
			hud.visible=not hud.visible
	elif flight.active:
		flight.input(self,e)
	elif e is InputEventMouseButton and e.pressed:
		if e.button_index==MOUSE_BUTTON_LEFT and not headless_test:Input.mouse_mode=Input.MOUSE_MODE_CAPTURED
		if e.button_index in [MOUSE_BUTTON_WHEEL_UP,MOUSE_BUTTON_WHEEL_DOWN]:
			zoom=clampf(zoom+(-.085 if e.button_index==MOUSE_BUTTON_WHEEL_UP else .085),.67,1.6)
	elif e is InputEventMouseMotion and Input.mouse_mode==Input.MOUSE_MODE_CAPTURED:
		var rate:float=look_speed
		if session and session.weapons and session.weapons.scoped():rate/=session.weapons.scope_power()
		yaw-=e.screen_relative.x*.0026*rate
		pitch=clampf(pitch-e.screen_relative.y*.00225*rate,-.96,.55 if session and session.weapons and session.weapons.slot>0 else .36)
		look_delay=1.26

func inform(msg:String):
	message=msg
	message_time=2.1

func _physics_process(dt):
	if not ready_to_play or waiting_for_intro or atlas.visible or photo.active or folio.visible:return
	if session and session.phone_open():
		message_time=maxf(0.,message_time-dt)
		extras.update_local(dt,avatar.position,town)
		session.tick(dt)
		return
	clock+=dt
	if flight.active:
		if session:session.tick(dt)
		message_time=maxf(0.,message_time-dt)
		if not headless_test and (not get_window().has_focus() or Input.mouse_mode!=Input.MOUSE_MODE_CAPTURED):
			flight.hover()
			return
		flight.poll(self,dt)
		photo._stream()
		extras.update_local(dt,cam.position,town)
		if audio:audio.step_frame(dt,"flight",flight.ground_speed,0.,0.,0,cam.position)
		return
	look_delay=maxf(0.,look_delay-dt)
	message_time=maxf(0.,message_time-dt)
	settle=maxf(0.,settle-dt)
	var move=Vector2(
		float(Bindings.held("right"))-float(Bindings.held("left")),
		float(Bindings.held("backward"))-float(Bindings.held("forward"))
	).limit_length()
	var pan=Vector2(float(key(KEY_LEFT))-float(key(KEY_RIGHT)),float(key(KEY_UP))-float(key(KEY_DOWN)))
	var tools=session.weapons if session else null
	if tools and tools.wheel:
		pan=Vector2.ZERO
		move=Vector2.ZERO
	elif tools and tools.scoped():pan/=tools.scope_power()
	if pan.length_squared()>0.:
		yaw+=pan.x*dt*2.16
		pitch=clampf(pitch+pan.y*dt*1.2,-.96,.55 if tools and tools.slot>0 else .36)
		look_delay=1.26
	update_near()
	greet_ready=mode=="walk" and not near and town.swans.can_greet(avatar.position,cam)
	if request:
		interact()
		request=false
	match mode:
		"walk":
			var wanted=Basis(Vector3.UP,yaw)*Vector3(move.x,0,move.y)*(5.2 if Bindings.held("run") else 1.78)
			if tools and tools.aligned():wanted=wanted.limit_length(1.36)
			walk(wanted,dt)
			if tools and tools.aligned():heading=yaw
		"approach":
			approach(dt)
		"scan":
			phase=minf(1.,phase+dt/2.2)
			heading=selected.heading()-.46*smoothstep(.0,.22,phase)*(1.-smoothstep(.71,1.,phase))
			if phase>=1.:begin("mount")
		"mount","dismount":
			var mount=mode=="mount"
			phase=clampf(phase+(dt/1.45 if mount else -dt/1.45),0.,1.)
			var u=smoothstep(0.,1.,phase)
			avatar.position=selected.onto().lerp(selected.pos(),u)
			selected.visual.roll(selected.wheel,selected.crank,0.,phase<.38)
			if mount and phase>=1.:
				begin("ride")
				set_wheels(true)
				stopping=false
			elif not mount and phase<=0.:resume_walk()
		"ride":ride(move,dt)
		"sit","stand":
			phase=clampf(phase+(dt/1.15 if mode=="sit" else -dt/1.15),0.,1.)
			if mode=="stand" and phase<=0.:
				avatar.position=selected.onto()
				resume_walk()
	update_pose(dt)
	if session and not waiting_for_intro:session.tick(dt)
	tracks.record(town,avatar.position,heading,gait,mode)
	follow(dt)
	trees.update_view(cam.position)
	town.meadow.follow(cam.position)
	extras.update_local(dt,avatar.position,town)
	if audio:audio.step_frame(dt,mode,absf(speed),selected.crank if mode=="ride" else gait,phase,town.surface(avatar.position),avatar.position)

func key(k:Key)->bool:
	return Input.is_physical_key_pressed(k) or Input.is_key_pressed(k)
func begin(next:String):
	if stride:stride.reset()
	mode=next
	phase=1. if next in ["stand","dismount"] else 0.
	near=null
	blocked=0.
	speed=0.
	avatar.velocity=Vector3.ZERO

func update_near():
	near=null
	doorway=""
	if mode!="walk" or settle>0 or stride and stride.airborne:return
	if entering.has_connections():
		doorway=Doors.nearby(self)
		if doorway!="":return
	var value:=3.55
	for s in street.all:
		if s.is_ring:s.face_lawn(avatar.position)
		var delta=s.pos()-avatar.position
		if delta.length_squared()>(12.5 if s.kind=="bike" else 3.05*3.05):continue
		var score=delta.length()+.42*cam.basis.z.dot(delta.normalized())-(.08 if s.is_bike else 0.)
		if score<value:
			var check=PhysicsRayQueryParameters3D.create(avatar.position+Vector3.UP,s.pos()+Vector3.UP*.82,1)
			if not get_world_3d().direct_space_state.intersect_ray(check).is_empty():continue
			value=score
			near=s
func set_wheels(on:bool):
	var cart:=on and selected!=null and selected.kind=="cart"
	front_wheel.disabled=not on or cart
	rear_wheel.disabled=not on or cart
	if trip:
		if on:avatar.collision_mask|=16
		else:avatar.collision_mask&=~16
		trip.fleet.vehicle_collision(cart)
	avatar.rotation.y=heading if on else 0.
func clear_segment(a:Vector3,b:Vector3,exclude:Array[RID]=[])->bool:
	test_shape.transform=Transform3D(Basis.IDENTITY,a+Vector3.UP*.91)
	test_shape.motion=b-a
	test_shape.exclude=exclude
	var world=get_world_3d().direct_space_state
	var travel=world.cast_motion(test_shape)
	if travel.size()<2 or travel[0]<.999:return false
	test_shape.motion=Vector3.ZERO
	test_shape.transform=Transform3D(Basis.IDENTITY,b+Vector3.UP*.91)
	return world.intersect_shape(test_shape,1).is_empty() and town.surface(b)!=6

func plan_path(s:Stops.Stop)->Array[Vector3]:
	var start=avatar.position
	var finish=s.onto()
	if clear_segment(start,finish):return [finish]
	var best:Array[Vector3]=[]
	var length:=10.
	# Go around both ends, including a second corner when approaching from behind.
	for sign_x in [-1.,1.]:
		var bend=s.pos()+s.visual.basis*(Vector3(-.73,0,sign_x*1.33) if s.is_bike else Vector3(sign_x*1.63,0,-.73))
		if s.kind=="cart":bend=s.pos()+s.visual.basis*Vector3(s.boarding_side*1.2,0,sign_x*1.84)
		if not clear_segment(bend,finish):continue
		var approach_route:Array[Vector3]=[bend,finish]
		if not clear_segment(start,bend):
			var extra=s.pos()+s.visual.basis*(Vector3(.69,0,sign_x*1.33) if s.is_bike else Vector3(sign_x*1.63,0,.8))
			if s.kind=="cart":extra=s.pos()+s.visual.basis*Vector3(-s.boarding_side*1.2,0,sign_x*1.84)
			if not clear_segment(start,extra) or not clear_segment(extra,bend):continue
			approach_route.push_front(extra)
		var last=start
		var dist:=0.
		for corner in approach_route:
			dist+=corner.distance_to(last)
			last=corner
		if dist<length:
			best=approach_route
			length=dist
	return best

func interact():
	if stride and stride.airborne:return
	if mode=="walk" and doorway!="":
		if photo.saving or folio.exporting:
			inform("请等待导出完成")
			return
		entering.emit(doorway)
	elif mode=="walk" and near:
		if session and session.carrying():
			session.say("请先装车或放下手中物品")
			return
		if near.kind!="bike" and not trip.fleet.can_board(near):return
		if near.kind=="cart":
			near.boarding_side=-1. if near.visual.to_local(avatar.position).x<0. else 1.
		route=plan_path(near)
		if route.is_empty() and near.kind=="cart":
			near.boarding_side*=-1.
			route=plan_path(near)
		if route.is_empty():
			inform("请靠近驾驶室" if near.kind=="cart" else ("请靠近单车左侧" if near.is_bike else "请移动到长椅前方"))
			return
		selected=near
		begin("approach")
	elif mode=="walk" and town.swans.greet(avatar.position,cam):
		inform("天鹅向你点了点头")
	elif mode=="approach":
		begin("walk")
		selected=null
	elif mode=="ride":stopping=true
	elif mode=="sit" and phase>.95:begin("stand")

func resume_walk():
	selected.active(true)
	selected=null
	begin("walk")
	gait=0.
	settle=.47

func approach(dt:float):
	if route.size()>0:
		var delta=route[0]-avatar.position
		delta.y=0
		if delta.length()>.035:
			var direction=delta.normalized()
			var v=minf(1.7,minf(delta.length()/dt,delta.length()*6.+.19))
			walk(direction*v,dt,true)
			if speed<.08:blocked+=dt
			else:blocked=0.
			if blocked>.46:
				inform("请换个位置再试")
				begin("walk")
				selected=null
			return
		route.pop_front()
		if route.size()>0:return
	speed=move_toward(speed,0,dt*9.)
	heading=rotate_toward(heading,selected.heading(),dt*6.2)
	if absf(angle_difference(heading,selected.heading()))<.012:
		selected.active(false)
		heading=selected.heading()
		avatar.position=selected.onto()
		if selected.kind!="bike":
			trip.fleet.boarded(selected)
			begin("mount")
		else:begin("scan" if selected.is_bike else "sit")

func walk(wanted:Vector3,dt:float,automatic:=false):
	wanted=boundary.guide(avatar.position,wanted,false)
	if stride and not automatic:wanted=stride.prepare(self,wanted,dt)
	avatar.velocity=avatar.velocity.move_toward(wanted,dt*(4.8 if stride and stride.airborne else 13.))
	if automatic or wanted.length_squared()<.001 and avatar.velocity.length()<.11:avatar.velocity=wanted
	avatar.velocity.y=0.
	if wanted.length_squared()>.002:
		heading=rotate_toward(heading,atan2(-wanted.x,-wanted.z),dt*9.4)
	var distance=stride.move(self,dt) if stride and not automatic else advance(dt)
	speed=distance/dt
	gait=fposmod(gait+TAU*distance/lerpf(1.40,2.7,smoothstep(2.25,4.35,speed)),TAU)

func advance(dt:float)->float:
	var old=avatar.position
	avatar.move_and_slide()
	avatar.position=boundary.limit(avatar.position)
	if town.surface(avatar.position)==6 and town.surface(old)!=6:
		avatar.position=old
		avatar.velocity=Vector3.ZERO
	# Feet follow the top of a riser quickly. Keep the camera damped
	# independently, and never snap from the ground onto a balcony edge.
	var floor_y:float=town.level(avatar.position)
	if absf(floor_y-old.y)>.36 and absf(floor_y-town.level(old))>.32:
		avatar.position=old
		avatar.velocity=Vector3.ZERO
		return 0.
	var d=avatar.position-old
	var rate:=69. if absf(floor_y-old.y)>.045 else 36.
	avatar.position.y=lerpf(old.y,floor_y,1.-exp(-rate*dt))
	return Vector2(d.x,d.z).length()

func ride(input:Vector2,dt:float):
	if selected.kind!="bike":
		trip.fleet.drive(input,dt,stopping or Bindings.held("brake"))
	else:
		_pedal(input,dt)
	if stopping and absf(speed)<.04:
		selected.visual.rotation.z=0.
		steer=0.
		lean=0.
		var clear:=clear_segment(avatar.position,selected.onto())
		if not clear and selected.kind=="cart":
			selected.boarding_side*=-1.
			clear=clear_segment(avatar.position,selected.onto())
		if clear:
			set_wheels(false)
			begin("dismount")
		else:
			inform("空间不足，请向前移动一点")
			stopping=false

func _pedal(input:Vector2,dt:float):
	var throttle=-input.y
	if stopping or Bindings.held("brake"):speed=move_toward(speed,0.,7.3*dt)
	elif throttle>.0:
		var loaded:bool=trip!=null and trip.loaded()
		speed=move_toward(speed,7.8 if loaded else 9.7,dt*((2.9 if loaded else 3.4)-speed*.123))
	elif throttle<.0:speed=move_toward(speed,-1.6,(6.2 if speed>.08 else 1.55)*dt)
	else:speed=move_toward(speed,0.,dt*(.46+speed*speed*.009))
	var max_angle=lerpf(.64,.156,smoothstep(.75,9.9,absf(speed)))
	var turning=0. if stopping else -input.x*max_angle
	steer=lerpf(steer,turning,1.-exp(-dt*8.4))
	var rate=speed*tan(steer)/1.08
	heading+=rate*dt
	lean=lerpf(lean,clampf(atan(rate*speed/9.81)*.47,-.35,.35),1.-exp(-dt*6.))
	avatar.rotation.y=heading
	var travel:Vector3=boundary.guide(avatar.position,-avatar.basis.z*speed,false)
	if travel.length_squared()>.001 and boundary.strength(avatar.position)>0.:
		var aligned:=travel*signf(speed)
		heading=rotate_toward(heading,atan2(-aligned.x,-aligned.z),dt*1.38)
		avatar.rotation.y=heading
	avatar.velocity=travel
	var moved=advance(dt)*signf(speed)
	if absf(moved)<absf(speed*dt)*.87:speed=moved/dt
	selected.wheel=fposmod(selected.wheel+moved/.34,TAU)
	if throttle>0. or speed<0.:
		selected.crank=fposmod(selected.crank+moved/(.34*2.3),TAU)
	selected.visual.position=avatar.position
	selected.visual.rotation=Vector3(0,heading,lean)
	selected.visual.roll(selected.wheel,selected.crank,steer,false)

func update_pose(_dt:float):
	var pose_mode=mode
	if mode=="approach":pose_mode="walk"
	if mode=="stand":pose_mode="sit"
	if mode=="dismount":pose_mode="mount"
	var cycle=pose_mode in ["ride","mount"]
	hero.position=avatar.position
	hero.rotation=Vector3(0,heading,lean)
	if pose_mode=="sit":
		var blend=smoothstep(.0,.39,phase)
		hero.position=selected.pos()+selected.visual.basis*Vector3(0,0,-.275*(1.-blend))
	contact.visible=not cycle and pose_mode!="sit"
	if stride and mode=="walk" and (stride.airborne or stride.brace>0.):
		contact.position.y=.012-stride.lift
		hero.leap(stride.lift,stride.vertical,stride.brace,clock)
		return
	if stride:contact.position.y=.012
	if cycle and selected.kind=="cart":
		hero.drive(1. if mode=="ride" else phase,steer,clock,selected.boarding_side)
		return
	hero.pose(pose_mode,phase,selected.crank if cycle else gait,absf(speed),steer,lean,clock,stride.compression if stride else 0.)

func follow(dt:float):
	var riding=mode=="ride"
	var seating=mode in ["sit","stand"]
	var close=mode=="scan"
	var blending=mode in ["mount","dismount"]
	var fast=smoothstep(2.,9.5,absf(speed)) if riding else 0.
	if look_delay<=0.:
		if riding:
			yaw=lerp_angle(yaw,heading,1.-exp(-dt*(3.5+fast*1.9)))
			pitch=lerpf(pitch,-.213,1.-exp(-dt*1.73))
		elif close or blending:
			yaw=lerp_angle(yaw,selected.heading()+(.78 if close else .6*(1.-phase)),1.-exp(-dt*2.67))
			pitch=lerpf(pitch,-.18,1.-exp(-dt*3.61))
		elif seating and phase<.984 and mode=="sit":
			yaw=lerp_angle(yaw,heading+1.98,1.-exp(-dt*2.12))
			pitch=lerpf(pitch,-.119,1.-exp(-dt*1.97))
	var distance=(4.52+.54*fast if riding else (2.39 if close else (3.48 if seating or blending else 4.16)))*zoom
	var height=1.29 if close else (1.02 if seating else (1.45 if riding else 1.405))
	var lateral=.385 if close else (.12 if riding else .41)
	var tools=session.weapons if session and mode=="walk" else null
	if tools and tools.aim>0.:
		distance=lerpf(distance,1.86,tools.aim)
		lateral=lerpf(lateral,.735,tools.aim)
		height=lerpf(height,1.54,tools.aim)
	if selected and selected.kind=="cart" and (riding or blending):
		distance=5.84*zoom
		height=1.88
		lateral=.21
		if riding and look_delay<=0.:pitch=lerpf(pitch,-.38,1.-exp(-dt*3.8))
	var alpha=1.-exp(-dt*(16. if tools and tools.slot!=0 else 5.45))
	elevator=lerpf(elevator,height,alpha)
	shoulder=lerpf(shoulder,lateral,alpha)
	boom=lerpf(boom,distance,alpha)
	focus=focus.lerp(avatar.position,1.-exp(-dt*(10.1 if riding else 17.8)))
	var fov:float=tools.fov() if tools else 54.+fast*7.2-(7. if close else 0.)
	cam.fov=fov if tools and tools.scoped() else lerpf(cam.fov,fov,alpha)
	var rot=Basis(Vector3.UP,yaw)*Basis(Vector3.RIGHT,pitch)
	var origin=focus+Vector3.UP*elevator
	var end=origin+rot*Vector3(shoulder,0,boom)
	end=clearance.follow(self,origin,end,dt)
	# Once the ground lifts the boom, a steep look-up can crop the feet.
	# Recompose toward the shoulder without changing the player's input.
	var run:=Vector2(origin.x-end.x,origin.z-end.z).length()
	if pitch>0. and run>.66:
		var aim:=atan2(origin.y-end.y,run)
		var settle_pitch:=pitch-clampf(pitch-aim,0.,.34)*smoothstep(.66,1.6,run)*.7
		rot=Basis(Vector3.UP,yaw)*Basis(Vector3.RIGHT,settle_pitch)
	cam.transform=Transform3D(rot,end)
	hero.visible=origin.distance_to(end)>.66 and not (tools and tools.scoped())

# Query the survey and the actual physics bodies before changing any state.
# Reject roofs, water and obstacles. Check both wheels when staying on a bike.
func landing(at:Vector2,angle:float)->Vector3:
	var world=get_world_3d().direct_space_state
	var query=PhysicsShapeQueryParameters3D.new()
	query.shape=capsule
	query.collision_mask=3
	query.margin=.09
	var forward=Vector3(-sin(angle),0,-cos(angle))
	var offsets=[Vector3.ZERO]
	if mode=="ride":offsets.append_array([forward*.68,-forward*.68])
	for ring in 49:
		var n=maxi(1,mini(56,ring*7))
		for i in n:
			var p2=at+Vector2.from_angle(TAU*(i+ring*.382)/n)*ring
			var p=Vector3(p2.x,0,-p2.y)
			if boundary.distance_out(p)>boundary.BEGIN:continue
			if town.surface(p) not in [1,2,3]:continue
			p.y=town.level(p)
			var ok=true
			for d in offsets:
				var q=p+d
				if town.surface(q) not in [1,2,3] or absf(town.level(q)-p.y)>.23:
					ok=false
					break
				query.transform=Transform3D(Basis.IDENTITY,q+Vector3.UP*.92)
				if not world.intersect_shape(query,1).is_empty():
					ok=false
					break
			if ok:return p
	return Vector3.INF

func travel_to(at:Vector2,angle:float)->float:
	if flight.active:
		# An aircraft can hold a position above water and rooftops. Cast down
		# from the ceiling so no intervening storey can contain the lens.
		var top:=Vector3(at.x,flight.CEILING,-at.y)
		if boundary.distance_out(top)>boundary.BEGIN:return -1.
		var aim:=PhysicsRayQueryParameters3D.create(top,top-Vector3.UP*160.,11)
		var hit:=get_world_3d().direct_space_state.intersect_ray(aim)
		var ground:float=clearance.floor_y(self,top)
		top.y=maxf(ground,hit.position.y if hit else ground)
		if top.y+5.2>flight.CEILING:return -1.
		flight.place(self,top,angle)
		photo._stream()
		extras.update_local(.04,cam.position,town)
		return 0.
	var p=landing(at,angle)
	if not p.is_finite():return -1.
	if stride:stride.reset()
	route.clear()
	doorway=""
	request=false
	stopping=false
	speed=0.
	gait=0.
	lean=0.
	steer=0.
	near=null
	heading=angle
	yaw=angle
	pitch=-.116
	look_delay=0.
	if mode=="ride":
		selected.visual.position=p
		selected.visual.rotation=Vector3(0,angle,0)
		selected.visual.roll(selected.wheel,selected.crank,0.,false)
		begin("ride")
		set_wheels(true)
	else:
		if selected:
			if selected.is_bike:
				selected.visual.rotation.z=0.
				selected.visual.roll(selected.wheel,selected.crank,0.,true)
			selected.active(true)
			selected=null
		set_wheels(false)
		begin("walk")
	avatar.position=p
	avatar.reset_physics_interpolation()
	focus=p
	settle=.22
	update_pose(0.)
	follow(2.)
	cam.reset_physics_interpolation()
	hero.reset_physics_interpolation()
	trees.update_view(cam.position)
	town.meadow.follow(cam.position)
	extras.update_local(.04,p,town)
	return at.distance_to(Vector2(p.x,-p.z))
