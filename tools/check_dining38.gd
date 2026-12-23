extends "check_dorms.gd"
## Local gameplay check. Use --headless for walking, or add -- --shutter in
## a graphics window for the Honghu folio's real depth and visibility pass.
const Sites=preload("res://ui/folio/sites.gd")
const Contacts=preload("res://after/contacts.gd")
const Exposure=preload("res://ui/folio/exposure.gd")
const Grade=preload("res://world/grade.gd")
const SIDE=[2.25,1.92,1.60,1.12]
var probes:=0

func entry(label:String,door:Vector2,outward:Vector2,distance:float,depths:Array,offset:float):
	for side in [-offset,0.,offset]:
		var base:Vector2=door+outward.orthogonal()*side
		var start:=base+outward*distance
		var prev:=at(start)
		for i in range(1,ceili((distance-1.12)*10.)):
			var v:=at(start-outward*i*.1)
			probes+=1
			if absf(v.y-prev.y)>.165 or not game.clear_segment(prev,v):
				fail(label+" blocked approach "+str(v))
				break
			prev=v
		var height:=.01
		for i in 4:
			var q:=at(base+outward*float(depths[i]))
			var tread:Vector2=game.town.paths.sample(q)
			var h:=tread.x-Grade.at(q)-.012
			if tread.y!=3 or (i<3 and absf(h-height-.11)>.033) or (i==3 and absf(h-.345)>.018):
				fail(label+" incorrect step %d at "%i+str(q)+" height "+str(h))
			height=h
		game.avatar.velocity=Vector3.ZERO
		game.avatar.position=at(start)
		var top:=base+outward*1.12
		if not walk(top,label):continue
		var beyond:=at(base-outward*.9)
		beyond.y=game.avatar.position.y
		if game.clear_segment(game.avatar.position,beyond):fail(label+" missing door collision")
		walk(start,label)

func pin(id:int,name:String,door:Vector2,outward:Vector2,depths:Array):
	var row=Atlas.NAMES[id]
	var pos:=Vector2(row[1],row[2])
	var aim:=Vector2(row[3],row[4])
	if row[0]!=name or aim.distance_to(door)>.06 or pos.direction_to(aim).dot(outward)>-.999:
		fail(name+" wrong map entry")
	var zone:int=game.hud.zone_at(pos)
	if zone<0 or game.hud.zones[zone][2]!=name:fail(name+" incorrect HUD address")
	var shift:float=game.travel_to(pos,atan2(outward.x,-outward.y))
	if shift<0 or shift>.02:fail(name+" displaced arrival")
	entry(name,door,outward,pos.distance_to(door),depths,1.55)

func route(a:Vector2,b:Vector2,label:String):
	var count:=ceili(a.distance_to(b)*4.)
	for i in count+1:
		var q:=at(a.lerp(b,float(i)/count))
		if game.town.surface(q) not in [2,3]:
			fail(label+" missing paved route "+str(q))
			break
		probes+=1
	game.avatar.velocity=Vector3.ZERO
	game.avatar.position=at(a)
	if walk(b,label):walk(a,label)

func visitors():
	var seen:={}
	for w in game.extras._walkers:
		if w.pin not in [24,25] or w.radius<=0.:continue
		var key:=Vector2(w.pin,w.member)
		if seen.has(key):continue
		seen[key]=true
		var length:float=2.*(w.line+PI*w.radius)
		var n:=ceili(length/.17)
		var prev:=Vector3.INF
		for j in n+1:
			var p:Vector3=w.sample(length*j/n).origin
			p.y=game.town.level(p)
			if game.town.surface(p)!=3 or not game.extras._clear(p,game.town) or (prev.is_finite() and absf(p.y-prev.y)>.115):
				fail("Interrupted NPC route %d at "%w.pin+str(p))
				break
			prev=p
			probes+=1
	for id in [24,25]:
		if not seen.has(Vector2(id,0)):fail("Missing route %d"%id)

func folio():
	var camera:Vector2=Contacts.VIEWS[18]
	var target:Vector3=Sites.PLACES[18][3]
	var aim:=Vector2(target.x,-target.z)
	if Sites.PLACES[18][1]!="鸿鹄餐厅" or aim.distance_to(Vector2(-464.96,688.3))>1. or camera.y>=aim.y-9.:
		fail("Honghu folio subject or observer misaligned")
	if game.town.surface(at(camera))!=3 or not game.clear_segment(at(camera),at(camera)):
		fail("Honghu camera pin obstructed")
	if not "--shutter" in OS.get_cmdline_user_args():return
	if DisplayServer.get_name()=="headless":
		fail("The depth test requires a window")
		return
	game.photo.enter()
	game.photo.hide()
	game.photo.set_process(false)
	game.climate.rate=0.
	game.climate.hour=10.
	game.climate.settle_shutter()
	game.cam.position=at(camera)+Vector3.UP*2.1
	game.cam.look_at(target)
	game.cam.fov=54.
	game.photo._stream()
	for i in 6:await process_frame
	await RenderingServer.frame_post_draw
	var found=await Exposure.new().identify(game,root.get_texture().get_image())
	print("Honghu folio ",found)
	if found!=[18]:fail("Wrong Honghu exposure")

func run():
	game=load("res://campus.tscn").instantiate()
	root.add_child(game)
	for i in 150:
		await physics_frame
		if game.ready_to_play:break
	if not game.ready_to_play:
		quit(1)
		return
	game.set_physics_process(false)
	game.set_wheels(false)
	await physics_frame
	var west:=Vector2.RIGHT.rotated(deg_to_rad(1.1))
	var north:=Vector2.UP.rotated(deg_to_rad(-9.4))
	pin(24,"基础园餐厅",Vector2(-343,241)+west*35.5-west.orthogonal()*5.,west,[5.22,4.92,4.5,1.43])
	pin(25,"鸿鹄餐厅",Vector2(-461.7,708)+north*16.1,north,[4.56,4.14,3.88,1.42])
	entry("基础园南门",Vector2(-343,241)-west.orthogonal()*25.5,-west.orthogonal(),13.,SIDE,1.35)
	entry("鸿鹄东门",Vector2(-461.7,708)+north.orthogonal()*10.85,north.orthogonal(),13.9,SIDE,.55)
	route(Vector2(-263.,247.),Vector2(-301.2,247.),"基础园横道")
	route(Vector2(-276.,285.),Vector2(-276.,222.),"基础园车道")
	route(Vector2(-479.,683.),Vector2(-465.,683.),"鸿鹄前庭")
	visitors()
	await folio()
	print("Dining 3.8 probes=",probes," walking ticks=",ticks," errors=",errors)
	game.queue_free()
	await create_timer(.2).timeout
	quit(1 if errors else 0)
