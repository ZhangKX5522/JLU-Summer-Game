extends SceneTree

const BIKE := preload("res://street/bike.gd")
const SEAT := preload("res://street/bench.gd")

var faults := 0

func _initialize() -> void:
	call_deferred("check")

func verify(ok: bool, description: String) -> void:
	if not ok:
		faults += 1
		if faults < 10:
			push_error(description)

func check() -> void:
	var wheel: Mesh
	var oak: Mesh
	var coat: Material
	for i in 40:
		var cycle := BIKE.new()
		root.add_child(cycle)
		cycle.position = Vector3(i * 2, 0, 3)
		cycle.rotation.y = float(i) / 7.0
		if i == 0:
			wheel = cycle._front.mesh
			coat = wheel.surface_get_material(0)
			verify(coat.albedo_texture.get_width() == 1024, "Missing paint texture")
			verify(coat.roughness_texture == coat.metallic_texture, "Expected packed ORM")
		verify(cycle._front.mesh == wheel and cycle._rear.mesh == wheel, "Wheel copy")
		for k in 16:
			var phase := TAU * k / 16.0
			var steer := .42 * sin(phase)
			cycle.roll(phase * 2.4, phase, steer, k == 0)
			var expected := Vector3(.133, .306 + .167 * cos(phase), .062 - .167 * sin(phase))
			var actual := cycle.to_local(cycle._right.to_global(Vector3(0, .018, 0)))
			verify(actual.distance_to(expected) < .0001, "Right pedal offset")
			verify(cycle._left.global_basis.y.distance_to(Vector3.UP) < .0001, "Left pedal pitch")
			verify(cycle._right.global_basis.y.distance_to(Vector3.UP) < .0001, "Right pedal pitch")
			expected = Vector3(0, .34, -.416) + Vector3(0, 0, -.124).rotated(Vector3.UP, steer)
			verify(cycle.to_local(cycle._front.global_position).distance_to(expected) < .0001, "Steering angle")
			verify(is_equal_approx(cycle._stand.rotation.x, 0.0 if k == 0 else -1.34), "Stand angle")
	for i in 80:
		var bench := SEAT.new()
		root.add_child(bench)
		bench.position = Vector3(i * 3, 0, -3)
		var wood: Mesh = bench.get_node("Lake_Bench/Oak").mesh
		if i == 0:
			oak = wood
			verify(wood.surface_get_material(0) == coat, "Unexpected bench material")
		verify(wood == oak, "Seat copy")
	print("40 cycles / 80 benches / 640 crank poses. Failed checks = ", faults)
	quit(1 if faults else 0)
