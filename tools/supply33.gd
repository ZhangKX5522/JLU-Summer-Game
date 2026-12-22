extends SceneTree
## --check [--view=ID]. Uses an isolated slot, real campus colliders,
## prompts and phone. Warps between fixtures only, not within a pickup.
const Session=preload("res://after/session.gd")
const Ride=preload("res://after/ride.gd")
const Task=preload("res://after/supply.gd")
const CART="cart-rixin"
const OUT="res://../qa/v33/rounds/"
var g
var s:=Session.new()
var failures:=0
var headless:=DisplayServer.get_name()=="headless"
var filter:=""

func _initialize():
	var args:=OS.get_cmdline_user_args()
	if not "--check" in args:
		quit(2)
		return
	for arg in args:
		if arg.begins_with("--view="):filter=arg.get_slice("=",1)
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(OUT))
	run.call_deferred()

func expect(ok:bool,label:String):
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
	expect(g.travel_to(s.d.outside,s.d.heading)>=0.,"restore outside")
	g.pitch=s.d.pitch
	g.waiting_for_intro=false
	s.attach(g,"")
	s.panel.show()
	s.sync_clock()
	g.climate.apply(0.,true)
	g.settle=0.
	g.follow(2.)
	g.update_near()
	s.tick(.016)
	await physics_frame

func release():
	s.detach()
	for kind in ["AudioStreamPlayer","AudioStreamPlayer3D"]:
		for node in g.find_children("*",kind,true,false):node.stop()
	if not headless:await create_timer(.22).timeout
	g.queue_free()
	await process_frame

func snap(id:String):
	if headless or not id.begins_with(filter):return
	g.extras.update_local(.08,g.cam.position,g.town)
	s.panel.step(0.)
	g.hud.queue_redraw()
	for i in 8:await RenderingServer.frame_post_draw
	var photo:=root.get_texture().get_image()
	expect(photo.save_jpg(OUT+id+".jpg",.95)==OK,id)
	print(id," at ",g.avatar.position," actions ",s.actions)

func key(k:Key):
	var event:=InputEventKey.new()
	event.keycode=k
	event.pressed=true
	expect(s.panel.handle(event),"input "+str(k))

func action(id:String):
	s.context()
	for i in s.actions.size():
		if s.panel.selected==id:
			key(KEY_E)
			s.act(id) # replay of a stale input must be harmless
			g.update_pose(.016)
			s.tick(.016)
			return
		key(KEY_F)
	expect(false,id+" absent at "+str(g.avatar.position)+" "+str(s.actions))

func stand(i:int):
	var spot:Vector3=s.supply.points[i]
	var st=s.supply.stands[i]
	if not st:
		g.travel_to(Vector2(spot.x+2.,-spot.z),0.)
		s.supply.step(.016)
		st=s.supply.stands[i]
		await physics_frame
	var to:Vector3=st.transform*Vector3(.42,0,1.89)
	var angle:float=atan2(to.x-spot.x,to.z-spot.z)
	expect(g.travel_to(Vector2(to.x,-to.z),angle)>=0.,"stand "+str(i))
	g.settle=0.
	g.update_near()
	g.follow(2.)
	g.update_pose(.016)
	s.tick(.016)
	await physics_frame
	print("Desk ",i," offset ",g.avatar.position.distance_to(to)," ground ",spot.y," avatar ",g.avatar.position.y)

func vehicle(id:=CART):
	var stop=g.trip.fleet.all[id]
	var at:Vector3=stop.onto()
	expect(g.travel_to(Vector2(at.x,-at.z),stop.heading())>=0.,"parking")
	g.settle=0.
	g.update_near()
	g.follow(2.)
	g.update_pose(.016)
	s.tick(.016)
	expect(g.trip.fleet.nearby()==id,"near "+id)

