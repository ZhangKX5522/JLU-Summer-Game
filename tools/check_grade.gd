extends SceneTree
## Gate centres and outward normals are in Blender XY.  This test reads
## the shipped game, so it also works without Blender or the bake directory.
const Grade = preload("res://world/grade.gd")
const FLIGHTS = [
	[Vector2(-274.170275,567.599012), Vector2.RIGHT, 9.170275, .56, .127],
	[Vector2(-326.118140,591.755829), Vector2(.09983342,.99500417), 5.55, .338, .182],
	[Vector2(-461.717701,618.779382), Vector2(.16425233,.98641836), 2.54, .315, .182],
	[Vector2(-422.260967,612.209289), Vector2(.16425233,.98641836), 2.81, .338, .182],
]
var game
var errors := 0
var dt := 1. / Engine.physics_ticks_per_second

func _initialize():
	run.call_deferred()

func check(ok:bool, what:String, pos:Vector3):
	if ok:return
	if errors<12:print("Grade failure ",what," at ",pos)
	errors+=1

func floor_at(p:Vector2)->Vector3:
	var v:=Vector3(p.x,0.,-p.y)
	v.y=game.town.level(v)
	return v

func levels():
	for test in [
		[Vector2(0.,213.),7.8], [Vector2(-354.,82.),7.8],
		[Vector2(-349.,364.),7.8], [Vector2(-233.,368.),7.8],
		[Vector2(232.,422.),7.25], [Vector2(-325.,717.),0.],
		[Vector2(-328.,573.),.8], [Vector2(-447.5,582.4),.8],
		[Vector2(86.,599.),.82], [Vector2(72.,718.),0.]
	]:
		var p:=floor_at(test[0])
		check(absf(Grade.at(p)-test[1])<.003,"datum",p)
	# Verify the forest path continues climbing from the west gate.
	var last:=.8
	for p in [Vector2(-271.2,547.),Vector2(-280.,534.),Vector2(-282.2,523.35),
			Vector2(-291.,495.),Vector2(-292.,466.),Vector2(-292.,445.),Vector2(-292.,430.)]:
		var here:=floor_at(p)
		var h:=Grade.at(here)
		check(h>=last-.015,"grade reversal",here)
		last=h
	print("Stadium to dorms via courts, net rise ",last," m")

func check_stones(row:Array):
	# Check the full-resolution render mesh independently of the floor index.
	# Each of the five stone courses is three slabs across, two triangles each.
	var origin:Vector2=row[0]
	var axis:Vector2=row[1]
	var toe:float=row[2]
	var depth:float=row[3]
	var start:float=row[4]
	var center:=floor_at(origin+axis*toe)
	var faces:=[0,0,0,0,0]
	for tile in game.town.get_children():
		if tile is not MeshInstance3D or not tile.name.begins_with("Tile_"):continue
		var bounds:AABB=tile.mesh.get_aabb()
		if bounds.size.x>400. or not bounds.grow(5.).has_point(center):continue
		var vertices:PackedVector3Array=tile.mesh.surface_get_arrays(0)[Mesh.ARRAY_VERTEX]
		for i in range(0,vertices.size(),3):
			var a:=vertices[i]
			if a.y<.27 or a.y>.875 or center.distance_squared_to(a)>18.:continue
			var b:=vertices[i+1]
			var c:=vertices[i+2]
			if absf(a.y-b.y)>.001 or absf(a.y-c.y)>.001:continue
			var avg:=(a+b+c)/3.
			var delta:=Vector2(avg.x,-avg.z)-origin
			if absf(delta.dot(axis.orthogonal()))>1.47:continue
			var k:=floori((toe-delta.dot(axis))/depth)
			if k<0 or k>=5:continue
			if absf(lerpf(start,.874,(k+1)*.2)-avg.y)>.001:continue
			if absf((b-a).cross(c-a).length()-.98*depth)>.001:continue
			faces[k]+=1
	check(faces==[6,6,6,6,6],"court mesh counts "+str(faces),center)

