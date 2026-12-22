extends SceneTree
## --headless --fixed-fps 60 -- --check. Start at the Hupan window on
## the forecast or the first rain. Scene loads are excluded from time.
const Campaign=preload("res://after/session.gd")
const Ride=preload("res://after/ride.gd")
const Doors=preload("res://interiors/doors.gd")
const ROAD=[
	Vector2(-93.3,897.5),Vector2(-61,898.4),Vector2(-46,901.5),
	Vector2(34,875),Vector2(4,815),Vector2(91,801),
	Vector2(111,813),Vector2(114.97,822.02)]
const DT=1./60.
var errors:=0
var world
var s
var duration:=0.
var meters:=0.
var off_path:=0.

func _initialize():
	if not "--check" in OS.get_cmdline_user_args() or DisplayServer.get_name()!="headless":
		quit(2)
		return
	run.call_deferred()

func check(ok:bool,label:String):
	if not ok:
		push_error(label)
		errors+=1

func room(title:String):
	world=load("res://interiors/room.tscn").instantiate()
	var prefs=preload("res://ui/preferences.gd").new()
	prefs.values[4]=0
	var prepared=world.prepare({"title":title,"hour":s.d.minute/60.,"weather":1,"season":1,"ev":0.,"hud":true},prefs)
	check(prepared,title)
	world.session=s
	root.add_child(world)
	await physics_frame
	s.attach(world,world.site[0])

func free_world():
	s.detach()
	world.queue_free()
	await process_frame

func route(points:Array,speed:float):
	for p in points:
		var target:=Vector3(p.x,0.,-p.y)
		var remaining:float=world.avatar.position.distance_to(target)/speed+3.
		while remaining>0.:
			await physics_frame
			var pos:Vector3=world.avatar.position
			target.y=pos.y
			if pos.distance_to(target)<.23:break
			world.walk(pos.direction_to(target)*speed,DT)
			var diff:Vector3=world.avatar.position-pos
			var distance:=Vector2(diff.x,diff.z).length()
			meters+=distance
			if s.site=="" and world.town.surface(world.avatar.position) not in [2,3]:
				off_path+=distance
			s.advance(DT*s.RATE)
			duration+=DT
			remaining-=DT
		if remaining<=0.:
			check(false,"Stuck at "+str(world.avatar.position)+" on way to "+str(target))
			return

func trial(running:bool,early:=false):
	s=Campaign.new()
	s.start(true)
	var departure:float=s.Chapter.FORECAST if early else s.Chapter.DEPART
	s.advance(departure-s.Chapter.START)
	check(s.wet()!=early and s.d.history.has("qinghu.forecast"),"rain forecast and weather")
	duration=0.
	meters=0.
	off_path=0.
	# Begin close to the speaker, leave via the adjacent eastern exit.
	await room("湖畔餐厅")
	world.avatar.position=Vector3(7.,0.,7.55)
	await route([Vector2(7.,-11.7),Vector2(6.25,-12.18)],1.68)
	check(world.at_door(),"room exit")
	var exit_time:=duration
	await free_world()
	world=load("res://campus.tscn").instantiate()
	world.waiting_for_intro=true
	world.session=s
	root.add_child(world)
	while not world.ready_to_play:await physics_frame
	world.set_physics_process(false)
	world.climate.set_process(false)
	world.trip=Ride.new()
	world.trip.setup(world)
	await physics_frame
	var offset:float=world.travel_to(s.Chapter.location("湖畔餐厅"),deg_to_rad(169.7))
	check(offset>=0. and offset<.1,"start point")
	s.attach(world,"")
	var start:=meters
	await route(ROAD,5.2 if running else 1.78)
	check(Doors.nearby(world)=="敬信楼","outside classroom")
	check(off_path<.02,"stay on continuous paved surfaces")
	print("Road ",meters-start,"m  ",duration-exit_time,"s  unpaved ",off_path,"m")
	var street_time:=duration
	await free_world()
	await room("敬信楼")
	# Enter from the rear, take the right aisle down and approach Cheng.
	await route([Vector2(7.09,-8.46),Vector2(7.09,7.06),Vector2(4.5,7.2)],1.68)
	s.sync_clock()
	s.context()
	check(s.close_to(s.stage.person("cheng"),3.2),"Reached Cheng")
	s.act("reserve")
	if s.d.room:s.act("notice")
	var window:float=(s.Chapter.RESERVE-departure)/s.RATE
	check(s.d.room==s.d.notice and s.d.room==(duration<window),"reservation deadline")
	if running or early:check(s.d.room,"running or early walking must permit transfer")
	print("Jingxin ",duration-street_time,"s  total ",meters,"m  ",duration,
		"s  at ",s.d.minute," min  reserved ",s.d.room,"  spare ",window-duration,"s")
	await free_world()

func run():
	await trial(false,true)
	await trial(false)
	await trial(true)
	print("Walk checks. Failures ",errors)
	quit(int(errors>0))
