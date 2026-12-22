extends SceneTree
## Run headless. Test the same ground and flight velocity field without
## constructing the school or placing obstacles in the way of the probes.
const Boundary = preload("res://world/campus_boundary.gd")
const Atlas = preload("res://ui/atlas.gd")
var boundary := Boundary.new()
var failures := 0
var peak := 0.
var sweeps := 0

func check(ok: bool, message: String):
	if not ok:
		failures += 1
		if failures <= 8:
			push_error(message)

func push_out(p: Vector3, outward: Vector3, speed: float):
	var flying := speed > 10.
	var wanted := outward * speed + Vector3.UP * 2.
	sweeps += 1
	# Stress the soft guide alone at a slower rate than the game's physics.
	for step in 240:
		var v := boundary.guide(p, wanted, flying)
		check(v.y == wanted.y, "Vertical input changed")
		check(boundary.guide(p, Vector3.ZERO, flying) == Vector3.ZERO, "Drift at rest")
		p += v * .05
		var d := boundary.distance_out(p)
		peak = maxf(peak, d)
		if d < 0.:
			break
		if d > Boundary.FAR:
			check(false, "Outward motion reached the emergency limit at " + str(p))
			break

func _init():
	# Reproduce the southwest stadium entrance from the 60 Hz walk sweep.
	var axis:=Vector2(1.,1.).normalized().rotated(deg_to_rad(-10.4))
	var door:=Vector2(-325.4,717.)+Vector2(62.,87.).rotated(deg_to_rad(-10.4))-axis.orthogonal()*1.84
	for count in [120,121,240]:
		for step in range(count+1):
			var pt:Vector2=(door+axis*3.6).lerp(door-axis*4.2,float(step)/count)
			var location:=Vector3(pt.x,0,-pt.y)
			check(boundary.distance_out(location)<0. and boundary.limit(location)==location,"SW gate jump")
	for item in Atlas.NAMES:
		for index in [1, 3]:
			var p := Vector3(item[index], 0., -item[index+1])
			check(boundary.distance_out(p) <= Boundary.BEGIN, str(item[0], " outside map"))
	for i in Boundary.OUTLINE.size():
		var a: Vector2 = Boundary.OUTLINE[i-1]
		var b: Vector2 = Boundary.OUTLINE[i]
		var n := a.direction_to(b).orthogonal()
		var outward := Vector3(n.x, 0., -n.y)
		for t in [0., .5, 1.]:
			var xy := a.lerp(b, t)
			var base := Vector3(xy.x, 14., -xy.y)
			check(absf(boundary.distance_out(base)) < .002, "Offset on wall " + str(i))
			var close := base + outward * (Boundary.BEGIN - .01)
			check(boundary.guide(close, outward, true) == outward, "Wind in the free zone")
			var cap := boundary.limit(base + outward * 1024.)
			check(cap.y == base.y and boundary.distance_out(cap) <= Boundary.FAR, "Invalid recovery")
			for speed in [5.2, 9.7, 28.]:
				push_out(base + outward * 38., outward, speed)
	# At the northwest gate a straight outward approach should arc right.
	var gate := Vector3(0., 5., Boundary.FAR - 1.)
	var back := boundary.inward(gate)
	var turn := boundary.guide(gate, Vector3.BACK * 28., true)
	check(turn.x < 0. and turn.z < 0., "No turning force outside northwest gate")
	check(boundary.guide(gate, back, true) == back, "Wind opposes return")
	print("Map pins and look targets: ", Atlas.NAMES.size()*2, " sweeps: ", sweeps,
		" peak: ", peak, " m, errors: ", failures)
	quit(1 if failures else 0)
