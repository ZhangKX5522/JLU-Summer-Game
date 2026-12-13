extends SceneTree
## Record the release scene through its regular walk, interact and ride controls.
## Locations use x and -z in metres. Each take starts on foot.
var g
var section:String
var held={}
var ticks=0
var action=""
var start_frame:=0
var visible_part:=false
var travel:=0.
var lastpos:Vector3
var mistakes:=0
var blocked:=0
var near_cam:=0

func _initialize():
	main.call_deferred()

func press(k:Key,on:bool):
	if held.get(k,false)==on:return
	held[k]=on
	var event=InputEventKey.new()
	event.keycode=k
	event.physical_keycode=k
	event.pressed=on
	Input.parse_input_event(event)

func mark(what:String):
	print(what," ",ticks," ",Engine.get_process_frames(),"  ",g.mode," ",g.avatar.position," yaw ",snappedf(g.yaw,.01)," h ",snappedf(g.heading,.01)," speed ",snappedf(g.speed,.01)," near ",g.near.pos() if g.near else "-")

func fail(why:String):
	mark("FAILED "+why)
	quit(2)
	await process_frame

func xy()->Vector2:
	return Vector2(g.avatar.position.x,-g.avatar.position.z)

func frame():
	# Restate held movement keys after a platform window focus reset.
	for k in held:
		if held[k] and not g.key(k):
			held[k]=false
			press(k,true)
	await process_frame
	ticks+=1
	if action!=g.mode:
		mark("STATE")
		action=g.mode
	if ticks%120==0:mark("track")
	if g.audio and g.audio._music.playing:await fail("score")
	if not g.hud.visible:await fail("hidden UI")
	if not visible_part:return
	var dist=g.avatar.position.distance_to(lastpos)
	lastpos=g.avatar.position
	travel+=dist
	if dist>.3:mistakes+=1
	if held.get(KEY_W,false) and absf(g.speed)<.45:blocked+=1
	else:blocked=0
	if blocked>30:await fail("blocked")
	if (g.cam.position-g.focus-Vector3.UP*g.elevator).length()<1.5:near_cam+=1

func frames(n:int):
	for i in n:await frame()

func start_at(x:float,y:float,a:float,p:float):
	g.avatar.position=Vector3(x,0,-y)
	g.avatar.position.y=g.town.level(g.avatar.position)
	g.focus=g.avatar.position
	g.heading=a
	g.hero.position=g.focus
	g.hero.rotation.y=a
	g.yaw=a
	g.pitch=p
	g.look_delay=1.3
	g.follow(1.)
	g.trees.update_view(g.cam.position)
	g.town.meadow.follow(g.cam.position)
	await frames(72)

func start_cut():
	visible_part=true
	start_frame=Engine.get_process_frames()
	lastpos=g.avatar.position
	mark("IN")

func use():
	press(KEY_E,true)
	await frames(2)
	press(KEY_E,false)

func gaze(a:float,p:float):
	g.look_delay=1.26
	g.yaw=a
	g.pitch=p

func span(a,b,x):
	return smoothstep(float(a),float(b),float(x))

func walk_to(p:Vector2,dist=.15):
	press(KEY_W,true)
	for i in 1500:
		var d=p-xy()
		if d.length()<dist:break
		gaze(rotate_toward(g.yaw,atan2(-d.x,d.y),.022),lerpf(g.pitch,-.13,.028))
		await frame()
	press(KEY_W,false)
	await frames(18)
	mark("walk-end")

func mount():
	if not g.near or not g.near.is_bike:await fail("no bike")
	await use()
	for i in 560:
		if g.mode=="ride":return
		await frame()
	await fail("mount")

