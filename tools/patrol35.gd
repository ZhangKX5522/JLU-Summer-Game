extends SceneTree
## Controlled travel through the real campus, physics queries, scene loads
## and save slot. Use -- --check. No progress goes into the player's slot.
const Session=preload("res://after/session.gd")
const Patrol=preload("res://after/patrol.gd")
const Original=["rixin","rixin_cycle","shenzi","shenzi_cycle","east","west","north_east",
	"north_west","gate_cycle","hupan","hupan_cycle"]
const OUT="res://../qa/v35/patrol/"
var g
var s=Session.new()
var patrol
var bad:=0
var checked:=0
var headless:=DisplayServer.get_name()=="headless"

func _initialize():
	if not "--check" in OS.get_cmdline_user_args():quit(2)
	else:run.call_deferred()

func check(ok:bool,desc:String):
	print("CHECK ",desc," ",ok)
	checked+=1
	if not ok:
		push_error(desc)
		bad+=1

func tick(seconds:float):
	for i in roundi(seconds*60):
		s.advance(s.RATE/60.)
		patrol.step(1./60.)

func view(tag:String,eye:Vector3,target:Vector3):
	if headless:return
	g.cam.look_at_from_position(eye,target)
	g.cam.reset_physics_interpolation()
	g.trees.update_view(eye)
	patrol.step(0.)
	s.panel.step(0.)
	for frame in 5:await RenderingServer.frame_post_draw
	check(root.get_texture().get_image().save_jpg(OUT+tag+".jpg",.96)==OK,"image "+tag)

func campus(where:Vector2):
	g=load("res://campus.tscn").instantiate()
	g.waiting_for_intro=true
	g.session=s
	root.add_child(g)
	while not g.ready_to_play:await physics_frame
	g.set_physics_process(false)
	g.climate.set_process(false)
	g.trip=preload("res://after/ride.gd").new()
	g.trip.setup(g)
	g.travel_to(where,-PI*.5)
	s.attach(g,"")
	g.climate.apply(0.,true)
	patrol=s.patrol
	s.panel.show()
	g.waiting_for_intro=false
	await physics_frame

func place(p:Vector3):
	g.travel_to(Vector2(p.x,-p.z),0.)
	g.avatar.position=patrol.units.floor_at(p)
	g.update_pose(.1)
	if s.community:s.community.step(0.)
	patrol.step(0.)

func migrate():
	var a:Dictionary=patrol.a
	s.incident("collision",g.avatar.position,2)
	var old:Dictionary=s.d.duplicate(true)
	old.erase("community")
	for id in old.alert.staff.keys():
		if not id in Original:old.alert.staff.erase(id)
	check(old.alert.staff.size()==11 and old.alert.level==2,"3.3 active subset")
	var prior:=Session.new()
	prior.slot.path=s.slot.path
	check(s.slot.write(old) and prior.restore() and prior.d.alert==old.alert,"3.3 restore")
	var replacement=Patrol.new()
	replacement.s=prior
	replacement.world=g
	g.add_child(replacement)
	check(replacement.a.staff.size()==a.staff.size() and replacement.a.staff.rixin==a.staff.rixin,"expand in place")
	check(replacement.level()==2 and replacement.a.last==a.last,"old response kept")
	replacement.free()
	s.resolve("collision")
	for key in ["alert","traffic","dispatch"]:old.erase(key)
	old.loan="paid"
	old.box="hand"
	old.deposit=30
	old.due=1170.
	check(s.slot.write(old) and prior.restore() and prior.d.alert.is_empty() and prior.d.deposit==30,"3.2 old loan")

func districts():
	for id in ["desk_northwest","desk_east","desk_north","desk_southwest","desk_yan","qinghu",
			"desk_beiyuan","desk_nanyuan","desk_wenyuan","cuiwen","dingxin","desk_central","law","third"]:
		var unit:Dictionary=patrol.a.staff[id]
		var front:=Vector3.FORWARD.rotated(Vector3.UP,unit.face)
		var foot:Vector3=unit.pos+front*3.6
		place(foot)
		s.incident("collision",g.avatar.position,2)
		tick(.7)
		check(patrol.level()==2 and unit.assigned and unit.pos.distance_to(unit.home)>.15,id)
		if id in ["desk_east","desk_wenyuan","qinghu","desk_central"]:
			var mid:Vector3=foot-front*1.4
			await view(id,mid+front.rotated(Vector3.UP,PI*.5)*5.5+Vector3.UP*1.75,mid+Vector3.UP)
		s.resolve("collision")
		tick(.6)
		check(patrol.units._models.size()<15,"local rigs "+id)

