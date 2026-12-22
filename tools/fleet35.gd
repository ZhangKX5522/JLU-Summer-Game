extends SceneTree
## Each fixture starts by the boarding step. No position resets while driving.
## A graphical run captures the new livery and mixed cargo at multiple bays.
const Session=preload("res://after/session.gd")
const Ride=preload("res://after/ride.gd")
const DT=1./60.
const OUT="res://../qa/v35/fleet/"
const ROUTES={
	"cart-dingxin":[Vector2(-138,227),Vector2(-141,233),Vector2(-140,288),Vector2(-140,313)],
	"cart-jichu":[Vector2(-340,287),Vector2(-335,286),Vector2(-291,286),Vector2(-262,286),Vector2(-184,286)],
	"assist-jingxin":[Vector2(108,798),Vector2(104,796),Vector2(55,801),Vector2(11,812)],
	"assist-lab":[Vector2(-875,732),Vector2(-868,733),Vector2(-836,727.45),Vector2(-744,713)],
	"assist-yan":[Vector2(-1313,1120),Vector2(-1250,1078),Vector2(-1181,1034)]}
const SHOTS=["cart-east","cart-jichu","assist-jingxin","cart-central"]

var s:=Session.new()
var g
var fleet
var failed:=0
var mounted:=0
var peak:=0
var graphic:=DisplayServer.get_name()!="headless"

func _initialize():
	if "--check" not in OS.get_cmdline_user_args():quit(2)
	else:run.call_deferred()

func check(ok:bool,why:String):
	if ok:return
	failed+=1
	push_error("CHECK "+why+" "+str(g.avatar.position)+" "+s.message)

func boot():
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
	g.trip=Ride.new()
	g.trip.setup(g)
	fleet=g.trip.fleet
	await physics_frame
	s.attach(g,"")
	g.waiting_for_intro=false
	g.hud.hide()

func measure():
	peak=maxi(peak,fleet.crates.size())
	check(fleet._lights.size()==fleet.crates.size(),"retained lamp")

func board(id:String):
	var stop=fleet.all[id]
	var step:Vector3=stop.onto()
	var offset:float=g.travel_to(Vector2(step.x,-step.z),stop.heading())
	check(offset>=0. and offset<.35,"blocked seat "+id)
	for i in 15:
		await physics_frame
		g._physics_process(DT)
	check(fleet.nearest(stop.kind)==id and fleet.nearby()==id,"reachable "+id)
	check(fleet._permitted(stop.pos(),stop.visual.basis,stop.kind=="cart"),"wheel "+id)
	check(fleet.crates.has(id),"streamed "+id)
	measure()
	s.context()
	s.act("fleet_sign")
	s.context()
	s.act("fleet_board")
	for i in 210:
		await physics_frame
		g._physics_process(DT)
		if g.mode=="ride":break
	check(g.mode=="ride" and g.selected==stop,"mount "+id)
	if g.mode=="ride":mounted+=1
	g.follow(1.)
	print("BOARD ",id," ",fleet.station(id)," active ",fleet.crates.size()," ",g.mode," camera ",snapped(g.cam.position.distance_to(stop.pos()),.01))

func park(id:String):
	if g.mode!="ride":return
	g.interact()
	for i in 320:
		await physics_frame
		g._physics_process(DT)
		if g.mode=="walk":break
	check(g.mode=="walk" and g.avatar.collision_mask==11,"park "+id)

func route(id:String):
	if g.mode!="ride":return
	var r:Dictionary=fleet.records[id]
	var elapsed:=0.
	var start:float=r.metres
	for point in ROUTES[id]:
		var stuck:=0
		for i in 1800:
			await physics_frame
			var p:Vector3=g.avatar.position
			var delta:Vector2=point-Vector2(p.x,-p.z)
			if delta.length()<1.15:break
			var turn:=angle_difference(g.heading,atan2(-delta.x,delta.y))
			var power:=1. if absf(turn)>.29 and g.speed>2.6 else -1.
			g.ride(Vector2(clampf(-turn*4.,-1.,1.),power),DT)
			g.update_pose(DT)
			g.follow(DT)
			s.tick(DT)
			elapsed+=DT
			stuck=stuck+1 if p.distance_to(g.avatar.position)<.001 else 0
			if i==1799 or stuck>80:
				check(false,id+" route toward "+str(point))
				return
	check(r.damage==0. and r.energy<100.,"wear "+id)
	print("RIDE ",id," %.2f m %.2f s "%[r.metres-start,elapsed],fleet.status())

