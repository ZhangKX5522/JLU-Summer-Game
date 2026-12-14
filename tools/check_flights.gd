extends SceneTree
## Run after python3 tools/check_flights.py
## godot --headless --path game -s "$PWD/tools/check_flights.gd" -- --check
## A centre handrail may divide two usable aisles. Report individual blocked
## lanes for review and fail where no aisle offers a continuous passage.
var game
var samples := 0

func _initialize():
	run.call_deferred()

func xy(p: Array) -> Vector2:
	return Vector2(p[0],-p[1])

func point(p: Vector2) -> Vector3:
	var q := Vector3(p.x,0.,-p.y)
	q.y = game.town.level(q)
	return q

func lane(start: Vector2, finish: Vector2) -> String:
	var n := maxi(1, ceili(start.distance_to(finish)*10.))
	var old := point(start)
	for i in n:
		var q := point(start.lerp(finish,float(i+1)/n))
		samples += 1
		if not game.clear_segment(old,q):
			return "collision "+str(q)
		if absf(old.y-q.y)>.23:
			return "step "+str(old)+" -> "+str(q)
		old = q
	return ""

func run():
	game = load("res://campus.tscn").instantiate()
	root.add_child(game)
	for i in 120:
		await physics_frame
		if game.ready_to_play: break
	if not game.ready_to_play:
		quit(1)
		return
	game.set_physics_process(false)
	await physics_frame
	var probes = JSON.parse_string(FileAccess.get_file_as_string("res://../qa/flights17.json"))
	if probes is not Array or probes.is_empty():
		push_error("Run python3 tools/check_flights.py after the district bake")
		quit(1)
		return
	var failures := 0
	var clear := 0
	for row in probes:
		var start := xy(row[1])
		var finish := xy(row[2])
		var across := xy(row[3])
		var results := []
		for side in [-1,0,1]:
			var offset: Vector2 = side*across
			results.append(lane(start+offset,finish+offset))
		var free := results.count("")
		clear += free
		if free<3: print(row[0]," ",start," -> ",finish," ",row[4]," ",results)
		if not free: failures += 1
	print("Flights=",probes.size()," probes=",samples," open lanes=",clear,"/",probes.size()*3," impassable=",failures)
	game.queue_free()
	await create_timer(.2).timeout
	quit(1 if failures else 0)
