extends SceneTree
## godot --headless --path game -s "$PWD/tools/check_camera28.gd" -- --check
## Only the roaming boom, camera collision layer and low-altitude drone.
var game
var checks:=0
var errors:=0

func _initialize():
	run.call_deferred()

func check(ok:bool,label:String,p:Vector3):
	checks+=1
	if ok:return
	errors+=1
	if errors<=10:print("Camera check failed: ",label," at ",p)

func safe(p:Vector3,at:String):
	check(p.is_finite() and p.y>=game.clearance.floor_y(game,p)+.339,at,p)

func water():
	# Test against rendered geometry, not the terrain query under test.
	var points:=0
	for child in game.town.get_children():
		if not child is MeshInstance3D or child.material_override!=game.town.lake:continue
		var water_faces:PackedVector3Array=child.mesh.get_faces()
		for i in range(0,water_faces.size(),27):
			var p:=water_faces[i]
			for q in [p,(p+water_faces[i+1]+water_faces[i+2])/3.]:
				check(game.clearance.floor_y(game,q)>=q.y+.0209,"waves and ice",q)
				points+=1
	check(points>10000,"water mesh coverage",Vector3(points,0,0))
	# The cascade is generated separately. Its lower channel has a bed
	# below zero on the land survey; the lens must clear the sheet instead.
	for x in [56.7,59.55,61.,64.,65.3]:
		for z in [621.,630.,633.,634.5,636.93,639.]:
			var q:=Vector3(x,0,-z)
			check(game.clearance.floor_y(game,q)>(.96 if z<=633. else .18),"cascade",q)
	game.travel_to(Vector2(61,643),-.3)
	game.zoom=1.6
	game.pitch=.36
	for i in 50:
		game.follow(1./60.)
		check(game.cam.position.y>.5,"Qing Lake bridge low angle",game.cam.position)

func orbit():
	# Low-angle, top-down and maximum-reach views over a raised court,
	# lake bridge, embankment, library stairs and the stadium terrace.
	var terrace:=Vector2(-325.4,717.)+Vector2(52.,17.4).rotated(deg_to_rad(-10.4))
	var samples:=[Vector2(15.8,86.3),Vector2(61,643),Vector2(10,535),
		Vector2(-920.402,1038.5),Vector2(-6.5,180.5),terrace]
	for mode in ["walk","ride","sit"]:
		game.mode=mode
		game.phase=1.
		game.speed=9.7 if mode=="ride" else 0.
		for site in samples:
			var at:=Vector3(site.x,0.,-site.y)
			at.y=game.town.level(at)
			game.avatar.position=at
			game.focus=at
			game.look_delay=1.
			for zoom in [.67,1.6]:
				game.zoom=zoom
				for tilt in [.36,-.96]:
					game.pitch=tilt
					for i in 48:
						game.yaw=i*TAU/48.
						game.follow(2. if i==0 else 1./60.)
						safe(game.cam.position,mode)
						check(game.cam.transform.is_finite(),"orientation",game.cam.position)
	game.mode="walk"

func flying():
	var c=game.clearance
	var p:=Vector3(61,1.5,-594)
	for i in 380:
		p=c.fly(game,p,p+Vector3.FORWARD*.4)
		safe(p,"across Qing Lake")
	check(p.z< -745. and absf(p.y-1.5)<.01,"no walker-only shoreline fence",p)
	for xz in [Vector2(61,643),Vector2(61,679),Vector2(61,432),Vector2(15.8,86.3)]:
		p=Vector3(xz.x,16.,-xz.y)
		for i in 96:
			p=c.fly(game,p,p+Vector3.DOWN*.275)
			safe(p,"descent")
		check(p.y-c.floor_y(game,p)<.5,"deck or water height",p)
	p=Vector3(-919.402,0.,-1034.5)
	p.y=c.floor_y(game,p)+.34
	var edge:Vector3=c.fly(game,p,p+Vector3.FORWARD*.45)
	check(edge.y-p.y<.35,"no snap up library plinth",edge)
	# At this height the walking collider ends below the wall. The drone
	# should approach, slide along the facade, then climb above the roof.
	p=Vector3(0.,38.,-180.)
	for i in 60:p=c.fly(game,p,p+Vector3.FORWARD*.4)
	check(p.z> -191.9 and p.z< -191.4,"Dingxin upper facade",p)
	for i in 6:p=c.fly(game,p,p+Vector3(.15,0.,-.25))
	check(p.x>.8 and p.z> -191.9,"tangential slide",p)
	p=c.fly(game,p,p+Vector3.BACK*5.) # clear the projecting cornice
	p=c.fly(game,p,Vector3(p.x,72.,p.z))
	p=c.fly(game,p,Vector3(0.,72.,-213.))
	check(p.z< -212.9 and p.y>71.9,"overflight",p)
	for i in 110:p=c.fly(game,p,p+Vector3.DOWN*.3)
	check(p.y>55.70 and p.y<55.8,"Dingxin roof",p)
	for i in 12:p=c.fly(game,p,p+Vector3.UP*.25)
	check(p.y>58.6,"release after contact",p)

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
	await physics_frame
	water()
	orbit()
	flying()
	print("Campus camera checks ",checks," / failures ",errors)
	game.queue_free()
	await process_frame
	await process_frame
	quit(int(errors!=0))
