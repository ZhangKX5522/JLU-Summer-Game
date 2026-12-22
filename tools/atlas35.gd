extends SceneTree
## Run a real map with --fixed-fps 60 -s "$PWD/tools/atlas35.gd" -- --check.
const OUT="res://../qa/v35/atlas/"
const Session=preload("res://after/session.gd")
const Ride=preload("res://after/ride.gd")
const Book=preload("res://after/contacts.gd")
var g
var a
var s:=Session.new()
var failures:=0
var headless:=DisplayServer.get_name()=="headless"

func _initialize():
	if not "--check" in OS.get_cmdline_user_args():
		quit(2)
		return
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(OUT))
	run.call_deferred()

func check(ok:bool,why:String):
	if not ok:
		push_error(why)
		failures+=1

func press(key:Key):
	for down in [true,false]:
		var event:=InputEventKey.new()
		event.keycode=key
		event.physical_keycode=key
		event.pressed=down
		root.push_input(event,true)

func click(pos:Vector2):
	for down in [true,false]:
		var event:=InputEventMouseButton.new()
		event.button_index=MOUSE_BUTTON_LEFT
		event.position=(pos-a.FRAME.size*.5)*a.factor()+a.size*.5
		event.pressed=down
		root.push_input(event,true)

func snap(tag:String):
	if headless:return
	for i in 3:await RenderingServer.frame_post_draw
	for i in a.texts:
		check(a.hit(a.texts[i].get_center())==i,"hit label "+str(i))
		for j in a.texts:
			if i!=j:check(not a.texts[i].intersects(a.texts[j]),"label overlap")
	print(tag," points ",a.places.size()," labels ",a.texts.size())
	root.get_texture().get_image().save_jpg(OUT+tag+".jpg",.95)

func coverage():
	# Survey the initial service layout using the map's actual arrival points.
	# Distances are straight lines. Halls, fences and water lengthen walks.
	var points={"contacts":[],"fleet":[],"posts":[],"traffic":[]}
	for row in Book.PEOPLE:points.contacts.append(row.at)
	for p in g.trip.fleet.RACKS.values():points.fleet.append(Vector2(p.x,-p.z))
	for u in s.d.alert.staff.values():points.posts.append(Vector2(u.home.x,-u.home.z))
	var seen:={}
	for rider in s.traffic.riders:
		if seen.has(rider.path):continue
		seen[rider.path]=true
		for metre in ceili(rider.length):points.traffic.append(rider.path.sample_baked(metre))
	check(seen.size()==42,"campus traffic lines")
	for key in points:
		var far:=0.
		var label:String
		for landmark in a.NAMES:
			var arrival:=Vector2(landmark[1],landmark[2])
			var nearest:=INF
			for target in points[key]:nearest=minf(nearest,arrival.distance_squared_to(target))
			if nearest>far:
				far=nearest
				label=landmark[0]
		print("COVER ",a.NAMES.size()," ",key," farthest ",label," ",snappedf(sqrt(far),.1)," m")
		check(far<250.*250.,"campus coverage "+key)

