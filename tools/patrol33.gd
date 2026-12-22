extends SceneTree
## Real campus, vehicles, observers and colliders. Only the test player's
## position and clock are driven here. Run with -- --check.
const Session=preload("res://after/session.gd")
const Patrol=preload("res://after/patrol.gd")
const OUT="res://../qa/v33/patrol/"
var g
var s=Session.new()
var patrol
var bad:=0
var headless:=DisplayServer.get_name()=="headless"

func _initialize():
	if not "--check" in OS.get_cmdline_user_args():
		quit(2)
		return
	run.call_deferred()

func check(ok:bool,desc:String):
	print("PATROL ",desc," ",ok)
	if not ok:
		push_error(desc)
		bad+=1

func tick(seconds:float):
	for i in roundi(seconds*60):
		s.advance(s.RATE/60.)
		patrol.step(1./60.)

func view(tag:String,eye:Vector3,target:Vector3):
	print(tag," ",patrol.status()," at ",patrol.a.last," by ",patrol.a.witness)
	if headless:return
	g.cam.look_at_from_position(eye,target)
	patrol.step(0.)
	s.panel.step(0.)
	for frame in 5:await RenderingServer.frame_post_draw
	check(root.get_texture().get_image().save_jpg(OUT+tag+".jpg",.96)==OK,"image "+tag)

func run():
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(OUT))
	s.start(false,true)
	g=load("res://campus.tscn").instantiate()
	g.waiting_for_intro=true
	g.session=s
	root.add_child(g)
	while not g.ready_to_play:await physics_frame
	g.set_physics_process(false)
	g.climate.set_process(false)
	g.trip=preload("res://after/ride.gd").new()
	g.trip.setup(g)
	g.travel_to(Vector2(-334.2,858.),-PI*.5)
	s.attach(g,"")
	g.climate.apply(0.,true)
	patrol=s.patrol
	s.panel.show()
	g.waiting_for_intro=false
	await physics_frame
	var a:Dictionary=patrol.a
	for id in a.staff:
		var unit:Dictionary=a.staff[id]
		var axis:=Vector3.FORWARD.rotated(Vector3.UP,unit.face)
		var clear:bool=patrol.units.clear(unit.pos,unit.bike)
		if unit.bike:
			clear=clear and patrol.units.clear(unit.pos+axis*.62,true) and patrol.units.clear(unit.pos-axis*.62,true)
		print(id," ",unit.pos," ",g.town.surface(unit.pos)," ",patrol.units.Roads.kind(g.town,unit.pos))
		check(clear,"station "+id)
	for id in g.trip.fleet.all:
		var stop=g.trip.fleet.all[id]
		stop.active(false)
		print(id," report source ",patrol._witness(stop.pos()))
		check(patrol._witness(stop.pos())!="","rack "+id)
		stop.active(true)
	s.incident("collision",Vector3(-940,0,-210),2)
	check(patrol.level()==0,"unseen")
	var cart=g.trip.fleet.all["cart-rixin"]
	cart.active(false)
	g.selected=cart
	g.avatar.position=cart.pos()
	g.heading=cart.heading()
	g.begin("ride")
	g.set_wheels(true)
	g.update_pose(1./60.)
	g.trip.fleet.boarded(cart)
	check(patrol.level()==1 and a.claims.has("unauthorized"),"warning")
	await view("01-warning",Vector3(-334,2.1,-853),Vector3(-330,1.32,-859))
	var bike:Dictionary=a.staff.rixin_cycle
	var origin:Vector3=bike.pos
	tick(4.1)
	check(patrol.level()==2 and bike.assigned,"reported and dispatched")
	tick(.65)
	print("bike moved ",bike.pos.distance_to(origin)," now ",bike.pos," face ",bike.face)
	check(bike.pos.distance_to(origin)>1.,"rider moved")
	await view("02-chase",bike.pos+Vector3(3.,1.84,2.2),bike.pos+Vector3.UP*1.05)
	s.incident("collision",g.avatar.position,2)
	s.incident("collision",g.avatar.position,2)
	check(patrol.level()==3 and a.log.size()==2,"escalation and debounce")
	check(a.staff.values().filter(func(unit):return unit.assigned).size()==2,"two officers")
	tick(2.7)
	check(g.stopping,"intercept")
	await view("03-stop",Vector3(-335,2.11,-852.1),Vector3(-331.4,1.17,-859))
	patrol.depart("shenzi")
	check(a.phase=="door" and a.door=="shenzi","door remembers sighting")
	g.set_wheels(false)
	g.resume_walk()
	check(Patrol.valid(a) and s.save(),"save active")
	var saved:=Session.new()
	saved.slot.path=s.slot.path
	check(saved.restore() and saved.d.alert==a,"typed resume")
	var broken:Dictionary=s.d.duplicate(true)
	broken.alert.staff.rixin.pos=Vector3(INF,0,0)
	check(not Patrol.valid(broken.alert),"reject invalid position")
	broken.alert.staff.rixin.pos=Vector3(1e6,0,0)
	check(not Patrol.valid(broken.alert),"reject out-of-bounds position")
	broken.alert.staff.rixin.pos=Vector3.ZERO
	broken.alert.level=4
	check(not Patrol.valid(broken.alert),"reject unknown level")
	broken.alert.level=3
	broken.alert.staff.rixin.speed="brisk"
	check(not Patrol.valid(broken.alert),"reject non-numeric speed")
	check(s.slot.write(broken) and saved.restore() and saved.d.alert==a,"recover good patrol backup")
	broken=s.d.duplicate(true)
	broken.alert.log[0].site=[]
	check(not Patrol.valid(broken.alert),"reject invalid witness")
	var last:Vector3=a.last
	g.avatar.position=Vector3(-102,0,-901)
	tick(.4)
	check(a.phase=="search" and a.last==last,"lost sight")
	# The cart is now parked at the last sighting. Step into the open
	# beside it, outside the opaque vehicle collision hull.
	g.avatar.position=last+Vector3(-3.,0,2.5)
	tick(.4)
	check(a.phase in ["stop","chase"] and a.lost<.1,"reacquired")
	g.avatar.position=Vector3(-512,0,-779)
	tick(6.3)
	check(patrol.level()==2,"regional stand-down")
	tick(9.)
	check(patrol.level()==0 and a.claims.has("unauthorized") and a.claims.has("collision"),"cold with debt")
	g.avatar.position=Vector3(-234,0,-842)
	patrol.context()
	s.act("patrol_register")
	check(not a.claims.has("collision") and a.claims.has("unauthorized"),"separate claims")
	s.resolve("unauthorized")
	check(a.claims.is_empty(),"returned")
	s.incident("traffic",g.avatar.position)
	check(patrol.level()==1,"pedestrian warning")
	tick(5.6)
	check(patrol.level()==0,"warning expires")
	s.incident("collision",g.avatar.position,2)
	tick(6.)
	check(patrol.level()==0 and a.counter==2,"stopped for registration")
	s.incident("collision",g.avatar.position,2)
	g.avatar.position=Vector3(-512,0,-779)
	tick(8.2)
	check(a.phase=="cool","stand-down")
	g.avatar.position=Vector3(-234,0,-842)
	s.incident("traffic",g.avatar.position)
	check(a.phase=="warn" and a.age==0. and a.claims.has("collision"),"new event during stand-down")
	s.context()
	s.act("patrol_register")
	check(patrol.level()==0 and a.claims.is_empty(),"voluntary statement")
	await finish_audio(g)
	s.detach()
	g.free()
	await process_frame
	await speaker()
	print("Patrol failures ",bad)
	quit(int(bad>0))

