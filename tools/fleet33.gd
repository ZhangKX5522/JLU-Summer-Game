extends SceneTree
## --headless --fixed-fps 60 drives on the district collision meshes.
## A windowed run records close views of the same rig and loaded rack.
const Session=preload("res://after/session.gd")
const Ride=preload("res://after/ride.gd")
const OUT="res://../qa/v33/fleet/"
const DT=1./60.
const CART_ROUTE=[Vector2(-325.,854.),Vector2(-311.,849.),Vector2(-245.,836.),Vector2(-237.,834.)]
const BIKE_ROUTE=[Vector2(-325.,852.3),Vector2(-312.,847.5),Vector2(-247.,834.5),Vector2(-237.,832.5)]
var g
var fleet
var s:=Session.new()
var bad:=0
var graphic:=DisplayServer.get_name()!="headless"

func _initialize():
	if "--check" not in OS.get_cmdline_user_args():
		quit(2)
		return
	run.call_deferred()

func check(ok:bool,why:String):
	if not ok:
		bad+=1
		push_error(why)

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
	fleet=g.trip.fleet
	s.attach(g,"")
	g.waiting_for_intro=false
	await physics_frame
	g.travel_to(s.d.outside,s.d.heading)
	g.climate.hour=15.
	g.climate.apply(0.,true)
	g.hud.hide()

func release():
	s.detach()
	if graphic:
		for kind in ["AudioStreamPlayer","AudioStreamPlayer3D"]:
			for voice in g.find_children("*",kind,true,false):voice.stop()
		await create_timer(.24).timeout
	g.queue_free()
	await process_frame

func view(id:String,relative:Vector3,target:Vector3):
	if not graphic:return
	var vehicle=fleet.all[id.get_slice("_",0)]
	g.cam.look_at_from_position(vehicle.visual.to_global(relative),vehicle.visual.to_global(target))
	for i in 5:await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_jpg(OUT+id+".jpg",.96)

func mount(id:String,sign_loan:=true):
	var stop=fleet.all[id]
	g.travel_to(Vector2(stop.onto().x,-stop.onto().z),stop.heading())
	g.settle=0.
	g.update_near()
	check(fleet.nearby()==id,"discover "+id+" "+str(g.avatar.position))
	check(g.avatar.collision_mask==11,"NPC collision before boarding")
	if s.loads(id)>0:
		s.d.box="hand"
		check(not g.trip.can_load(),"no speaker on a full rack")
		if stop.kind=="cart":
			s.d.dispatch.items[0]="source"
			check(g.trip.can_load(),"one case and speaker")
			g.trip.load_box()
			s.d.box="bike"
			check(fleet.capacity(id)==1 and g.trip.can_unload(),"speaker takes one cargo slot")
			g.trip.unload_box()
			s.d.dispatch.items[0]=id
		s.d.box="owner"
	if fleet.records[id].loan=="free":
		g.interact()
		check(g.mode=="walk","no accidental unregistered loan")
	s.context()
	if sign_loan:
		s.act("fleet_sign")
		s.context()
	s.act("fleet_board")
	for i in 300:
		if g.mode=="ride":break
		await physics_frame
		g._physics_process(DT)
	check(g.mode=="ride" and g.selected==stop and g.avatar.collision_mask==27,"mount "+id)
	check(fleet.records[id].loan==("signed" if sign_loan else "taken"),"registration")
	print("Board ",id," ",g.avatar.position," kind ",g.mode)
	g.look_delay=0.
	g.follow(2.)

func dismount():
	g.interact()
	for i in 340:
		await physics_frame
		g._physics_process(DT)
		if g.mode=="walk":break
	check(g.mode=="walk" and g.avatar.collision_mask==11 and not g.selected,"dismount")

func drive(id:String):
	var meter:=0.
	var elapsed:=0.
	for point in (CART_ROUTE if id.begins_with("cart") else BIKE_ROUTE):
		for tick in 1600:
			await physics_frame
			var p:Vector3=g.avatar.position
			var to:Vector2=point-Vector2(p.x,-p.z)
			if to.length()<1.35:break
			var turn:=angle_difference(g.heading,atan2(-to.x,to.y))
			g.ride(Vector2(clampf(-turn*3.5,-1.,1.),-1.),DT)
			g.trip.step(DT)
			s.traffic.step(DT)
			elapsed+=DT
			meter+=p.distance_to(g.avatar.position)
			if tick==1599:
				check(false,"blocked approaching "+str(point)+" near "+str(g.avatar.position))
				return
		print("via ",g.avatar.position)
	check(fleet.records[id].energy<100.,"battery")
	check(fleet.records[id].damage==0.,"damage-free route")
	print("Drive ",id," ",meter,"m  ",elapsed,"s  ",fleet.status())

