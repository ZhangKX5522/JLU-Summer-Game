extends SceneTree
## Real campaign geometry, parked vehicles and driver rigs, no user saves.
## godot --path game --fixed-fps 60 -s "$PWD/tools/traffic35.gd" -- --check
const OUT="res://../qa/v35/traffic/"
const Traffic=preload("res://after/traffic.gd")
const Ride=preload("res://after/ride.gd")
const Session=preload("res://after/session.gd")
var g
var s:=Session.new()
var failed:=0
var traffic:Traffic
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

func snap(r:Traffic.Courier,tag:String,front:float,side:float):
	if headless:return
	var p:=r.pos
	g.cam.look_at_from_position(point(p+r.axis*front+r.axis.orthogonal()*side)+Vector3.UP*1.44,point(p)+Vector3.UP*.96)
	for i in 6:await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_jpg(OUT+tag+".jpg",.95)

func attach():
	traffic=Traffic.new()
	traffic.world=g
	traffic.s=s
	s.traffic=traffic
	g.add_child(traffic)

func crossing():
	# Two arrivals one second out from the same crossing. The van takes
	# priority on the tie; then the first clear gap releases the cyclist.
	var a:=Traffic.Courier.new()
	var b:=Traffic.Courier.new()
	a.pos=Vector2(-4,0)
	a.plate=50
	b.pos=Vector2(0,-4)
	b.axis=Vector2.DOWN
	b.index=1
	a.speed=4.
	b.speed=4.
	check(traffic._crossing(a,b,4.)==4. and traffic._crossing(b,a,4.)<2.,"anticipate crossing")
	a.pos=Vector2.ZERO
	b.pos=Vector2(0,-3)
	check(traffic._crossing(b,a,4.)==0.,"hold for occupied junction")
	a.pos=Vector2(2.8,0)
	check(traffic._crossing(b,a,4.)==4.,"clear junction")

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
	g.climate.hour=17.
	g.climate.apply(0.,true)
	g.hero.hide()
	# Upgrade a 3.3 roster without dropping the first five lines.
	s.d.traffic={"metres":[],"stamp":s.absolute_time()}
	for i in 23:s.d.traffic.metres.append(i*4.+1.)
	attach()
	crossing()
	for i in 23:check(traffic.riders[i].offset==i*4.+1.,"legacy rider %d"%i)
	var start:=23
	var carts:=0
	var rigs:=0
	var samples:Array[int]=[]
	var lines:=Traffic.Campus.lines()
	for line in lines:
		var r:=traffic.riders[start]
		start+=line[1]
		r.locate()
		g.travel_to(r.sample(9.),0.)
		traffic.step(0.)
		await physics_frame
		check(r.view and r.view.actor.visible and r.view.body.collision_layer==16,"solid "+line[3])
		check(traffic.witness(point(r.sample(5.))),"witness "+line[3])
		if r.plate:carts+=1
		var resident:=0
		for other in traffic.riders:
			if other.view:resident+=1
		rigs=maxi(rigs,resident)
		var at:=r.offset
		for i in 24:
			var begin:=Time.get_ticks_usec()
			traffic.step(1./60.)
			samples.append(Time.get_ticks_usec()-begin)
		check(r.offset>at and traffic.road(point(r.pos))=="road","movement "+line[3])
		if line[3]=="鼎新楼":
			var far:=r.pos+Vector2(100.,100.)
			var clear:=traffic._yield_speed(r,far,false)
			var arriving=Traffic.Courier.new()
			arriving.pos=r.pos+r.axis
			arriving.axis=r.axis
			traffic._near.append(arriving)
			check(clear>0. and traffic._yield_speed(r,far,false)==clear,"no phantom queue before spawn")
			traffic._near.pop_back()
			await snap(r,"front",3.88,-3.13)
			await snap(r,"service",-3.43,2.61)
			for i in 200:traffic.step(1./60.)
			var clearance:=r.pos.distance_to(traffic.survey(g.avatar.position))
			print("braking at ",clearance,"m, speed ",r.speed)
			check(r.speed<.1 and clearance>2.1 and clearance<3.2,"van yield")
			g.avatar.position=point(r.pos+r.axis.orthogonal()*5.)
			for i in 120:traffic.step(1./60.)
			check(r.speed>2.4,"resume after crossing")
		if line[3]=="中心图书馆":await snap(r,"library",-3.6,-3.1)
		if line[3]=="晏湖":await snap(r,"lake",3.6,-2.5)
		if line[3]=="西北门":await snap(r,"meal",-2.5,-2.1)
		if line[3]=="西环路":await snap(r,"press",-2.2,2.1)
		if line[3]=="基础园":await snap(r,"garden",-2.56,-2.4)
	check(start==traffic.riders.size(),"all lines exercised")
	check(rigs<24,"only nearby vehicles have bodies")
	samples.sort()
	print("new lines ",lines.size(),", total roster ",start,", service carts ",carts,", max resident ",rigs,", local step p95 ",samples[floori(samples.size()*.95)],"us")
	var before:Array=s.d.traffic.metres.duplicate()
	traffic.free()
	attach()
	check(before==s.d.traffic.metres,"save/rebuild all distances")
	s.d.minute=1320.
	traffic.step(0.)
	var late:=traffic.riders[23]
	late.locate()
	g.travel_to(late.sample(9.),0.)
	traffic.step(0.)
	check(not late.view,"closed daytime service")
	var night:=traffic.riders[24]
	night.locate()
	g.travel_to(night.sample(9.),0.)
	traffic.step(0.)
	check(night.view and night.view.actor.visible and night.view.headlight.visible,"night service with lights")
	check(s.d.alert.get("log",[]).is_empty(),"no phantom incidents")
	if not headless:
		for kind in ["AudioStreamPlayer","AudioStreamPlayer3D"]:
			for player in g.find_children("*",kind,true,false):player.stop()
		await create_timer(.35).timeout
	g.queue_free()
	await process_frame
	print("Traffic expansion failures ",failed)
	quit(int(failed>0))