func parcel(id:String):
	var d:Dictionary=s.d.community
	d.carrier=id
	d.job=1 if id!="" else -1
	d.step="ship" if id!="" else ""

func mixed(id:String):
	parcel(id)
	s.d.dispatch.started=s.absolute_time()
	s.d.dispatch.items=["source",id]
	fleet.step(DT)
	var cases:Array=fleet.crates[id]
	check(cases[0].visible and cases[1].visible and cases[0].mesh==fleet._box_meshes[1] and cases[1].mesh==fleet._box_meshes[2],"water and parcel")
	s.d.dispatch.items=[id,"source"]
	fleet.step(DT)
	check(cases[0].mesh==fleet._box_meshes[0] and cases[1].mesh==fleet._box_meshes[2],"baton and parcel")
	s.d.dispatch.items=["source","source"]
	s.d.dispatch.started=-1.
	fleet.step(DT)
	check(cases[0].mesh==fleet._box_meshes[2] and not cases[1].visible,"remaining parcel")

func snap(id:String):
	var stop=fleet.all[id]
	var model:Node3D=stop.visual
	if stop.kind=="cart":
		mixed(id)
		s.d.dispatch.items=[id,"source"]
		s.d.dispatch.started=s.absolute_time()
	else:parcel(id)
	fleet.step(DT)
	g.climate.hour=21. if id=="cart-central" else 16.3
	g.climate.apply(0.,true)
	fleet.drive(Vector2.ZERO,DT,true)
	var look:=Vector3(-3.05,1.86,3.21) if stop.kind=="cart" else Vector3(2.03,1.55,2.43)
	if id=="cart-jichu":look=Vector3(-3.1,1.79,-3.8)
	g.cam.look_at_from_position(model.to_global(look),model.to_global(Vector3(0,.96,0)))
	for i in 5:await RenderingServer.frame_post_draw
	check(root.get_texture().get_image().save_jpg(OUT+id+".jpg",.96)==OK,"image "+id)
	parcel("")
	s.d.dispatch.items=["source","source"]
	s.d.dispatch.started=-1.

func service(id:String):
	for i in 34:
		await physics_frame
		g._physics_process(DT)
	var r:Dictionary=fleet.records[id]
	var home:Vector3=fleet.all[id].rack.origin
	r.energy=4.
	parcel(id)
	s.context()
	s.act("fleet_tow")
	check(s.loads(id)==1 and fleet.position_of(id).distance_to(home)<.1,"recovery kept parcel")
	parcel("")
	var at:Vector3=fleet.all[id].onto()
	g.travel_to(Vector2(at.x,-at.z),fleet.all[id].heading())
	for i in 22:
		await physics_frame
		g._physics_process(DT)
	s.context()
	s.act("fleet_return")
	check(r.loan=="free" and r.plugged>=0.,"charging at bay")
	s.advance(12.)
	fleet.step(2.1)
	check(r.energy>=14. and r.energy<16.,"campaign clock charging")
	check(s.save(),"service save")
	var read:=Session.new()
	read.slot.path=s.slot.path
	check(read.restore() and read.d.ride.fleet[id].energy==r.energy,"service persistence")
	print("SERVICE ",fleet.station(id)," energy ",r.energy," odometer ",r.metres)

func run():
	await boot()
	for id in fleet.all:
		if graphic and id not in SHOTS:continue
		if "--routes" in OS.get_cmdline_user_args() and id not in ROUTES:continue
		await board(id)
		if graphic:await snap(id)
		elif id in ROUTES:await route(id)
		elif id=="cart-east":
			mixed(id)
			parcel("")
		await park(id)
		if not graphic and id=="assist-lab":await service(id)
	check(peak<=8,"retained rigs")
	print("Fleet35 complete ",mounted," mounted, peak ",peak," / ",fleet.all.size()," rigs, failures ",failed)
	s.detach()
	if graphic:
		for kind in ["AudioStreamPlayer","AudioStreamPlayer3D"]:
			for node in g.find_children("*",kind,true,false):node.stop()
		await create_timer(.25).timeout
	g.queue_free()
	await process_frame
	quit(int(failed>0))
