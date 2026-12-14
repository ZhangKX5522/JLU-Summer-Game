extends "check_dorms.gd"
## Walk the missing connection and the approaches from Dingxin East Road.
## Paths use the positive-south coordinates of the building plan.

var samples := 0

func inspect(p:Vector2, allowed:Array, label:String):
	var kind:int = game.town.surface(at(p))
	samples += 1
	if kind not in allowed:
		if errors < 10:print(label, " unexpected surface ", kind, " at ", p)
		errors += 1

func traverse(label:String, path:Array, allowed:Array, doorway:=false):
	for i in range(1, path.size()):
		var a:Vector2 = path[i - 1]
		var b:Vector2 = path[i]
		var count := ceili(a.distance_to(b) * 4.)
		for j in count + 1:
			var point := a.lerp(b, float(j) / count)
			# Only the final two metres are under the original porch roof.
			if doorway and point.distance_to(b) < 2.:
				inspect(point, [3, 4, 5], label)
			else:
				inspect(point, allowed, label)
	game.avatar.velocity = Vector3.ZERO
	game.avatar.position = at(path.front())
	for i in range(1, path.size()):
		if not walk(path[i], label):return
	for i in range(path.size() - 2, -1, -1):
		if not walk(path[i], label):return

func run():
	game = load("res://campus.tscn").instantiate()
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
	traverse("北苑南横路", [Vector2(-298,445), Vector2(-292,445), Vector2(-183,445),
		Vector2(-158,433), Vector2(-138.35,432.8), Vector2(-130,432.84)], [2])
	traverse("停车场北口", [Vector2(-185,184), Vector2(-177,184),
		Vector2(-157,177), Vector2(-141.4,171)], [2])
	traverse("停车场南口", [Vector2(-289,286), Vector2(-261.6,286),
		Vector2(-179,286), Vector2(-140.5,286)], [2])
	for rec in [["北苑四公寓", 94.66, -142.5, -196.7, -173.5, -153, 25, 160],
				["北苑三公寓", 369.08, -139.4, -191.16, -174, -148, 304, 425]]:
		var label:String = rec[0]
		traverse(label, [Vector2(rec[2], rec[1]), Vector2(rec[3], rec[1])], [2, 3, 5], true)
		# The two plazas have different widths. Check a rectangle inside each
		# pair of kerbs, including the hand-laid bands around the light posts.
		for u in range(2 * rec[4], 2 * rec[5] + 1):
			for v in range(2 * rec[6], 2 * rec[7] + 1):
				inspect(Vector2(.5 * u, .5 * v), [3], label)
	print("Beiyuan ticks=", ticks, " surface checks=", samples, " failures=", errors)
	game.queue_free()
	await create_timer(.2).timeout
	quit(1 if errors else 0)
