extends SceneTree
## One unbroken campaign run. Boot at the selected chapter's spawn once.
## Follow surveyed waypoints with physical steering, motion and interactions.
const Session=preload("res://after/session.gd")
const Ride=preload("res://after/ride.gd")
const CART="cart-rixin"
const DT=1./60.
const DRIVE=[Vector2(-325,854),Vector2(-311,849),Vector2(-246,836),Vector2(-240,836.1),Vector2(-236,839)]
const PATH=[Vector2(-225,826),Vector2(-232,815),Vector2(-241,802),Vector2(-248,792.6),Vector2(-251,791)]
var g
var s:=Session.new()
var walked:=0.
var driven:=0.
var failed:=false

func _initialize():
	if not "--check" in OS.get_cmdline_user_args() or DisplayServer.get_name()!="headless":
		quit(2)
		return
	run.call_deferred()

func check(ok:bool,what:String):
	if not ok and not failed:
		failed=true
		push_error(what+" at "+str(here())+" "+str(g.mode)+" "+str(s.actions))
		quit(1)

func here()->Vector2:
	return Vector2(g.avatar.position.x,-g.avatar.position.z)

func boot():
	s.slot.path=ProjectSettings.globalize_path("res://../qa/v33/circuit/%d/"%OS.get_process_id())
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
	await physics_frame
	check(g.travel_to(s.d.outside,s.d.heading)<.1,"spawn")
	g.waiting_for_intro=false
	s.attach(g,"")
	for i in 20:
		await physics_frame
		g._physics_process(DT)
	print("Start ",here())

func action(id:String):
	s.context()
	check(s.actions.any(func(a):return a.id==id),id)
	s.act(id)
	print("%.2fs  "%s.supply.elapsed(),id," ",here()," ",s.d.dispatch.items)
	await physics_frame
	g._physics_process(DT)

func advance():
	g.clock+=DT
	g.settle=maxf(0.,g.settle-DT)
	g.update_pose(DT)
	g.update_near()
	s.tick(DT)
	g.follow(DT)
	g.extras.update_local(DT,g.avatar.position,g.town)

func walk(dest:Vector2):
	check(g.mode=="walk","walk")
	var stopped:=0
	for i in 1800:
		await physics_frame
		var from:=here()
		var offset:=dest-from
		if offset.length()<.13:return
		var dir:=Vector3(offset.x,0.,-offset.y).normalized()
		g.walk(dir*minf(1.78,offset.length()*8.),DT)
		advance()
		var step:=from.distance_to(here())
		walked+=step
		stopped=stopped+1 if step<.001 else 0
		if stopped>60:break
	check(false,"walk blocked toward "+str(dest))

func transition(mode:String):
	for i in 480:
		if g.mode==mode:return
		await physics_frame
		g._physics_process(DT)
	check(false,"transition to "+mode)

func drive():
	await transition("ride")
	check(g.selected==g.trip.fleet.all[CART],"correct cart")
	for target in DRIVE:
		var stuck:=0
		for i in 1200:
			await physics_frame
			var from:=here()
			var delta:Vector2=target-from
			if delta.length()<1.35:break
			var turn:=angle_difference(g.heading,atan2(-delta.x,delta.y))
			var power:=-1.
			if target.x>=-246. and delta.length()<12. and g.speed>2.8:power=1.
			g.ride(Vector2(clampf(-turn*3.5,-1.,1.),power),DT)
			advance()
			var step:=from.distance_to(here())
			driven+=step
			stuck=stuck+1 if step<.001 else 0
			check(i<1199 and stuck<80,"drive blocked toward "+str(target)+" "+s.message)
		print("Via ",here()," ",g.trip.fleet.status())
	g.interact()
	await transition("walk")
	print("Parked ",g.trip.fleet.position_of(CART)," rider ",here())

func run():
	await boot()
	var before:int=s.d.cash
	await walk(Vector2(-334.1,862.7))
	await action("supply_take0")
	await walk(Vector2(-332.7,860.85))
	await action("supply_load")
	await action("fleet_sign")
	await action("fleet_board")
	await drive()
	await walk(Vector2(-235.6,841.5))
	await action("supply_take1")
	var cart:Vector3=g.trip.fleet.position_of(CART)
	var dock:=Vector2(cart.x+1.85,-cart.z+.4)
	await walk(dock)
	await action("supply_load")
	check(s.loads(CART)==2 and g.trip.fleet.records[CART].loan=="signed","two aboard")
	for part in 2:
		await action("supply_get"+str(part))
		for point in PATH:await walk(point)
		await action("supply_deliver")
		if part==0:
			check(s.d.cash==before,"no early reward")
			for i in range(PATH.size()-2,-1,-1):await walk(PATH[i])
			await walk(dock)
	var d:Dictionary=s.d.dispatch
	check(d.finished and d.runs==1 and d.gate==0 and d.reward==35 and s.d.cash==before+d.reward,"delivery")
	var vehicle:Dictionary=g.trip.fleet.records[CART]
	check(vehicle.damage==0. and vehicle.energy<100. and s.alert_level()==0,"safe arrival")
	check(s.save(),"save")
	var another:=Session.new()
	another.slot.path=s.slot.path
	check(another.restore() and another.d.dispatch.finished and another.loads(CART)==0 and another.d.cash==s.d.cash,"read receipt")
	print("Manual movement: walk %.2f m, drive %.2f m, elapsed %.2f s, reward %d, cash %d, alerts %d, damage %.1f%%"%[walked,driven,d.last,d.reward,s.d.cash,s.alert_level(),vehicle.damage])
	s.detach()
	g.queue_free()
	await process_frame
	print("Circuit failures ",int(failed))
	quit(int(failed))
