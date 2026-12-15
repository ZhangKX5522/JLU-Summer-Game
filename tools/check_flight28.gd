extends SceneTree
## Integration probes for the pilot controls. --check isolates the save folders.
const Keys=preload("res://ui/bindings.gd")
const DT:=1./60.
var g
var f
var checks:=0
var failures:=0

func _initialize():
	run.call_deferred()

func check(ok:bool,what:String):
	checks+=1
	if not ok:
		failures+=1
		if failures<10:push_error(what)

func key(k:Key,fine:=false):
	var e:=InputEventKey.new()
	e.physical_keycode=k
	e.pressed=true
	e.ctrl_pressed=fine
	g._unhandled_input(e)

func mouse(k:MouseButton):
	var e:=InputEventMouseButton.new()
	e.button_index=k
	e.pressed=true
	g._unhandled_input(e)

func move(stick:Vector3,ticks:int,boost:=false,brake:=false):
	for i in ticks:f.step(g,DT,stick,boost,brake)

func run():
	if "--check" not in OS.get_cmdline_user_args():
		quit(2)
		return
	g=load("res://campus.tscn").instantiate()
	root.add_child(g)
	while not g.ready_to_play:await physics_frame
	g.set_physics_process(false)
	await physics_frame
	f=g.flight
	var feet:Vector3=g.avatar.position
	var original:Transform3D=g.cam.transform
	key(KEY_V)
	check(f.active and not g.photo.active,"launch")
	move(Vector3.UP,145,true)
	var initial:Vector3=g.cam.position
	move(Vector3.FORWARD,70,true)
	var speed:float=f.ground_speed
	check(speed>25. and initial.distance_to(g.cam.position)>24.,"accelerate")
	mouse(MOUSE_BUTTON_MIDDLE)
	f._wait_release=true # W still held at the instant cruise is engaged.
	move(Vector3.FORWARD,2,true)
	move(Vector3.ZERO,28)
	check(f.cruising and absf(f.ground_speed-speed)<.4,"cruise")
	f.slow=true
	move(Vector3.ZERO,130)
	check(f.ground_speed<2.4 and f.cruising,"fine trim")
	f.slow=false
	move(Vector3.ZERO,45,false,true)
	check(not f.cruising and f.ground_speed<.1,"brake")
	mouse(MOUSE_BUTTON_WHEEL_UP)
	move(Vector3.ZERO,80)
	check(f.fov<47.,"zoom")
	key(KEY_F,true)
	move(Vector3.ZERO,80)
	check(absf(f.pitch)<.002,"pitch reset")
	key(KEY_H,true)
	check(not g.hud.visible,"clean view")
	var pose:Transform3D=g.cam.transform
	key(KEY_P,true)
	check(g.photo.active and g.cam.position.is_equal_approx(pose.origin),"studio handover")
	g.photo.leave()
	check(f.active and g.cam.transform.is_equal_approx(pose) and not g.hud.visible,"studio return")
	key(KEY_M,true)
	check(g.atlas.visible,"pilot map")
	g.atlas.chosen=true
	g.atlas.spot=Vector2(73.,709.)
	g.atlas.confirm()
	check(not g.atlas.visible and g.cam.position.distance_to(Vector3(73.,5.,-709.))<1.,"water map")
	check(g.travel_to(Vector2(0.,200.),0.)>=0 and g.cam.position.y>55.,"roof map")
	check(g.travel_to(Vector2(950.,950.),0.)<0,"out of bounds map")
	check(g.avatar.position==feet,"stationary pilot")
	key(KEY_V,true)
	check(not f.active and g.cam.transform.is_equal_approx(original),"recall")
	key(KEY_V)
	g.cam.position=Vector3(20.,29.,-87.)
	f.yaw=deg_to_rad(11.)
	f.pitch=deg_to_rad(1.)
	g.cam.rotation=Vector3(f.pitch,f.yaw,0)
	mouse(MOUSE_BUTTON_RIGHT)
	f.poll(g,DT)
	check(f.anchor.is_finite(),"lock")
	if f.anchor.is_finite():
		var radius:float=f.anchor.distance_to(g.cam.position)
		move(Vector3.RIGHT,300)
		check(absf(radius-f.anchor.distance_to(g.cam.position))<.15,"constant orbit radius")
		check(g.cam.position.direction_to(f.anchor).dot(-g.cam.basis.z)>.9999,"target registration")
		mouse(MOUSE_BUTTON_RIGHT)
		f.poll(g,DT)
		check(not f.anchor.is_finite(),"unlock")
	move(Vector3.UP,420,true)
	check(g.cam.position.y<=120.001 and g.cam.position.y>119.75,"ceiling")
	f.stop()
	g.cam.position=Vector3(15.,37.,10.)
	f.yaw=PI
	f.to_yaw=PI
	var peak:=0.
	for i in 490:
		f.step(g,DT,Vector3.FORWARD,true,false)
		peak=maxf(peak,g.boundary.distance_out(g.cam.position))
	check(peak>45. and peak<g.boundary.FAR-.1,"gradual return wind")
	move(Vector3.BACK,150,true)
	check(g.boundary.distance_out(g.cam.position)<g.boundary.BEGIN,"reverse out of wind")
	key(KEY_V)
	# The same physical bike must remain selected after a remote flight.
	for i in 15:g._physics_process(DT)
	g.update_near()
	key(KEY_E)
	for i in 520:
		g._physics_process(DT)
		if g.mode=="ride":break
	check(g.mode=="ride","mount near launch")
	if g.mode=="ride":
		var bike=g.selected
		var parked:Vector3=g.avatar.position
		var frame:Transform3D=bike.visual.transform
		key(KEY_V)
		g.travel_to(Vector2(73.,709.),0.)
		key(KEY_V)
		check(g.mode=="ride" and g.selected==bike and not f.active,"bike recall")
		check(g.avatar.position==parked and bike.visual.transform.is_equal_approx(frame),"parked on flight")
	# An old custom layout may have claimed V and Q before they existed.
	var old:=ConfigFile.new()
	old.set_value(Keys.SECTION,"photo",KEY_V)
	old.set_value(Keys.SECTION,"hud",KEY_Q)
	var path:="user://migration28-%d.cfg"%OS.get_process_id()
	if old.save(path)==OK:
		var layout:=Keys._read(path)
		check(layout.photo==KEY_V and layout.hud==KEY_Q and layout.flight!=KEY_V and layout.descend!=KEY_Q,"binding migration")
		DirAccess.remove_absolute(ProjectSettings.globalize_path(path))
	else:check(false,"temporary config")
	print("Flight checks ",checks," / failures ",failures," / max departure ",snappedf(peak,.01))
	g.queue_free()
	await process_frame
	await process_frame
	quit(int(failures!=0))
