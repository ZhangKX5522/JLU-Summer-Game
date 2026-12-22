extends SceneTree
## Run with -- --check. The display variant also saves close views for review.
const Stage=preload("res://after/stage.gd")
const Session=preload("res://after/session.gd")
const OUT="res://../qa/v32/stage/"
var s=Session.new()
var g
var stage
var bad:=0
var headless:=DisplayServer.get_name()=="headless"

func _initialize():
	if not "--check" in OS.get_cmdline_user_args():
		quit(2)
		return
	run.call_deferred()

func check(test:bool,desc:String):
	print("STAGE ",desc," ",test)
	if not test:
		push_error(desc)
		bad+=1

func room(title:String):
	var w=load("res://interiors/room.tscn").instantiate()
	var prefs=preload("res://ui/preferences.gd").new()
	prefs.values[4]=0
	if not w.prepare({"title":title,"hour":18.,"weather":0,"season":1,"ev":0.,"hud":true},prefs):
		push_error(title)
		quit(1)
	root.add_child(w)
	g=w
	await physics_frame
	attach(w.site[0])

func attach(site:String):
	stage=Stage.new()
	s.world=g
	s.site=site
	s.stage=stage
	stage.world=g
	stage.s=s
	stage.site=site
	g.add_child(stage)

func clear_path(points:Array)->bool:
	var query:=PhysicsShapeQueryParameters3D.new()
	query.shape=g.avatar.get_child(0).shape
	query.collision_mask=g.avatar.collision_mask
	query.exclude=[g.avatar.get_rid()]
	var space:PhysicsDirectSpaceState3D=g.get_world_3d().direct_space_state
	var p:Vector3=g.avatar.position
	for target in points:
		while p.distance_to(target)>.001:
			p=p.move_toward(target,.1)
			query.transform=Transform3D(Basis.IDENTITY,p+g.avatar.get_child(0).position)
			if not space.intersect_shape(query,1).is_empty():
				print("Blocked ",p)
				return false
	return true

func view(tag:String,eye:Vector3,target:Vector3,actor:=Vector3.INF):
	if actor.is_finite():g.avatar.position=actor
	elif s.site!="":g.avatar.position=eye-Vector3.UP*1.62
	g.cam.look_at_from_position(eye,target)
	s.sync_clock()
	if s.site=="":g.climate.apply(0.,true)
	else:
		g.light.set_time(s.d.minute/60.)
		g._update_clock()
	stage.step(0.)
	if headless:return
	for tick in 5:await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_jpg(OUT+tag+".jpg",.95)

