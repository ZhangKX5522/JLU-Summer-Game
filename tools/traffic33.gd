extends SceneTree
## Headless physics checks and optional Metal captures, isolated from user saves.
## godot --path game --fixed-fps 60 -s "$PWD/tools/traffic33.gd" -- --check
const OUT="res://../qa/v33/traffic/"
const Traffic=preload("res://after/traffic.gd")
const Patrol=preload("res://after/patrol.gd")
const Ride=preload("res://after/ride.gd")
const Session=preload("res://after/session.gd")
var g
var s:=Session.new()
var failed:=0
var traffic:Traffic
var active:Traffic.Courier
var headless:=DisplayServer.get_name()=="headless"

func _initialize():
	if not "--check" in OS.get_cmdline_user_args():
		quit(2)
		return
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(OUT))
	run.call_deferred()

func check(ok:bool,title:String):
	if not ok:
		failed+=1
		push_error(title)

func point(q:Vector2)->Vector3:
	var p:=Vector3(q.x,0,-q.y)
	p.y=g.town.level(p)
	return p

func snap(tag:String,front:float,side:float):
	if headless:return
	var p:=active.pos
	g.cam.look_at_from_position(point(p+active.axis*front+active.axis.orthogonal()*side)+Vector3.UP*1.24,point(p)+Vector3.UP*.9)
	for i in 5:await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_jpg(OUT+tag+".jpg",.95)

func attach():
	traffic=Traffic.new()
	traffic.world=g
	traffic.s=s
	s.traffic=traffic
	g.add_child(traffic)
	active=traffic.riders[0]

func recovery():
	# Preserve the save envelope to exercise malformed fields independently
	# of the separate truncated-file/backup checks in check_after32.
	var reports:int=s.d.alert.log.size()
	for corrupt in [{"stamp":INF,"metres":{"wrong":1}},{"stamp":"bad","metres":[NAN,INF,-7.,1.e200,false]},
			{"stamp":-1.e280,"metres":[1000000.0]},{"stamp":NAN,"metres":[null,Vector3.ZERO]}]:
		traffic.free()
		s.d.traffic=corrupt
		var restored:=Session.new()
		check(s.slot.write(s.d) and restored.restore(),"load bounded campaign with damaged traffic")
		s.d.traffic=restored.d.traffic
		attach()
		for r in traffic.riders:
			check(r.pos.is_finite() and r.offset>=0. and r.offset<r.length,"valid rebuilt lane")
		check(s.d.alert.log.size()==reports,"restoring traffic must not create an incident")
	print("recovered 4 malformed traffic records without new incidents")

func conditions():
	g.mode="walk"
	g.avatar.position=point(Vector2(-244,835))
	s.d.day=1
	var start:=Time.get_ticks_usec()
	var speeds:=[]
	for c in [[1080.,false,"clear"],[1125.,true,"wet"],[1250.,false,"dark"]]:
		traffic.free()
		s.d.traffic={}
		s.d.minute=c[0]
		s.d.rain=c[1]
		g.climate.hour=c[0]/60.
		g.climate.weather=int(s.wet())
		g.climate.apply(0.,true)
		attach()
		for i in 60:traffic.step(1./60.)
		speeds.append(active.speed)
		check(active.view.headlight.visible==(c[2]!="clear"),"headlamp "+c[2])
		if c[2]!="clear":await snap(c[2],3.25,2.55)
	check(speeds[0]>speeds[2] and speeds[2]>speeds[1],"weather-dependent speed")
	print("clear / rain / night m/s ",speeds)
	if headless:print("Headless elapsed including three traffic rebuilds, 180 steps: ",(Time.get_ticks_usec()-start)*.001," ms")

