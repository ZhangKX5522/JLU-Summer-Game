extends SceneTree
## Run --headless --fixed-fps 60 for a physics ride and save/restore.
## Run in a window for real shutter, occlusion, journal and map checks.
const Session=preload("res://after/session.gd")
const Ride=preload("res://after/ride.gd")
const OUT="res://../qa/v32/transport/"
var g
var s:=Session.new()
var failures:=0
var headless:=DisplayServer.get_name()=="headless"

func _initialize():
	if not "--check" in OS.get_cmdline_user_args():
		quit(2)
		return
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(OUT))
	run.call_deferred()

func check(ok:bool,label:String):
	if not ok:
		push_error(label)
		failures+=1

func boot():
	g=load("res://campus.tscn").instantiate()
	g.session=s
	g.waiting_for_intro=true
	root.add_child(g)
	while not g.ready_to_play:await physics_frame
	g.set_physics_process(false)
	g.climate.set_process(false)
	g.trip=Ride.new()
	g.trip.setup(g)
	await physics_frame
	g.travel_to(s.d.outside,s.d.heading)
	g.waiting_for_intro=false
	s.attach(g,"")
	s.panel.show()
	s.sync_clock()
	g.climate.apply(0.,true)
	g.settle=0.
	var ids:={}
	for bike in g.street.all:
		if not bike.is_bike:continue
		check(bike.bike_id!="" and not ids.has(bike.bike_id),"rack ID")
		ids[bike.bike_id]=true
	check(ids.has("hupan-ride"),"missing start bike")

func release():
	s.detach()
	if not headless:
		for kind in ["AudioStreamPlayer","AudioStreamPlayer3D"]:
			for player in g.find_children("*",kind,true,false):player.stop()
		await create_timer(.28).timeout
	g.queue_free()
	await process_frame

func snap(tag:String):
	if headless:return
	for i in 5:await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_jpg(OUT+tag+".jpg",.96)

func test_pin():
	var a=g.atlas
	var start=g.avatar.position
	a.show_chart()
	a.choose(46)
	await snap("map")
	a.confirm()
	check(s.d.destination=="清湖题名石" and g.avatar.position==start,"mark rather than warp")
	g.flight.toggle(g)
	var lens=g.cam.position
	a.show_chart()
	a.choose(6)
	a.confirm()
	check(g.cam.position==lens and g.avatar.position==start and s.d.target==s.Chapter.location("敬信楼"),"drone pin")
	g.flight.toggle(g)

func load_crate():
	g.travel_to(Vector2(-90.,899.),-1.515)
	g.settle=0.
	g.update_near()
	s.Chapter.borrow(s,false)
	s.context()
	s.act("load")
	check(s.d.box=="bike" and s.d.ride.get("basket")=="hupan-ride","load in basket")
	if not g.trip.carrier:return
	var bike=g.trip.carrier
	var at:Vector3=bike.visual.global_transform*Vector3(0,.791,-.641)
	check(g.trip.cargo_pos().distance_to(at)<.001,"basket height")
	s.stage.step(0.)
	s.panel.step(0.)
	await snap("start")
	if not headless:
		g.cam.look_at_from_position(at+Vector3(.73,.6,1.),at+Vector3.UP*.125)
		g.hud.hide()
		await snap("basket")
		g.hud.show()
		g.follow(2.)

func test_run():
	var bike=g.trip.carrier
	check(not g.plan_path(bike).is_empty(),"rideable")
	var target=s.d.target
	g.interact()
	for i in 540:
		if g.mode=="ride":break
		await physics_frame
		g._physics_process(1./60.)
	check(g.mode=="ride" and g.trip.loaded(),"mount")
	if g.mode!="ride":return
	var last=0
	var distance:=0.
	for i in 5400:
		await physics_frame
		var p:Vector3=g.avatar.position
		var next:int=g.trip._next
		var aim:Vector2=Ride.COURSE[next]-Vector2(p.x,-p.z)
		var turn:=angle_difference(g.heading,atan2(-aim.x,aim.y))
		var steer:=clampf(-turn*4.,-1.,1.)
		g.ride(Vector2(steer,-1.),1./60.)
		distance+=p.distance_to(g.avatar.position)
		g.trip.step(1./60.)
		if last!=g.trip._next:
			print("RIDE ",last," ",g.avatar.position,"  time ",g.trip._elapsed)
			last=g.trip._next
			if last==0:break
	print("RIDE travelled ",distance," m, end ",g.avatar.position)
	check(s.d.ride.has("best") and s.d.race=="" and s.d.target==target,"finish and restore pin")
	g.stopping=true
	for i in 240:
		await physics_frame
		g._physics_process(1./60.)
		if g.mode=="walk":break
	check(g.mode=="walk","dismount")
	var at:Vector3=g.trip.cargo_pos()
	check(s.save(),"parking save")
	await release()
	s=Session.new()
	check(s.restore(),"parking restore")
	await boot()
	check(g.trip.cargo_pos().distance_to(at)<.1,"single relocated basket")
	s.context()
	s.act("unload")
	check(s.d.box=="hand" and not g.trip.carrier,"recover cargo")
	check(s.d.ride.has("best"),"record survives reload")

func test_photo():
	var p=g.photo
	var eye:=Vector3(70.28,1.55,-786.64)
	var stone:=Vector3(69.49,1.05,-781.35)
	var angles:=Basis.looking_at(stone-eye).get_euler()
	g.travel_to(Vector2(70.5,785.55),angles.y)
	p.enter()
	var pose=p.snapshot()
	pose.merge({"x":eye.x,"y":eye.y,"z":eye.z,"yaw":angles.y,"pitch":angles.x,
		"focal":26.,"season":3,"hour":3.,"weather":2},true)
	p.recall(pose)
	p.drag=0
	p._adjust(30.)
	p.drag=-1
	check(g.climate.hour==18. and g.climate.season==1 and g.climate.weather==0,"camera cannot change weather or time")
	await snap("assignment")
	var cover:=MeshInstance3D.new()
	var box:=BoxMesh.new()
	box.size=Vector3(4.,4.,.3)
	cover.mesh=box
	g.add_child(cover)
	cover.position=eye.lerp(stone,.5)
	await p.capture()
	check(s.d.photo==0 and not g.folio.journal.pages.has(2),"occluded shot")
	cover.queue_free()
	await process_frame
	await p.capture()
	check(s.d.photo==1 and g.folio.journal.pages.has(2),"real photo credit")
	check(s.d.ride.get("shot")==p.last_photo.get_file(),"record filename")
	check(g.memories.book_path.begins_with(s.directory) and p.last_photo.begins_with(s.directory) and g.folio.journal.path.begins_with(s.directory),"private album")
	await snap("receipt")
	p.leave()

func run():
	s.start(false)
	await boot()
	await test_pin()
	await load_crate()
	if headless and g.trip.carrier:await test_run()
	elif not headless:await test_photo()
	await release()
	print("Ride checks. Failures ",failures)
	quit(int(failures>0))