func run():
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(OUT))
	s.start(false)
	await room("湖畔餐厅")
	await physics_frame
	check(clear_path([Vector3(-3.423,0,12.),Vector3(6.76,0,12.),Vector3(6.76,0,7.55)]),"clear aisle")
	await view("window",Vector3(6.79,1.62,5.42),Vector3(7.61,1.15,8.46))
	check(stage.box_location()==Stage.TABLE,"single speaker on table")
	check(stage.witness(),"front view")
	g.avatar.position=Vector3(7.02,0,10.)
	check(not stage.witness(),"behind")
	g.avatar.position=Vector3(1.06,0,5.38)
	check(not stage.witness(),"column")
	g.avatar.position=Vector3(7.05,0,9.86)
	s.context()
	s.act("take")
	check(s.d.loan=="taken" and not s.d.seen and s.d.chase=="","unseen take")
	s.advance(36.)
	check(s.d.reported and not s.d.seen,"lost without suspect")
	s.start(false)
	g.avatar.position=Vector3(7.,0,7.55)
	s.context()
	s.act("take")
	check(s.d.chase=="call","reported")
	await view("hands",Vector3(7.,1.62,7.55),Vector3(7.5,1.35,9.42))
	for tick in 135:stage.step(1./60.)
	check(s.d.caught and s.d.chase=="","pursuer caught player")
	s.context()
	s.act("return")
	check(s.d.box=="owner" and not s.d.caught,"handed back")
	await view("back",Vector3(6.8,1.62,6.35),Vector3(7.1,1.2,8.42))
	s.start(false)
	g.avatar.position=Vector3(7.,0,7.55)
	stage.step(0.)
	s.context()
	s.act("take")
	g.avatar.position=Stage.EXIT
	stage.depart("")
	check(s.d.chase=="door","wait for exit")
	g.free()
	await process_frame
	g=load("res://campus.tscn").instantiate()
	root.add_child(g)
	while not g.ready_to_play:await physics_frame
	g.set_physics_process(false)
	g.climate.set_process(false)
	g.session=s
	g.trip=preload("res://after/ride.gd").new()
	g.trip.setup(g)
	g.travel_to(Vector2(-91,902),0.)
	attach("")
	for tick in 120:stage.step(1./60.)
	check(stage.person("man")!=null,"follow through door")
	await view("departure",Vector3(-91,2.5,-904),Vector3(-93,1.43,-895.4))
	g.avatar.position=Vector3(-71,0,-897)
	for tick in 500:stage.step(1./60.)
	check(s.d.chase=="" and s.d.loan=="taken" and s.d.seen,"escaped with debt")
	g.avatar.position=Vector3(-51,.127,-898)
	stage.step(1./60.)
	check(s.d.npc.is_empty() and stage.person("man")==null,"rejoined schedule")
	s.start(false)
	s.advance(35.64)
	await view("turn",Vector3(-91,2,-901),Vector3(-93,1.35,-897.5))
	s.advance(5.)
	check(stage.person("man").distance_to(Stage.BAND)<.21,"east plaza")
	g.travel_to(Vector2(83,770),0.)
	s.d.box="hand"
	s.d.loan="photo"
	g.avatar.position=Stage.Equipment.lawn(-1.44,2.)
	s.context()
	s.act("connect")
	check(s.d.box=="screen","connect in front of case")
	g.travel_to(Vector2(83,770),0.)
	var eye:=Stage.Equipment.lawn(-.2,7.1)+Vector3.UP*1.75
	var target:=Stage.Equipment.CANVAS+Vector3.UP*1.32
	await view("lawn",eye,target)
	s.advance(21.)
	await view("show",eye+Vector3.UP*.64,target)
	check(stage.equipment.panels[0].visible,"projection")
	s.advance(23.)
	await view("late",eye+Vector3.UP*.73,target)
	s.d.rain=true
	s.d.result="delay"
	s.d.box="hand"
	await view("rain",eye,target)
	check(not stage.equipment.panels[0].visible,"retracted")
	await view("carry",g.hero.position+Vector3(-1.5,1.65,-1.7),g.hero.position+Vector3.UP*1.21)
	g.photo.enter()
	check(not stage.speaker.visible and not stage.cast.parent.visible,"no floating load in photos")
	g.photo.leave()
	check(stage.speaker.visible and stage.cast.parent.visible,"portrait controls restore load")
	g.free()
	await process_frame
	s.start(true)
	s.d.room=true
	s.d.notice=true
	s.advance(61.)
	await room("敬信楼")
	await physics_frame
	check(clear_path([Vector3(3.,1.806,8.439),Vector3(3.,1.806,7.68),Vector3(3.,0,-5.87),Vector3(3.,0,-6.66)]),"clear stepped aisle")
	await view("hall",Vector3(-.221,3.426,8.468),Vector3(0,1.62,-8.8))
	await view("podium",Vector3(5.1,1.62,-6.7),Vector3(-1.93,1.52,-8.))
	await view("seats",Vector3(2.85,2.14,-2.38),Vector3(.94,1.35,-2.42))
	check(stage._last_crowd==12 and stage.equipment.panels[1].visible,"notified")
	s.d.notice=false
	s.d.result="preview"
	await view("preview",Vector3(-.221,3.426,8.468),Vector3(0,1.62,-8.8))
	check(stage._last_crowd==2,"preview")
	print("Stage failures ",bad)
	quit(int(bad>0))
