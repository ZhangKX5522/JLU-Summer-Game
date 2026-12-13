extends SceneTree
## After baking: godot --headless --path game -s "$PWD/tools/check_library.gd" -- --check
## Walk real CharacterBody3D capsules through each aisle, up and down.
const ORIGIN := Vector2(-931.401534, 1053.002913)
const THETA := deg_to_rad(34.4)
const AISLES := [1.92, 8.35, 14.78]
var game
var failures := 0
var dt := 1. / Engine.physics_ticks_per_second

func _initialize():
	run.call_deferred()

func point(u: float, v: float) -> Vector3:
	var q := ORIGIN + Vector2(u, -v).rotated(-THETA)
	var p := Vector3(q.x, 0., -q.y)
	p.y = game.town.level(p)
	return p

func location() -> Vector2:
	var p: Vector3 = game.avatar.position
	return (Vector2(p.x, -p.z) - ORIGIN).rotated(THETA) * Vector2(1., -1.)

func check(ok: bool, description: String):
	if ok: return
	if failures < 8:
		print("Failed ", description, " at ", location(), " elevation ", game.avatar.position.y)
	failures += 1

func treads():
	# Check the exported horizontal stone faces, independently of level().
	var hits := {}
	for tile in game.town.get_children():
		if tile is not MeshInstance3D or not tile.name.begins_with("Tile_"): continue
		var bounds: AABB = tile.mesh.get_aabb()
		if not bounds.grow(21.).has_point(point(8.35, 10.)): continue
		var vertices: PackedVector3Array = tile.mesh.surface_get_arrays(0)[Mesh.ARRAY_VERTEX]
		for i in range(0, vertices.size(), 3):
			var a := vertices[i]
			var b := vertices[i+1]
			var c := vertices[i+2]
			if a.y > 5.49 or a.y < .27 or absf(a.y-b.y) > .001 or absf(a.y-c.y) > .001: continue
			var p := (a+b+c)/3.
			var uv := (Vector2(p.x, -p.z) - ORIGIN).rotated(THETA)
			if absf(uv.x-8.35) > 9.3 or -uv.y < 5.056 or -uv.y > 17.26: continue
			if (b-a).cross(c-a).length() < 5.: continue
			var k := roundi((5.485-p.y)/.168)
			if absf(5.485-k*.168-p.y) < .002: hits[k] = p.y
	for i in 32:
		var v := 5.056 + .343*(i+.5) + (1.228 if i >= 16 else 0.)
		for u in AISLES:
			var p := point(u, v)
			check(absf(p.y-hits.get(i, -1.)-.012) < .003 and game.town.surface(p)==3, "tread "+str(i))
	print("Library mesh risers=", hits.size(), " across ", AISLES.size(), " aisles")

func traverse(u: float, speed: float):
	var start := point(u, 19.)
	var up := Vector3(sin(THETA), 0., -cos(THETA))
	var landing: float = game.travel_to(Vector2(start.x, -start.z), -THETA)
	check(landing >= 0. and landing < .01, "plaza start")
	var worst := 0.
	var steps := 0
	for signum in [1., -1.]:
		var target := 2.85 if signum > 0. else 19.
		while signum * (location().y-target) > .01:
			var d := minf(speed, absf(location().y-target)/dt)
			var old: Vector3 = game.avatar.position
			game.walk(up*signum*d, dt, true)
			var p: Vector3 = game.avatar.position
			worst = maxf(worst, absf(p.y-game.town.level(p)))
			steps += 1
			if old.distance_to(p) < .0001 or steps > 1700:
				check(false, "blocked on stair")
				return
		for i in 18: game.walk(Vector3.ZERO, dt, true)
		check(absf(location().x-u) < .08, "straight travel")
		if signum > 0.:
			check(absf(game.avatar.position.y-5.514) < .01, "upper landing")
			check(not game.clear_segment(game.avatar.position, point(u, .3)), "entry wall")
		else:
			check(absf(game.avatar.position.y-start.y) < .02, "back at plaza")
	check(worst < .115, "vertical smoothing")
	print("Library aisle ", u, " speed=", speed, " round-trip ticks=", steps, " max lag=", snappedf(worst, .001))

func travel():
	# A narrow flower box can fit the query capsule between the two rails.
	# It must not become a travel destination with no possible way out.
	for uv in [Vector2(4.94, 10.), Vector2(11.76, 16.8), Vector2(23., 2.83)]:
		var p := point(uv.x, uv.y)
		var q: Vector3 = game.landing(Vector2(p.x, -p.z), -THETA)
		check(game.town.surface(p)==4 and q.is_finite() and p.distance_to(q)>.4, "travel exclusion")
	for uv in [Vector2(8.35, 11.2), Vector2(22., 5.74)]:
		var p := point(uv.x, uv.y)
		var q: Vector3 = game.landing(Vector2(p.x, -p.z), -THETA)
		check(game.town.surface(p)==3 and p.distance_to(q)<.02, "walkable landing")

func guards():
	var tests := 0
	for v in [5.84, 8.62, 11., 13.73, 16.31]:
		for u in AISLES:
			for side in [-1., 1.]:
				var start := point(u, v)
				var goal := point(u+side*4., v)
				goal.y = start.y
				check(not game.clear_segment(start, goal), "railing")
				tests += 1
	for u in [-2., 20., 23.]:
		var start := point(u, 4.0 if u < 0. else 7.4)
		var goal := point(u, 9.)
		goal.y = start.y
		check(not game.clear_segment(start, goal), "landing guard "+str(u))
	# Exercise both wheel shapes at top speed towards each outer parapet.
	for side in [-1., 1.]:
		var start := point(8.35 + side*6., 9.)
		game.avatar.position = start
		game.heading = -THETA - side*PI/2.
		game.set_wheels(true)
		for i in 40:
			game.avatar.velocity = -game.avatar.basis.z * 9.7
			game.advance(dt)
		var distance: float = side*(location().x-8.35)
		check(distance > 8.2 and distance < 8.7 and absf(start.y-game.avatar.position.y)<.04, "wheel restraint")
		game.set_wheels(false)
	print("Library guard crossings=", tests, " shoulder guards=3 wheel tests=2")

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
	treads()
	for u in AISLES: traverse(u, 1.78)
	traverse(8.35, 5.2)
	travel()
	guards()
	print("Library failures=", failures)
	game.queue_free()
	await create_timer(.2).timeout
	quit(1 if failures else 0)