func collision(cart:String):
	await mount(cart)
	if g.mode!="ride":return
	var r:Dictionary=fleet.records[cart]
	var wall:=StaticBody3D.new()
	var fixture:=CollisionShape3D.new()
	fixture.shape=BoxShape3D.new()
	fixture.shape.size=Vector3(.5,1.4,.3)
	wall.collision_layer=8
	wall.add_child(fixture)
	g.add_child(wall)
	# An obstacle in the right headlight path must also stop the chassis.
	# It is clear of both the pedestrian capsule and the rear tyre.
	wall.transform=g.avatar.transform.translated_local(Vector3(.665,.76,-5.5))
	var origin:Vector3=g.avatar.position
	for i in 280:
		await physics_frame
		g.ride(Vector2.UP,DT)
		if r.damage>0.:break
	var hit:Vector3=g.avatar.position
	check(r.damage>0. and g.speed==0. and hit.distance_to(origin)<4.15,"front corner stopped on layer 8")
	wall.queue_free()
	for i in 90:
		await physics_frame
		g.ride(Vector2.DOWN,DT)
	check(g.speed<0. and hit.distance_to(g.avatar.position)>1.,"reverse")
	print("Impact ",origin.distance_to(hit),"m, damage ",r.damage,"%, reverse ",hit.distance_to(g.avatar.position),"m")
	await dismount()
	g.settle=0.
	g.update_near()
	check(fleet.nearby()==cart,"park in reach")
	var cash:int=s.d.cash
	s.context()
	s.act("fleet_restore")
	check(s.d.cash<cash and r.damage==0. and r.energy==100.,"paid service")
	r.energy=0.
	r.damage=100.
	s.d.cash=0
	s.context()
	s.act("fleet_restore")
	check(s.d.cash==0 and r.damage<95. and r.energy>0.,"emergency service")
	s.context()
	s.act("fleet_return")
	check(fleet.all[cart].rack.origin.is_equal_approx(fleet.position_of(cart)),"return frees road")

func run():
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(OUT))
	s.start(false,true)
	await boot()
	for id in fleet.all:
		var stop=fleet.all[id]
		check(fleet._permitted(stop.pos(),stop.visual.basis,stop.kind=="cart"),"legal parking "+id)
	var cart:="cart-rixin"
	var bike:="assist-rixin"
	var truck=fleet.all[cart]
	s.d.dispatch.started=s.absolute_time()
	s.d.dispatch.items=[cart,cart]
	g.trip.step(DT)
	check(fleet.capacity(cart)==2 and fleet.capacity(bike)==1,"two types of racks")
	await mount(cart)
	if g.mode!="ride":quit(1);return
	await view(cart+"_front",Vector3(-3.2,1.72,-3.65),Vector3(0,.88,0))
	await view(cart+"_rear",Vector3(-2.75,1.87,3.55),Vector3(0,.89,0))
	await view(cart+"_driver",Vector3(-2.05,1.52,-.47),Vector3(-.25,1.06,-.26))
	if graphic:
		g.climate.hour=21.5
		g.climate.apply(0.,true)
		fleet.drive(Vector2.ZERO,DT,true)
		check(fleet._lights[cart].beam.visible,"night headlamps")
		await view(cart+"_night",Vector3(2.7,2.55,4.3),Vector3(0,.5,-1.15))
		g.climate.hour=15.
		g.climate.apply(0.,true)
	else:await drive(cart)
	await dismount()
	var at:Vector3=truck.pos()
	if not graphic:
		check(s.save(),"save")
		await release()
		s=Session.new()
		check(s.restore(),"reload")
		await boot()
		check(fleet.position_of(cart).distance_to(at)<.09 and s.loads(cart)==2,"relocated shipment")
		check(fleet.records[cart].energy<100. and fleet.records[cart].loan=="signed","restore vehicle state")
	s.d.dispatch.items=[bike,"source"]
	g.trip.step(DT)
	await mount(bike,false)
	if g.mode!="ride":quit(1);return
	await view(bike+"_frame",Vector3(1.87,1.34,2.12),Vector3(0,.92,.03))
	if not graphic:await drive(bike)
	await dismount()
	g.settle=0.
	g.update_near()
	s.context()
	s.act("fleet_sign")
	check(fleet.records[bike].loan=="signed" and not s.d.alert.claims.has("unauthorized"),"resolve unauthorized")
	fleet.act("fleet_return")
	check(fleet.records[bike].loan=="signed","block return with cargo")
	s.d.dispatch.items=["source","source"]
	s.d.dispatch.started=-1.
	fleet.act("fleet_return")
	check(fleet.records[bike].loan=="free","empty return")
	if not graphic:await collision(cart)
	await release()
	print("Fleet failures ",bad)
	quit(int(bad>0))