func road(points:Array,limit:int):
	var path=PackedVector2Array([xy()])
	for p in points:path.append(Vector2(p[0],p[1]))
	var seg=0
	var count=0
	var yaw_base=g.yaw
	var offset:=0.
	var pitch=g.pitch
	press(KEY_W,true)
	while count<limit:
		var pos=xy()
		while seg+2<path.size() and (pos-path[seg+1]).dot(path[seg+1]-path[seg])>=0:seg+=1
		var look=minf(7.5,3.+g.speed*.53)
		var last=Geometry2D.get_closest_point_to_segment(pos,path[seg],path[seg+1])
		for j in range(seg+1,path.size()):
			var d=last.distance_to(path[j])
			if look<d:
				last=last.lerp(path[j],look/d)
				break
			last=path[j]
			look-=d
		var aim=atan2(pos.x-last.x,last.y-pos.y)
		var delta=angle_difference(g.heading+g.speed*tan(g.steer)*.112/1.08,aim)
		press(KEY_A,delta>.018)
		press(KEY_D,delta<-.018)
		var glance=0.
		var tilt=-.132
		if section=="avenue":
			# Look across the plaza, then ease back to the direction of travel.
			glance=.58*span(95,106,pos.y)*(1.-span(47,98,pos.x))
			tilt=-.086-.092*span(50,125,pos.x)
		else:
			if not visible_part and pos.x<86. and pos.y>510.:
				start_cut()
			glance=-.62*span(545,585,pos.y)*(1.-span(606,640,pos.y))-.97*span(642,689,pos.y)*(1.-span(733,779,pos.y))
			tilt=-.134-.059*span(629,694,pos.y)+.096*span(714,784,pos.y)
			if pos.y>798 and pos.x>46.75:break
		yaw_base=lerp_angle(yaw_base,g.heading,.069)
		offset=lerpf(offset,glance,.049)
		pitch=lerpf(pitch,tilt,.04)
		gaze(yaw_base+offset,pitch)
		await frame()
		count+=1
	for k in [KEY_W,KEY_A,KEY_D]:press(k,false)
	mark("ride-end")

func stone():
	await start_at(-5.0,4.1,-.133,-.037)
	start_cut()
	await frames(24)
	press(KEY_W,true)
	for j in 1080:
		var u=j/60.
		var a=-.133-.067*span(2.,9.,u)-1.30*span(10.35,13.1,u)
		gaze(a,-.037-.137*span(1.,11.,u)+.069*span(12.,17.,u))
		await frame()
	press(KEY_W,false)

func avenue():
	await start_at(16.54,68.8,.029,-.074)
	start_cut()
	await frames(16)
	await walk_to(Vector2(16.16,86.12))
	await mount()
	await frames(22)
	await road([[18,94],[18.7,97.3],[20.3,100.7],[24.5,103.2],[30,104],[94,104.7],[148,105.3],[168,105.6],[175,107],[178.7,110.3],[180.8,115],[177.,204.]],1440)

func shore():
	await start_at(166.92,460.6,.02,-.119)
	await mount()
	await road([[164,490],[162,506],[160,513],[158,517],[153,520],[94,519],[35,518.7],[29,518.4],[25,520.1],[22.2,523],[20.3,529.7],[14,590],[7.7,650],[-1.15,734],[-7.29,792],[-7.6,799],[-6.4,803.4],[-3.7,807.4],[1.,809.1],[7.7,808.6],[45.,804.1],[70.,801.1]],4300)
	if not visible_part or xy().y<795:await fail("shore road")
	await use()
	for i in 250:
		if g.mode=="walk":break
		await frame()
	if g.mode!="walk":await fail("dismount")
	mark("parked")
	var old=g.yaw
	for i in 38:
		gaze(lerp_angle(old,-1.675,span(0,37,i)),-.13)
		await frame()
	press(KEY_W,true)
	for i in 50:await frame()
	await walk_to(Vector2(55.9,789.25))
	if not g.near or g.near.is_bike:await fail("bench")
	await use()
	for i in 300:
		await frame()
		if g.mode=="sit" and g.phase>=.999:break
	if g.mode!="sit":await fail("sit")
	mark("rest")
	old=g.yaw
	var pitch=g.pitch
	for j in 574:
		gaze(lerp_angle(old,-2.186,span(0,540,j)),lerpf(pitch,-.058,span(0,540,j)))
		await frame()

func main():
	g=load("res://campus.tscn").instantiate()
	root.add_child(g)
	while not g.ready_to_play:await process_frame
	g.hud.visible=true
	if g.audio:
		g.audio.music_enabled=false
		g.audio._music.stop()
		g.audio.set_process_input(false)
		g.audio._rng.seed=3600
	section=OS.get_cmdline_user_args()[-1]
	match section:
		"stone":await stone()
		"avenue":await avenue()
		"shore":await shore()
		_:await fail("section")
	mark("OUT")
	print("CLIP ",section," ",start_frame," ",Engine.get_process_frames()," ",travel," m, jumps ",mistakes," close ",near_cam," score off")
	if g.audio:
		for tr in g.audio.get_children():tr.stop()
		g.audio.queue_free()
		g.audio=null
	await frames(18)
	quit(0)
