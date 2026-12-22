extends RefCounted
## Layout XY is world (X, -Z). Bridge each gate opening along the line of
## the railings. Keep the forecourts and streets beyond the gates accessible.
## Synchronized with Blender tools/boundary28.py from tools/perimeter27.py.

const BEGIN := 32.0
const FAR := 72.5
const OUTLINE := [
	Vector2(182.35, 0), Vector2(190, -7), Vector2(286, -14), Vector2(323, 21),
	Vector2(342, 40), Vector2(356, 56), Vector2(308, 386), Vector2(257, 748),
	Vector2(253.5, 769), Vector2(224, 983), Vector2(220.8, 1005), Vector2(202.1, 1128),
	Vector2(193, 1150), Vector2(177, 1168), Vector2(147, 1177), Vector2(111, 1140),
	Vector2(76, 1133), Vector2(-21, 1120), Vector2(-56, 1121), Vector2(-56, 1267),
	Vector2(-308, 1269), Vector2(-497, 1281), Vector2(-742, 1278), Vector2(-790, 1272),
	Vector2(-802, 1273), Vector2(-833, 1273.6), Vector2(-874, 1282), Vector2(-1084, 1302),
	Vector2(-1192, 1377), Vector2(-1243, 1419.3), Vector2(-1256.594, 1399.84), Vector2(-1528.461, 984.985),
	Vector2(-1523, 966), Vector2(-1392, 878), Vector2(-1371, 864), Vector2(-1230, 770),
	Vector2(-1190, 746), Vector2(-1070, 668), Vector2(-1047, 653), Vector2(-1000, 622),
	Vector2(-919, 575), Vector2(-899, 575), Vector2(-862, 605), Vector2(-842, 623),
	Vector2(-816, 584), Vector2(-805, 569), Vector2(-764, 568), Vector2(-560, 559),
	Vector2(-493, 552), Vector2(-467, 551), Vector2(-399, 545), Vector2(-340, 542),
	Vector2(-311, 536), Vector2(-404, 496), Vector2(-404, 469), Vector2(-408, 285),
	Vector2(-406, -15), Vector2(-299, -13), Vector2(-277, -13), Vector2(-189, -10),
	Vector2(-182.35, 0),
]

var _ring := PackedVector2Array(OUTLINE)
var _at := Vector2.INF
var _signed := 0.
var _normal := Vector3.ZERO
var _feet := PackedVector2Array()
var _closest := Vector2.ZERO

func _init():
	_feet.resize(_ring.size())

func _sample(p: Vector3) -> void:
	var q := Vector2(p.x, -p.z)
	if q == _at:
		return
	_at = q
	var best := INF
	var index := 0
	# A finite diagonal ray can hit a perimeter vertex exactly and classify
	# a point deep inside the stadium as outside. Count horizontal crossings
	# with half-open Y intervals, so two adjacent edges share one endpoint.
	var inside := false
	for i in _ring.size():
		var a := _ring[i-1]
		var b := _ring[i]
		if (a.y > q.y) != (b.y > q.y):
			var cut := a.x + (q.y-a.y)*(b.x-a.x)/(b.y-a.y)
			if q.x < cut:inside = not inside
		var foot := Geometry2D.get_closest_point_to_segment(q, a, b)
		_feet[i] = foot
		var d2 := q.distance_squared_to(foot)
		if d2 < best:
			index = i
			best = d2
	_closest = _feet[index]
	_signed = -sqrt(best) if inside else sqrt(best)
	var n := q - _closest if inside else _closest - q
	if best < .000001:
		n = -(_ring[index] - _ring[index-1]).orthogonal()
	elif _signed > 0.:
		# Blend only the steering direction at re-entrant corners. The actual
		# signed distance and emergency limit always use the closest segment.
		n = Vector2.ZERO
		for foot in _feet:
			var delta := foot - q
			var gap := delta.length() - _signed
			if gap < 6.:
				n += delta * (1. - smoothstep(0., 6., gap))
	_normal = Vector3(n.x, 0., -n.y).normalized()

func distance_out(p: Vector3) -> float:
	_sample(p)
	return _signed

func inward(p: Vector3) -> Vector3:
	_sample(p)
	return _normal

func strength(p: Vector3) -> float:
	return smoothstep(BEGIN, FAR, distance_out(p))

func guide(p: Vector3, velocity: Vector3, flying: bool) -> Vector3:
	var weight := strength(p)
	if weight <= 0.:
		return velocity
	var outward := -velocity.dot(_normal)
	var side := Vector3(_normal.z, 0., -_normal.x)
	# A head-on approach peels into a gentle right-hand arc. An explicit
	# strafe or a retreat takes priority. Leave hovering and braking intact.
	var drift := maxf(0., outward - absf(velocity.dot(side))*2.5)
	var v := velocity + side * drift * weight * (.56 if flying else .28)
	var wind := smoothstep(BEGIN + 14., FAR, _signed)
	var return_speed := minf(3.8 if flying else 1.4, Vector2(velocity.x, velocity.z).length()*.45)
	v += _normal * maxf(0., minf(outward, outward*weight) + return_speed*wind)
	return v

func limit(p: Vector3) -> Vector3:
	if distance_out(p) <= FAR:
		return p
	# Fallback after contact sliding or a discontinuous position update.
	var q := Vector2(p.x, -p.z)
	q = _closest + (q - _closest).limit_length(FAR - .002)
	return Vector3(q.x, p.y, -q.y)
