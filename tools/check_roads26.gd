extends "check_fields.gd"
## Only the two changed corridors, with their endpoints. Distances in Blender XY.
const NORTH := Vector2(-677.38654, 1058.26695)
const SOUTH := Vector2(-640.89888, 1265.19875)
var issues := 0
var samples := 0

func problem(what:String, p:Vector2):
	if issues < 8:print(what, " ", p)
	issues += 1

func lane(a:Vector2, b:Vector2, radius:float):
	var count := ceili(a.distance_to(b)*4.)
	for offset in [-radius, 0., radius]:
		var delta:Vector2 = a.direction_to(b).orthogonal()*offset
		var prev := ground(a+delta)
		for j in count+1:
			var p := a.lerp(b, float(j)/count)+delta
			var v := ground(p)
			if game.town.surface(v) != 2:problem("Missing carriageway",p)
			if absf(v.y-prev.y)>.3 or not game.clear_segment(prev,v):problem("Obstructed lane",p)
			samples += 1
			prev = v

func entry():
	# Edges of the Wang landing and both ends of the opposite parking apron.
	# The central lines alone miss a clipped corner at a reserved opening.
	for u in [-10.38,-9.95,9.95,10.38,-54.94,50.55]:
		var first:=38.8 if absf(u)<11. else 47.9
		for j in 24:
			var p:=Vector2(-702.51,1172.05)+Vector2(u,first+j*.1).rotated(deg_to_rad(-100.))
			if game.town.surface(ground(p)) not in [2,3]:problem("Open corner in forecourt",p)
			samples+=1
	# Cross the road from the Wang entry to the top of Kuang's paved lot.
	# The west steps and the central planting bed are outside this strip.
	for u in [-6.,0.,6.]:
		var prev := Vector3.ZERO
		for j in range(39*4,76*4+1):
			var p := Vector2(-702.51,1172.05)+Vector2(u,j*.25).rotated(deg_to_rad(-100.))
			var v := ground(p)
			if game.town.surface(v) not in [2,3]:problem("Open seam in parking apron",p)
			if j>39*4 and not game.clear_segment(prev,v):problem("Obstructed forecourt",p)
			prev = v
			samples += 1

func lake():
	# Check both edges and the axis of the retired alignment. Part of the
	# former asphalt is now in a planted strip, so do not insist on all stone.
	var old := PackedVector2Array([Vector2(155,564),Vector2(144,667),
		Vector2(135.6,777.5),Vector2(131.2,793.9)])
	for i in range(1,old.size()):
		var a := old[i-1]
		var b := old[i]
		var count := ceili(a.distance_to(b)*2.)
		for j in count:
			for offset in [-2.,0.,2.]:
				var p:Vector2 = a.lerp(b,float(j)/count)+a.direction_to(b).orthogonal()*offset
				if p.y<571. or p.y>785.:continue
				if game.town.surface(ground(p))==2:problem("Old asphalt",p)
				samples += 1
	var lights := FileAccess.get_file_as_bytes("res://world/lamps.jlu").to_vector3_array()
	if lights.is_empty():problem("No lamp data",old[0])
	for lamp in lights:
		if lamp.y<4.:continue
		var p := Vector2(lamp.x,-lamp.z)
		if p.y<575. or p.y>778.:continue
		for i in range(1,old.size()):
			if p.distance_to(Geometry2D.get_closest_point_to_segment(p,old[i-1],old[i]))<4.:
				problem("Lamp on retired road",p)
	# The north leg and Mingzhi must overlap all the way to the outer elbow.
	for p in [Vector2(156,565), Vector2(157,568), Vector2(152,568)]:
		if game.town.surface(ground(p))!=2:problem("Notch at Mingzhi",p)
		samples += 1
	# Bollards leave five full pedestrian passages between the six stones.
	for x in [151.5,154.5,157.5,160.5,163.5,166.5]:
		var p := Vector2(x,571.5-(x-159.)*.033)
		if game.clear_segment(ground(p+Vector2.UP),ground(p+Vector2.DOWN)):
			problem("Missing stone collision",p)
		samples += 1
	for x in [153.,156.,159.,162.,165.]:
		var p := Vector2(x,571.5)
		if not game.clear_segment(ground(p+Vector2.UP),ground(p+Vector2.DOWN)):
			problem("Blocked entrance",p)
		samples += 1

func route_points(route:PackedVector2Array)->PackedVector2Array:
	var targets := PackedVector2Array()
	for i in range(1,route.size()):
		var n := ceili(route[i-1].distance_to(route[i])/5.)
		for j in n:targets.append(route[i-1].lerp(route[i],float(j)/n))
	targets.append(route[-1])
	return targets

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
	lane(NORTH,SOUTH,2.55)
	lane(Vector2(160,517),Vector2(155,564),1.25)
	entry()
	lake()
	# Begin on the cross streets. This also tests the two turns into the lane.
	var street := route_points(PackedVector2Array([Vector2(-655.25,1052.6),NORTH,SOUTH,Vector2(-710.,1264.33)]))
	var plaza := route_points(PackedVector2Array([Vector2(160.,517.),Vector2(155.,564.),
		Vector2(156.,571.5),Vector2(156.,580.),Vector2(134.37,786.)]))
	for bike in [false,true]:
		for direction in 2:
			issues += traverse(street,bike,"Kuang-Wang")
			issues += traverse(plaza,bike,"West terrace")
			street.reverse()
			plaza.reverse()
	print("Roads 2.6 checks=",samples," failures=",issues)
	game.queue_free()
	await create_timer(.2).timeout
	quit(1 if issues else 0)
