extends "check_fields.gd"
## Through each open gate and into selected solid fence panels. Layout XY.
var errors := 0
var samples := 0

func crossing(title:String, a:Vector2, b:Vector2, radius:float=0.7):
	var steps := ceili(a.distance_to(b)*2.)
	for offset in [-radius, 0., radius]:
		var lateral:Vector2 = a.direction_to(b).orthogonal()*offset
		var last := ground(a+lateral)
		for j in range(1,steps+1):
			var p := a.lerp(b,float(j)/steps)+lateral
			var current := ground(p)
			if game.town.surface(current) not in [2,3] or absf(current.y-last.y)>.3 or not game.clear_segment(last,current):
				print(title, " blocked or unpaved ",p," surface=", game.town.surface(current))
				errors += 1
				break
			samples += 1
			last = current

func east(u:float,v:float)->Vector2:
	return Vector2(-1067.797,1023.844)+Vector2(u,v).rotated(deg_to_rad(146.762))

func panel(a:Vector2,b:Vector2):
	var center := a.lerp(b,.46)
	var offset := a.direction_to(b).orthogonal()*1.25
	for side in [-1.,1.]:
		var start := ground(center+side*offset)
		var finish := ground(center-side*offset)
		if game.clear_segment(start,finish):
			print("Missing wall at ",center)
			errors += 1
		samples += 1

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
	crossing("西北门",Vector2(0,9),Vector2(0,-45))
	crossing("西门",Vector2(242,761.6),Vector2(282,759))
	crossing("西南门",Vector2(211,995.2),Vector2(250,992.4))
	crossing("南门",Vector2(-813,1265),Vector2(-813,1294))
	crossing("南门外",Vector2(-814,1297),Vector2(-915,1568))
	# Paired lanes run either side of central bollards and the East Gate
	# name stone. Follow the turns instead of cutting through the stone.
	for side in [-1.,1.]:
		var offset:Vector2 = Vector2(1.1,-1.84)*side
		crossing("北门",Vector2(-838.6,595.8)+offset,Vector2(-815.5,609.7)+offset)
		crossing("东门",east(325,1.46*side),east(358,1.46*side),.59)
		crossing("东门外",east(358,1.46*side),east(367,11.4*side),.59)
		crossing("东门街口",east(367,11.4*side),east(384,11.4*side),.59)
	crossing("硅谷大街接驳",Vector2(-355,-53.8),Vector2(-575,-59.3))
	crossing("硅谷大街坡段",Vector2(-575,-59.3),Vector2(-715,-63))
	crossing("飞跃路接驳",Vector2(220,1160),Vector2(206.4,1240))
	crossing("修正路接驳",Vector2(-1524,949.4),Vector2(-1567,978))
	crossing("前进大街接驳",Vector2(-1537,1010),Vector2(-1570,960))
	crossing("致远街接驳",Vector2(-1164,50),Vector2(-1197,-8))
	panel(Vector2(356,56),Vector2(308,386))
	panel(Vector2(308,386),Vector2(257,748))
	panel(Vector2(253.5,769),Vector2(224,983))
	panel(Vector2(-497,1281),Vector2(-742,1278))
	panel(Vector2(-404,469),Vector2(-404,496))
	panel(Vector2(-560,559),Vector2(-764,568))
	panel(Vector2(-1190,746),Vector2(-1230,770))
	panel(Vector2(-1392,878),Vector2(-1523,966))
	print("Perimeter gates and railing samples=",samples," failures=",errors)
	quit(1 if errors else 0)