func run():
	s.start(false,false,true)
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
	g.settle=0.
	a=g.atlas
	coverage()
	press(KEY_M)
	check(a.visible and a.activity and a.places.size()==Book.PEOPLE.size(),"community default")
	var start:Vector3=g.avatar.position
	await snap("jobs")
	press(KEY_DOWN)
	check(a.pick==0 and a.spot==Book.PEOPLE[0].at,"nearest stall")
	await snap("task")
	press(KEY_ENTER)
	check(not a.visible and s.d.target==Book.PEOPLE[0].at and s.d.destination==Book.tag(0) and g.avatar.position==start,"mark from keyboard")
	press(KEY_M)
	press(KEY_TAB)
	check(a.activity and a.group==1 and a.places.size()==Book.STORE.size(),"market filter")
	await snap("market")
	if not headless and not a.texts.is_empty():
		var i:int=a.texts.keys().back()
		var shop:Vector2=a.label(i)
		click(a.texts[i].get_center())
		check(a.pick==i and a.spot==shop,"click shop label")
		click(a.GO.get_center())
		check(not a.visible and s.d.target==shop,"confirm shop")
		press(KEY_M)
	click(a.group_tab(2).get_center())
	var assists:int=a.places.size()
	press(KEY_DOWN)
	check(a.group==2 and a.chosen,"assisted cycle selection")
	await snap("cycles")
	press(KEY_TAB)
	check(a.places.size()+assists==g.trip.fleet.all.size(),"all vehicle records")
	press(KEY_DOWN)
	var id:String=g.trip.fleet.nearest("cart")
	var parked:Vector3=g.trip.fleet.position_of(id)
	check(a.spot==Vector2(parked.x,-parked.z),"actual parked vehicle")
	await snap("cart")
	press(KEY_ENTER)
	check(not a.visible and s.d.target==Vector2(parked.x,-parked.z) and g.avatar.position==start,"vehicle route")
	# Re-open after a vehicle leaves its station. The map must update the
	# destination, loan description and charge, never following a stale rack.
	var vehicle=g.trip.fleet.all[id]
	var moved:=Vector3(12.,0.,-112.)
	vehicle.visual.position=moved
	vehicle.active(true)
	g.trip.fleet.records[id].energy=13.
	press(KEY_M)
	click(a.group_tab(3).get_center())
	press(KEY_DOWN)
	check(a.spot==Vector2(12,112) and a.cards[a.pick].badge=="13%" and "已离开" in a.cards[a.pick].hint,"relocated vehicle")
	await snap("relocated")
	press(KEY_ENTER)
	check(s.d.target==Vector2(12,112),"relocated marker")
	vehicle.visual.position=parked
	vehicle.active(true)
	press(KEY_M)
	press(KEY_C)
	check(not a.activity and a.places.size()==a.NAMES.size(),"back to landmarks")
	click(a.group_tab(a.INDOORS).get_center())
	check(a.group==a.INDOORS and a.places.size()==a.Doors.SITES.size(),"door filter")
	await snap("indoors")
	click(a.SWITCH.get_center())
	check(a.activity and a.group==0 and not a.chosen,"button switch")
	for i in Book.PEOPLE.size():
		press(KEY_DOWN)
		check(a.pick==i and a.spot==a.cards[i].at,"keyboard point "+str(i))
		if not headless:
			await RenderingServer.frame_post_draw
			check(a.markers[i].has_area() and a.hit(a.markers[i].get_center())==i and a.texts.has(i),"visible selected label "+str(i))
	press(KEY_HOME)
	check(a.scale_map<1. and a.chosen,"overview keeps selection")
	press(KEY_ESCAPE)
	s.d.race="00.00"
	press(KEY_M)
	check(not a.activity,"race priority")
	press(KEY_C)
	press(KEY_DOWN)
	press(KEY_ENTER)
	check(a.visible and not a.warning.is_empty(),"race navigation lock")
	press(KEY_ESCAPE)
	s.d.race=""
	s.d.dispatch.focus=true
	g.travel_to(Vector2(-321,863),0.)
	press(KEY_M)
	check(not a.activity and a.scale_map>2.,"delivery priority")
	await snap("supply")
	if not headless:check(a.supplies.size()==6,"supply markers")
	press(KEY_ESCAPE)
	s.detach()
	g.session=null
	press(KEY_M)
	press(KEY_C)
	check(a.visible and not a.activity and a.places.size()==a.NAMES.size(),"roaming unchanged")
	press(KEY_ESCAPE)
	if not headless:
		for kind in ["AudioStreamPlayer","AudioStreamPlayer3D"]:
			for player in g.find_children("*",kind,true,false):player.stop()
		await create_timer(.32).timeout
	g.queue_free()
	await process_frame
	print("Atlas failures ",failures)
	quit(int(failures>0))