func relay():
	var route:=[Vector2(-202,563),Vector2(-183,559.8),Vector2(-143,559),Vector2(15,558),Vector2(90,561)]
	var bike=g.trip.fleet.all["assist-lisiguang"]
	place(Vector3(-202,0,-563))
	bike.active(false)
	g.selected=bike
	g.begin("ride")
	g.set_wheels(true)
	s.incident("collision",g.avatar.position,3)
	var staff:={}
	var furthest:=0.
	var travelled:=0.
	var previous:={}
	for id in patrol.a.staff:previous[id]=patrol.a.staff[id].pos
	for leg in range(1,route.size()):
		var a:Vector2=route[leg-1]
		var b:Vector2=route[leg]
		var n:=ceili(a.distance_to(b)*30./8.6)
		travelled+=a.distance_to(b)
		for i in n:
			var q:=a.lerp(b,float(i)/n)
			g.avatar.position=patrol.units.floor_at(Vector3(q.x,0,-q.y))
			g.cam.position=g.avatar.position+Vector3.UP*2.
			s.advance(s.RATE/30.)
			patrol.step(1./30.)
			for id in patrol.units.moving:
				var unit:Dictionary=patrol.a.staff[id]
				furthest=maxf(furthest,unit.pos.distance_to(previous[id]))
				previous[id]=unit.pos
				if unit.assigned:staff[id]=true
	print("RELAY ",travelled," m ",staff.keys()," max step ",furthest," final ",patrol.status())
	check(patrol.level()==3 and staff.size()>=3,"multi-district relay")
	check(furthest<.28,"no teleport")
	check(s.save() and Patrol.valid(patrol.a),"save moving officers")
	g.set_wheels(false)
	g.resume_walk()
	s.resolve("collision")

func device():
	var booth=s.community
	var a:Dictionary=patrol.a
	for id in booth.points.size():
		if booth.People[id].kind!="tape":continue
		var stand:Vector3=booth.points[id]
		var basis:Basis=booth.Book.side(id)
		place(stand+basis*Vector3(0,0,1.5))
		s.context()
		s.act("life_take")
		check(a.witness=="contact_"+str(id) and a.claims.has("equipment"),"station report "+str(id))
		if id==2:
			await view("radio",stand+basis*Vector3(3.,1.84,4.4),stand+Vector3.UP*1.1)
			tick(3.9)
			check(patrol.level()==2 and Patrol.valid(a),"unregistered escalation")
			s.incident("unauthorized",g.avatar.position)
			s.context()
			s.act("patrol_register")
			check("车辆" in s.message and "录音机" in s.message,"show both unresolved loans")
		else:
			s.context()
			s.act("life_register")
			check(not a.claims.has("equipment") and not booth.d.taken and booth.d.job==id,"regularize "+str(id))
		s.context()
		s.act("life_giveback")
		check(not a.claims.has("equipment") and booth.d.job==-1,"return equipment "+str(id))
		if id==2:
			check(a.claims.has("unauthorized"),"independent vehicle claim")
			s.resolve("unauthorized")

func silence(scene):
	if headless:return
	for kind in ["AudioStreamPlayer","AudioStreamPlayer3D"]:
		for player in scene.find_children("*",kind,true,false):player.stop()
	await create_timer(.3).timeout

func door():
	place(Vector3(-89.3,0,-223.9))
	s.incident("collision",g.avatar.position,2)
	s.depart("dingxin")
	check(patrol.a.door=="dingxin","door identified")
	var last:Vector3=patrol.a.last
	await silence(g)
	s.detach()
	g.free()
	await process_frame
	var w=load("res://interiors/room.tscn").instantiate()
	var prefs=preload("res://ui/preferences.gd").new()
	prefs.values[4]=0
	w.prepare({"title":"鼎新图书馆","hour":18.,"weather":0,"season":1,"ev":0.,"hud":true},prefs)
	root.add_child(w)
	await physics_frame
	s.attach(w,"dingxin")
	patrol=s.patrol
	tick(1.25)
	check(patrol.a.phase=="door" and patrol.a.last==last and patrol.positions().is_empty(),"indoor sight blocked")
	check(s.save() and s.restore(),"indoor reload")
	s.depart("")
	await silence(w)
	s.detach()
	w.free()
	await process_frame
	await campus(Vector2(-89.3,223.9))
	tick(.5)
	check(patrol.level()==2 and patrol.a.phase in ["chase","stop"],"resumed outside")

func run():
	s.slot.path=ProjectSettings.globalize_path(OUT+"saves/")
	s.start(false)
	await campus(Vector2(-330.2,861.))
	print("STAFF ",patrol.a.staff.size()," serialized ",var_to_bytes(patrol.a).size())
	for id in patrol.a.staff:
		var unit:Dictionary=patrol.a.staff[id]
		check(g.trees.tree_clear(unit.pos,.66),"no tree "+id)
	var now:=Time.get_ticks_usec()
	for i in 600:patrol.step(1./60.)
	print("TIME average idle us ",(Time.get_ticks_usec()-now)/600.)
	migrate()
	await districts()
	await device()
	relay()
	await door()
	await silence(g)
	s.detach()
	g.free()
	await process_frame
	print("Patrol35 checks ",checked," failures ",bad)
	quit(int(bad>0))