func run():
	s.start(true)
	var legacy:Dictionary=s.d.duplicate(true)
	for k in ["alert","dispatch","traffic"]:legacy.erase(k)
	expect(s.slot.write(legacy),"write 3.2")
	s=Session.new()
	expect(s.restore() and s.d.rain and s.d.dispatch==Task.initial() and s.d.album==legacy.album,"3.2 migration")
	var broken:Dictionary=s.d.duplicate(true)
	broken.dispatch.items=["hand","hand"]
	expect(s.slot.write(broken) and s.restore() and not s.carrying(),"invalid primary backup")
	s.start(false,true)
	await boot()
	for i in 4:
		var drop:Vector2=Task.Roads.DROP[i]
		var at:=Vector3(drop.x,0.,-drop.y)
		at.y=g.town.level(at)
		expect(g.trip.fleet._permitted(at,Basis.IDENTITY,true) and g.clear_segment(at,at+Vector3.RIGHT*.2),"legal gate stop "+str(i))
	await snap("01-spawn")
	key(KEY_TAB)
	expect(s.panel.opened and s.panel.dispatch,"phone")
	await snap("01-phone")
	key(KEY_Q)
	expect(not s.panel.dispatch,"film page")
	key(KEY_Q)
	key(KEY_ENTER)
	key(KEY_TAB)
	expect(s.d.target==Task.RIXIN,"phone directions")
	s.act("dispatch_film")
	expect(not s.d.dispatch.focus and s.d.destination=="湖畔餐厅","follow active screening task")
	s.act("dispatch_focus")
	await stand(0)
	action("supply_take0")
	expect(s.carrying(),"carrying")
	expect(s.d.destination=="器材车","point to free cargo slot")
	await snap("02-relay")
	vehicle()
	action("supply_load")
	action("fleet_sign")
	expect(s.loads(CART)==1 and not s.carrying(),"first loaded")
	expect(s.save(),"save loaded cart")
	await release()
	s=Session.new()
	expect(s.restore() and s.loads(CART)==1,"restore item")
	await boot()
	await stand(1)
	await snap("03-water")
	action("supply_take1")
	expect(s.supply.parcel_kind==1,"water parcel")
	vehicle()
	action("supply_load")
	expect(s.loads(CART)==2 and s.d.target==Task.GATES[0],"full cart")
	expect(s.panel.selected=="fleet_board","drive after loading")
	await snap("03-full")
	g.atlas.show_chart()
	await snap("03-map")
	if not headless and "03-map".begins_with(filter):
		expect(g.atlas.supplies.size()==6,"map markers")
	if not headless and "03-map".begins_with(filter) and g.atlas.supplies.has(Task.GATES[0]):
		var click:=InputEventMouseButton.new()
		click.button_index=MOUSE_BUTTON_LEFT
		click.position=(g.atlas.supplies[Task.GATES[0]].get_center()-g.atlas.FRAME.size*.5)*g.atlas.factor()+g.atlas.size*.5
		g.atlas.drag=true
		g.atlas.moved=false
		g.atlas._input(click)
		expect(g.atlas.chosen and g.atlas.spot==Task.GATES[0],"map hit")
		g.atlas.confirm()
	else:g.atlas.dismiss()
	action("supply_get0")
	s.advance(5.)
	await stand(2)
	await snap("04-sw")
	var cash:int=s.d.cash
	action("supply_deliver")
	s.act("dispatch_gate")
	expect(s.d.dispatch.gate==0 and s.d.cash==cash and s.d.destination=="器材车","lock gate, route to cart")
	vehicle()
	action("supply_get1")
	s.advance(3.2)
	await stand(2)
	action("supply_deliver")
	expect(s.d.cash==cash+35 and s.d.dispatch.runs==1 and s.d.dispatch.finished,"one reward")
	key(KEY_TAB)
	await snap("04-receipt")
	key(KEY_TAB)
	action("supply_next")
	for i in [1,2,3]:
		await stand(1)
		action("supply_take1")
		s.advance(6.)
		await stand(i+2)
		expect(s.d.target==Task.GATES[i],"walk away from suggested vehicle")
		await snap("05-gate"+str(i))
		action("supply_deliver")
		await stand(0)
		action("supply_take0")
		s.advance(18.5)
		await stand(i+2)
		action("supply_deliver")
		expect(s.d.dispatch.best.has(Task.NAMES[i]) and s.d.dispatch.reward==(25 if i==1 else 35),"gate "+str(i))
		action("supply_next")
	expect(s.d.dispatch.runs==4 and s.d.cash==cash+130,"four receipts")
	await stand(0)
	action("supply_take0")
	vehicle("assist-rixin")
	action("supply_load")
	await stand(1)
	action("supply_take1")
	vehicle("assist-rixin")
	expect(not s.actions.any(func(a):return a.id=="supply_load" or a.id=="fleet_board"),"capacity and hands")
	key(KEY_TAB)
	for i in 6:key(KEY_DOWN)
	key(KEY_ENTER)
	expect(s.carrying(),"ask before cancel")
	key(KEY_ENTER)
	key(KEY_TAB)
	expect(not s.carrying() and s.loads("assist-rixin")==0 and s.d.cash==cash+130,"cancel without payout")
	s.d.rain=true
	s.d.minute=1130.
	s.sync_clock()
	g.climate.wetness=1.
	g.climate.apply(0.,true)
	await stand(1)
	await snap("09-rain")
	await release()
	print("Supply failures ",failures)
	quit(int(failures>0))