func run():
	s.start(false)
	g=load("res://campus.tscn").instantiate()
	g.waiting_for_intro=true
	g.session=s
	root.add_child(g)
	while not g.ready_to_play:await physics_frame
	g.set_physics_process(false)
	g.climate.set_process(false)
	g.hud.visible=false
	g.trip=Ride.new()
	g.trip.setup(g)
	await physics_frame
	g.travel_to(Vector2(-244,835),0.)
	g.climate.hour=17.
	g.climate.apply(0.,true)
	g.hero.hide()
	attach()
	await physics_frame
	print("couriers ",traffic.riders.size()," nearby ",traffic._near.size()," first ",active.pos," heading ",active.axis)
	check(active.view and active.view.actor.visible,"Shenzi rider")
	check(traffic.road(point(active.pos))=="road","road")
	check(traffic.road(point(Vector2(-336,861)))=="plaza","parking")
	check(traffic.road(point(Vector2(-226,822)))=="walk","gate footpath")
	check(traffic.road(point(Vector2(-274,820)))=="blocked","unsealed ground")
	var player:=point(active.sample(6.))
	g.avatar.position=player
	check(traffic.witness(player),"visible approaching rider")
	check(not traffic.witness(point(active.sample(-5.))),"rider cannot see behind")
	var wall:=StaticBody3D.new()
	var block:=CollisionShape3D.new()
	block.shape=BoxShape3D.new()
	block.shape.size=Vector3(.15,3.,2.)
	wall.add_child(block)
	wall.position=point(active.sample(3.))+Vector3.UP*1.5
	g.add_child(wall)
	await physics_frame
	check(not traffic.witness(player),"no report through wall")
	wall.queue_free()
	await physics_frame
	await snap("front",3.6,2.9)
	var start:=active.pos
	for i in 175:traffic.step(1./60.)
	var distance:=point(active.pos).distance_to(player)
	print("yield displacement ",start.distance_to(active.pos)," clearance ",distance," speed ",active.speed)
	check(distance>1.48 and distance<2.4 and active.speed<.1,"brake before hitting player")
	await snap("yield",-3.,-2.8)
	g.avatar.position=point(active.pos+active.axis.orthogonal()*5.)
	for i in 120:traffic.step(1./60.)
	check(active.speed>2.4,"resume once clear")
	var meters:=active.offset
	traffic.free()
	attach()
	check(absf(active.offset-meters)<.001,"restore distance")
	await physics_frame
	# Drive the normal bike into the oncoming rider. Assert a physical
	# contact and an attributed incident, not just a distance threshold.
	s.patrol=Patrol.new()
	s.patrol.world=g
	s.patrol.s=s
	g.add_child(s.patrol)
	g.avatar.position=point(active.sample(9.))
	g.heading=atan2(active.axis.x,-active.axis.y)
	g.selected=g.street.intro_bike
	g.selected.active(false)
	g.begin("ride")
	g.speed=7.
	g.set_wheels(true)
	await physics_frame
	for i in 100:
		g.ride(Vector2(0,-1),1./60.)
		traffic.step(1./60.)
		if not s.d.alert.log.is_empty() and g.speed<.6:break
		await physics_frame
	print("impact speed ",g.speed," alerts ",s.d.alert.log)
	check(s.d.alert.cases.has("traffic"),"courier hit produces single report")
	check(s.d.alert.log.size()==1 and g.speed<.6,"single collision with a solid rider")
	var before:=active.offset
	s.advance(10.)
	traffic.step(0.)
	check(absf(active.offset-fposmod(before+100.*active.pace,active.length))<.01,"catch up after time jump")
	s.d.rain=true
	check(absf(traffic._route_clock(1200.)-traffic._route_clock(1115.)-.75*(25.+.83*60.))<.001,"rain across nightfall")
	check(absf(traffic._route_clock(2880.)-traffic._route_clock(1440.)-780.-660.*.83)<.001,"full dry day")
	s.d.rain=false
	recovery()
	await conditions()
	g.queue_free()
	await process_frame
	print("Traffic checks complete, failures ",failed)
	quit(int(failed>0))
