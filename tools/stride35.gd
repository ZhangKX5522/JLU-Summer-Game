extends SceneTree
## --fixed-fps 60 --check. Exercise the physical capsule on a real street
## and temporary colliders. Also checks the actual brake key while walking.
const Session=preload("res://after/session.gd")
const OUT="res://../qa/v35/stride/"
const DT=1./60.
const SITE=Vector2(-320.,850.)
var g
var s:=Session.new()
var failed:=0
var graphic:=DisplayServer.get_name()!="headless"

func _initialize():
	if "--check" not in OS.get_cmdline_user_args():quit(2)
	else:run.call_deferred()

func check(ok:bool,label:String):
	if not ok:
		failed+=1
		push_error(label+" "+str(g.avatar.position))

func key():
	var event:=InputEventKey.new()
	event.keycode=g.Bindings.code("brake")
	event.pressed=true
	g._unhandled_input(event)

func block(height:float,depth:float):
	var stand:=StaticBody3D.new()
	var obstacle:=CollisionShape3D.new()
	obstacle.shape=BoxShape3D.new()
	obstacle.shape.size=Vector3(depth,height,1.75)
	stand.add_child(obstacle)
	g.add_child(stand)
	stand.position=g.avatar.position+Vector3(1.+depth*.5,height*.5,0)
	return stand

func walk(x:float):
	g.walk(Vector3.RIGHT*x,DT)
	g.clock+=DT
	g.update_near()
	g.update_pose(DT)
	s.tick(DT)

func snap(label:String):
	if not graphic:return
	var p:Vector3=g.avatar.position
	g.cam.look_at_from_position(p+Vector3(1.07,1.36,3.25),p+Vector3.UP*.81)
	for i in 3:await RenderingServer.frame_post_draw
	check(root.get_texture().get_image().save_jpg(OUT+label+".jpg",.96)==OK,"image")

func test_jump():
	g.travel_to(SITE,-PI*.5)
	var y:float=g.avatar.position.y
	var max_h:=0.
	var airborne:=0
	var data:Dictionary=s.d.community
	key()
	for i in 56:
		await physics_frame
		walk(1.78)
		if i==12:key()
		if i==18:await snap("apex")
		if i==40:await snap("landing")
		if g.stride.airborne:
			airborne+=1
			check(s.actions.is_empty(),"airborne action")
		max_h=maxf(max_h,g.avatar.position.y-y)
	print("Jump %.3f m / %.2fs, energy %.2f"%[max_h,airborne*DT,data.energy])
	check(max_h>.43 and max_h<.49 and airborne in range(34,39) and not g.stride.airborne,"arc")
	check(data.energy>=88. and data.energy<=89.,"one jump")
	for kind in ["speaker","dispatch","parcel"]:
		match kind:
			"speaker":s.d.box="hand"
			"dispatch":s.d.dispatch.items[0]="hand"
			"parcel":data.carrier="hand"
		key()
		await physics_frame
		walk(0.)
		check(not g.stride.airborne,"jump with "+kind)
		s.d.box="owner"
		s.d.dispatch.items[0]="source"
		data.carrier=""

func obstacles():
	for test in [[.20,1.4,false],[.23,.075,false],[1.75,1.,true]]:
		g.travel_to(SITE,-PI*.5)
		var old:Vector3=g.avatar.position
		var fixture=block(test[0],test[1])
		await physics_frame
		var top:=0.
		var passed:bool=test[1]>1.
		if test[2]:key()
		for i in 132:
			await physics_frame
			walk(1.78)
			top=maxf(top,g.avatar.position.y-old.y)
		var x:float=g.avatar.position.x-old.x
		print("Fixture ",test," moved ",x," peak ",top)
		if passed:check(x>3. and top>=.195 and top<.25,"low step")
		else:check(x<1.,"wall or narrow shelf")
		fixture.queue_free()
		await physics_frame

func clearance():
	g.travel_to(SITE,-PI*.5)
	var beam=block(.2,1.2)
	beam.position=g.avatar.position+Vector3.UP*2.13
	await physics_frame
	key()
	var peak:=0.
	for i in 45:
		await physics_frame
		walk(0.)
		peak=maxf(peak,g.stride.lift)
	check(peak>.15 and peak<.29 and not g.stride.airborne,"overhead beam")
	beam.queue_free()
	await physics_frame
	for y in range(580,787):
		for x in range(-5,160):
			var at:=Vector3(x,0,-y)
			if g.town.surface(at) not in [1,2,3] or g.town.surface(at+Vector3.RIGHT)!=6:continue
			if not is_zero_approx(g.travel_to(Vector2(x,y),-PI*.5)):continue
			key()
			for i in 48:
				await physics_frame
				walk(5.2)
				check(g.town.surface(g.avatar.position)!=6,"water guard")
			print("Roof peak ",peak," bank ",at," stopped ",g.avatar.position)
			check(not g.stride.airborne and g.avatar.position.x<=x+1.,"shore")
			return
	check(false,"no clear shoreline")

func stamina():
	g.travel_to(SITE,-PI*.5)
	var d:Dictionary=s.d.community
	d.energy=3.
	d.tired=false
	var best:=0.
	for i in 96:
		await physics_frame
		walk(5.2)
		best=maxf(best,g.speed)
	check(best>5.15 and d.tired and g.speed<1.82,"sprint fatigue")
	check(s.save(),"save stamina")
	var after:=Session.new()
	after.slot.path=s.slot.path
	check(after.restore() and after.d.community.tired,"stamina read")
	for i in 195:
		await physics_frame
		walk(0.)
	print("Sprint ",best,"m/s, rested ",d.energy)
	check(not d.tired and d.energy>=22.,"stamina recovery")
	d.energy=0.
	d.tired=true
	g.mode="sit"
	for i in 120:s.tick(DT)
	check(not d.tired and is_equal_approx(d.energy,30.),"bench recovery")
	g.mode="walk"
	s.panel.open_circle("home")
	for i in 60:s.tick(DT)
	s.panel.close_phone()
	check(is_equal_approx(d.energy,38.),"recovery while checking phone")
	s.d.minute=1190.
	s.d.result="silent"
	s.act("sleep")
	check(d.energy==100. and s.d.day==2,"overnight recovery")

func run():
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(OUT))
	s.slot.path=ProjectSettings.globalize_path(OUT+"%d/"%OS.get_process_id())
	s.start(false,true)
	g=load("res://campus.tscn").instantiate()
	g.session=s
	g.waiting_for_intro=true
	root.add_child(g)
	while not g.ready_to_play:await physics_frame
	g.set_physics_process(false)
	g.climate.set_process(false)
	g.trip=preload("res://after/ride.gd").new()
	g.trip.setup(g)
	s.attach(g,"")
	g.waiting_for_intro=false
	g.hud.hide()
	await physics_frame
	await test_jump()
	if not graphic:
		await obstacles()
		await clearance()
		await stamina()
	s.detach()
	if graphic:
		for kind in ["AudioStreamPlayer","AudioStreamPlayer3D"]:
			for node in g.find_children("*",kind,true,false):node.stop()
		await create_timer(.25).timeout
	g.queue_free()
	await process_frame
	print("Stride35 failures ",failed)
	quit(int(failed>0))