func walk_flight(row:Array,offset:float):
	var out:Vector2=row[1]
	var gate:Vector2=row[0]+out.orthogonal()*offset
	var toe:float=row[2]
	var depth:float=row[3]
	var lower:float=row[4]
	for i in 5:
		var p:=floor_at(gate+out*(toe-(i+.5)*depth))
		var target:=lerpf(lower,.874,(i+1)*.2)+.012
		check(absf(p.y-target)<.04 and game.town.surface(p)==3,"tread %d, target %.3f"%[i+1,target],p)
	var start:=gate+out*(toe+.28)
	var finish:=gate-out*.92
	var hit:float=game.travel_to(start,atan2(out.x,-out.y))
	check(hit>=0. and hit<.01,"approach",floor_at(start))
	var worst:=0.
	for goal in [finish,start]:
		var ticks:=0
		while true:
			var pos:Vector3=game.avatar.position
			var d:Vector2=goal-Vector2(pos.x,-pos.z)
			if d.length()<.01:break
			game.walk(Vector3(d.x,0.,-d.y).limit_length(1.78*dt)/dt,dt,true)
			var after:Vector3=game.avatar.position
			ticks+=1
			worst=maxf(worst,absf(after.y-game.town.level(after)))
			if ticks>570 or game.avatar.get_slide_collision_count()>0:
				check(false,"obstructed flight",after)
				return
		for i in 16:game.walk(Vector3.ZERO,dt,true)
		check(absf(game.avatar.position.y-floor_at(goal).y)<.008,"landing",floor_at(goal))
	check(worst<.135,"smoothed contact",game.avatar.position)
	print("Five risers at ",row[0]," offset=",offset," max contact lag=",snappedf(worst,.001))

func climb_bank():
	# Traverse the curved, two-colour path from the west landing, join the
	# service lane and finish between the two residential buildings.
	var path:=[Vector2(-271.7,567.1), Vector2(-271.25,548.4),
		Vector2(-271.58,546.4),Vector2(-272.8,544.4), Vector2(-279.,535.4),
		Vector2(-279.83,533.35),
		Vector2(-282.2,523.35),Vector2(-281.,516.),Vector2(-282.,514.),
		Vector2(-291.,495.),Vector2(-292.,466.),Vector2(-292.,445.),Vector2(-292.,430.)]
	var landing:float=game.travel_to(path[0],PI)
	check(landing>=0. and landing<.01,"western landing",floor_at(path[0]))
	var distance:=0.
	var turf:=0
	var delta_y:=0.
	for goal in path.slice(1):
		var ticks:=0
		while true:
			var p:Vector3=game.avatar.position
			var aim:Vector2=goal-Vector2(p.x,-p.z)
			if aim.length()<.01:break
			game.walk(Vector3(aim.x,0.,-aim.y).limit_length(2.5*dt)/dt,dt,true)
			var q:Vector3=game.avatar.position
			distance+=p.distance_to(q)
			delta_y=maxf(delta_y,absf(p.y-q.y))
			if game.town.surface(q)==1:
				if turf<3:print("Grass on path ",q)
				turf+=1
			ticks+=1
			if ticks>1100 or game.avatar.get_slide_collision_count()>0:
				check(false,"bank blocked",q)
				return
	check(turf==0 and delta_y<.135 and game.avatar.position.y>7.8,"upper path",game.avatar.position)
	print("Bank walk, metres=",snappedf(distance,.01)," turf=",turf," max per tick=",snappedf(delta_y,.001))

func cycle_bypass():
	game.selected=game.street.intro_bike
	game.selected.active(false)
	game.begin("ride")
	var start:=Vector2(-255.4,574.5)
	var hit:float=game.travel_to(start,PI/2.)
	check(hit>=0 and hit<.01 and not game.front_wheel.disabled,"bike start",floor_at(start))
	var previous:Vector3=game.avatar.position
	var ticks:=0
	var worst:=0.
	while game.avatar.position.x> -271.36:
		game.ride(Vector2(0.,-1.),dt)
		var p:Vector3=game.avatar.position
		worst=maxf(worst,absf(p.y-previous.y))
		ticks+=1
		if ticks>600 or game.avatar.get_slide_collision_count()>0:
			check(false,"cycle ramp",p)
			return
		previous=p
	check(worst<.035 and previous.y>.845 and previous.y<.96,"ramp smoothness",previous)
	print("Cycle ramp, ticks=",ticks," max per tick=",snappedf(worst,.001)," top=",previous.y)

func run():
	game=load("res://campus.tscn").instantiate()
	root.add_child(game)
	for i in 120:
		await physics_frame
		if game.ready_to_play:break
	if not game.ready_to_play:
		quit(1)
		return
	game.set_physics_process(false)
	await physics_frame
	levels()
	for row in FLIGHTS:
		check_stones(row)
		for offset in [0.,-.85,.85]:walk_flight(row,offset)
	climb_bank()
	cycle_bypass()
	print("Court grade failures=",errors)
	game.queue_free()
	await create_timer(.2).timeout
	quit(1 if errors else 0)