func finish_audio(scene):
	if headless:return
	for kind in ["AudioStreamPlayer","AudioStreamPlayer3D"]:
		for player in scene.find_children("*",kind,true,false):player.stop()
	await create_timer(.30).timeout

func speaker():
	s.start(false)
	var w=load("res://interiors/room.tscn").instantiate()
	var prefs=preload("res://ui/preferences.gd").new()
	prefs.values[4]=0
	w.prepare({"title":"湖畔餐厅","hour":18.,"weather":0,"season":1,"ev":0.,"hud":true},prefs)
	root.add_child(w)
	await physics_frame
	w.avatar.position=Vector3(7,0,7.55)
	s.detach()
	s.attach(w,"hupan")
	s.context()
	s.act("take")
	check(s.d.chase=="call" and s.patrol.level()==1,"owner sees speaker")
	var legacy:Dictionary=s.d.duplicate(true)
	for new_key in ["alert","dispatch","traffic"]:legacy.erase(new_key)
	legacy.inside="湖畔餐厅"
	check(s.slot.write(legacy),"3.2 fixture")
	var resume:=Session.new()
	resume.slot.path=s.slot.path
	check(resume.restore() and resume.d.alert.is_empty() and resume.d.npc==s.d.npc and
		resume.d.loan=="taken" and resume.d.chase=="call","3.2 private chase")
	legacy.npc={}
	legacy.chase=""
	legacy.loan="paid"
	legacy.cash=20
	legacy.deposit=30
	legacy.due=1170.
	check(s.slot.write(legacy) and resume.restore() and resume.d.loan=="paid" and
		resume.d.deposit==30 and resume.d.box=="hand","3.2 paid loan")
	for i in 130:
		s.stage.step(1./60.)
		s.patrol.step(1./60.)
	check(s.d.caught and s.patrol.level()==0 and s.d.loan=="taken","private catch")
	s.context()
	s.act("return")
	check(s.d.loan=="" and s.patrol.a.claims.is_empty(),"speaker settled")
	s.d=legacy
	s.d.npc={"site":"hupan","pos":Vector3(7.12,0,9.)}
	s.stage._restore_owner()
	s.stage.step(.1)
	check(s.d.npc.has("face") and s.d.npc.has("day") and s.d.loan=="paid","partial pose")
	s.d.npc.pos=Vector3(0,0,NAN)
	s.stage._restore_owner()
	s.stage.step(.1)
	check(s.d.npc.is_empty() and s.d.loan=="paid","bad pose, good loan")
	await finish_audio(w)
	s.detach()
	w.free()
