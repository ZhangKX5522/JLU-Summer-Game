extends "check_dorms.gd"
## Walk the actual two flights and garden centre lines, in both directions.
## Run after the district bake, with --headless --path game --script <this>.
var samples:=0

func follow(route:Array,label:String,road_mouth:=false) -> void:
	for lap in 2:
		game.avatar.velocity=Vector3.ZERO
		game.avatar.position=at(route.front())
		for j in range(1,route.size()):
			var a:Vector2=route[j-1]
			var b:Vector2=route[j]
			var count:=ceili(a.distance_to(b)*6.)
			var last:=at(a)
			for step in range(1,count+1):
				var p:=a.lerp(b,float(step)/count)
				var world:=at(p)
				var surface:int=game.town.surface(world)
				samples+=1
				# The service link ends 1.3 m into the existing carriageway.
				var at_road:=road_mouth and p.distance_to(Vector2(-561.1,975.8))<1.6
				if surface!=3 and not (surface==2 and at_road):
					fail("%s surface %d at %s"%[label,surface,p])
					return
				if absf(world.y-last.y)>.18:
					fail("%s discontinuity at %s: %.3fm"%[label,p,world.y-last.y])
					return
				last=world
			if not walk(b,label):return
		route.reverse()

func check_beds():
	var path:=ProjectSettings.globalize_path("res://../qa/sites27.json")
	var plan:Dictionary=JSON.parse_string(FileAccess.get_file_as_string(path))
	var trees:PackedFloat32Array=load("res://nature/grove.res").get_meta("sites")
	for key in plan:
		var pos:=Vector2(plan[key][0],plan[key][1])
		var i:=int(key)*8
		if pos.distance_to(Vector2(trees[i],-trees[i+2]))>.015:
			fail("Garden tree %s was moved twice"%key)
		for j in 8:
			var trunk:=pos+Vector2.RIGHT.rotated(j*TAU/8.)
			if game.town.surface(at(trunk))!=1:
				fail("Tree %s touches paved ground at %s"%[key,trunk])
				break

func check_seat():
	# The southern junction was shaped around the existing interactive
	# bench. Check that it still spawns and can be selected from the front.
	for bench in game.street.all:
		if bench.is_bike or bench.pos().distance_to(at(Vector2(-537.881,994.5425)))>.1:continue
		var pos:Vector3=bench.pos()+bench.visual.basis*Vector3(0.,0.,-1.65)
		pos.y=game.town.level(pos)
		game.settle=0.
		game.avatar.velocity=Vector3.ZERO
		game.avatar.position=pos
		game.focus=pos
		game.yaw=atan2(pos.x-bench.pos().x,pos.z-bench.pos().z)
		game.pitch=-.154
		game.heading=game.yaw
		game.follow(.4)
		game.update_near()
		if game.near!=bench or not game.clear_segment(pos,pos) or game.plan_path(bench).is_empty():
			fail("Garden bench approach blocked")
			return
		game.interact()
		var seated:=false
		for i in 320:
			game._physics_process(1./60.)
			if game.mode=="sit" and game.phase>=1.:
				seated=true
				game.interact()
			if game.mode=="walk":break
		if not seated or game.mode!="walk":fail("Garden bench interaction")
		return
	fail("Garden bench missing")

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
	check_beds()
	for side in [-1.,1.]:
		var y:=224.+19.*float(side)
		follow([Vector2(165.,224.),Vector2(137.,224.),Vector2(134.,y),
			Vector2(126.7,y),Vector2(126.7,224.),Vector2(123.,224.)],"Dingxin west")
	var heights:=at(Vector2(126.7,224.)).y-at(Vector2(134.,224.)).y
	if absf(heights-3.208)>.025:fail("West landing height %.3f"%heights)
	for x in range(132,166):
		for y in range(190,259):
			var k:int=game.town.surface(at(Vector2(x,y)))
			if k!=3 and k!=2:
				fail("West plaza surface %d at %s"%[k,Vector2(x,y)])
				break
	var file:=ProjectSettings.globalize_path("res://../qa/sites27-routes.json")
	var paths:Array=JSON.parse_string(FileAccess.get_file_as_string(file))
	if paths.size()!=12:fail("Missing garden paths")
	for i in paths.size():
		var route:Array=[]
		for uv in paths[i]:route.append(Vector2(uv[0],uv[1]))
		follow(route,"Garden walk %d"%i,i==7)
	check_seat()
	print("West hall and garden ",paths.size()," garden routes, ",samples," samples, ",ticks," live ticks, ",errors," errors")
	quit(1 if errors else 0)
