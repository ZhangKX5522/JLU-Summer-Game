extends SceneTree
## godot --headless --path game -s "$PWD/tools/check_entrances.gd" -- --check
## Metric checkpoints in Blender XY. Send every intermediate movement through
## the live avatar. Only the first approach of each run is positioned directly.
const Grade = preload("res://world/grade.gd")
const LAW := Vector2(-606.08, 953.97)
const YIFU := Vector2(-902.6, 795.2)
const HALL := Vector2(-663.5, 714.6)
const A := deg_to_rad(-100.)
const B := deg_to_rad(171.)
var game
var errors := 0
var samples := 0
var ticks := 0
var lag := 0.
var dt := 1. / Engine.physics_ticks_per_second

func _initialize():
	run.call_deferred()

func xy() -> Vector2:
	var p: Vector3 = game.avatar.position
	return Vector2(p.x, -p.z)

func point(p: Vector2) -> Vector3:
	var q := Vector3(p.x, 0., -p.y)
	q.y = game.town.level(q)
	return q

func check(ok: bool, what: String, pos: Vector3):
	if ok: return
	if errors < 20: print("Failed ", what, " at ", pos)
	errors += 1

func level(label: String, p: Vector2, h: float):
	var q := point(p)
	var y := q.y - Grade.at(q)
	check(absf(y-h-.012)<.026 and game.town.surface(q)==3, "%s expected %.3f contact %.3f"%[label,h+.012,y], q)
	samples += 1

func start_at(p: Vector2, label: String):
	game.set_wheels(false)
	game.avatar.position = point(p)
	game.avatar.velocity = Vector3.ZERO
	check(game.clear_segment(game.avatar.position, game.avatar.position), label+" blocked start", game.avatar.position)

func go(p: Vector2, speed: float, label: String, wheels := false) -> bool:
	var start := xy()
	var delta := p-start
	var n := ceili(delta.length()/(dt*speed))
	for i in n:
		var target := start.lerp(p, float(i+1)/n)
		var d := (target-xy())/dt
		var velocity := Vector3(d.x, 0., -d.y)
		if wheels:
			game.avatar.rotation.y = atan2(-d.x, d.y)
			game.avatar.velocity = velocity
			game.advance(dt)
		else:
			game.walk(velocity, dt, true)
		var after: Vector3 = game.avatar.position
		ticks += 1
		var error := absf(after.y-game.town.level(after))
		lag = maxf(lag, error)
		if error > .175 or xy().distance_to(target) > .009:
			check(false, "%s obstructed or lag %.3f"%[label,error], after)
			return false
	return true

func settle(at: Vector2, label: String):
	for i in 16: game.walk(Vector3.ZERO, dt, true)
	check(game.avatar.position.distance_to(point(at))<.012, label+" contact", game.avatar.position)

func stairs(label: String, approach: Vector2, top: Vector2, height: float, door: bool = true):
	start_at(approach, label)
	level(label, top, height)
	if not go(top, 1.78, label): return
	settle(top,label)
	if door:
		var step := approach.direction_to(top)
		var beyond := point(top+step*5.)
		beyond.y = game.avatar.position.y
		check(not game.clear_segment(game.avatar.position, beyond), label+" door sweep", beyond)
		# Keep walking into the door for just over four metres. Its sweep and
		# the physical capsule must agree before we turn around and descend.
		for i in ceili(4.3/(2.4*dt)):
			game.walk(Vector3(step.x,0.,-step.y)*2.4, dt, true)
		var distance := (xy()-top).dot(step)
		check(distance>.1 and distance<4.1, label+" door stop", game.avatar.position)
		check(absf(game.avatar.position.y-point(top).y)<.06, label+" door floor", game.avatar.position)
	if go(approach, 5.2, label): settle(approach,label)

func dingxin():
	for side in [-1.,1.]:
		var bottom := .115 if side<0. else .075
		for x in [-2.,0.,2.]:
			for i in 22:
				var d := 39.5-.38*(i+.5)-(.94 if i>=11 else 0.)
				level("Dingxin tread "+str(i), Vector2(x,213.+side*d),lerpf(bottom,3.3,(i+1)/22.))
			stairs("Dingxin "+str(side),Vector2(x,213.+side*42.),Vector2(x,213.+side*24.85),3.30)
		# Flag plinth approached from both sides of the three masts.
		for i in 3:
			level("Flag plinth", Vector2(2.5,136.+side*(3.-.255*(i+.5))),.265+i*.18)
		stairs("Flag plinth", Vector2(2.5,136.+side*4.), Vector2(2.5,136.+side*.6), .625, false)
	stairs("Dingxin east library",Vector2(-94.,223.9),Vector2(-88.9,223.9),.273)
	print("Dingxin straight runs, errors=",errors)

func drive():
	# Run both directions from the south square, through both curved
	# ramps and between the columns. The bike wheel capsules rotate with
	# the actual tangent. The curve stays below the two 2.55 m shoulders.
	var line := PackedVector2Array([Vector2(-47.35,257.)])
	for side in [-1.,1.]:
		for k in 73:
			var t := float(72-k if side<0 else k)*PI/144.
			line.append(Vector2(side*(13.35+34.*sin(t)),237.84+16.2*(1.-cos(t))))
	line.append(Vector2(47.35,257.))
	for direction in 2:
		if direction: line.reverse()
		start_at(line[0],"Arc drive")
		game.set_wheels(true)
		var previous := .075
		for i in range(1,line.size()):
			if not go(line[i], 6., "Arc drive", true): break
			var q := point(line[i])
			var h := q.y-Grade.at(q)-.012
			var slope := h-previous
			if i>1 and i<line.size()-1:
				check(absf(slope)<.11 and (slope>=-.007 if i<=73 else slope<=.007), "Arc height continuity",q)
			if i in [73,74]: level("Arc summit",line[i],3.30)
			previous = h
		game.set_wheels(false)
		settle(line[-1],"Arc base")
	print("Ramp traversals, errors=",errors)

func law():
	for entry in [
		["Law east",Vector2(0.,-14.61),Vector2.UP,4.12,.455,4,.698],
		["Law library",Vector2(0.,14.61),Vector2.DOWN,2.68,.405,3,.541],
		["Law B",Vector2(-81.31,-10.),Vector2.LEFT,1.94,.41,4,.72],
	]:
		var origin := LAW+Vector2(entry[1]).rotated(A)
		var out := Vector2(entry[2]).rotated(A)
		for i in entry[5]:
			level(entry[0],origin+out*(entry[3]+(i+.5)*entry[4]),lerpf(entry[6],.082,float(i)/entry[5]))
		for offset in [-2.,0.,2.]:
			var center: Vector2 = origin+out.orthogonal()*offset
			stairs(entry[0],center+out*(entry[3]+entry[4]*entry[5]+1.3),center+out*1.56,entry[6])
	print("Law A / B, errors=",errors)

func yifu():
	for row in [
		["Yifu west", YIFU,Vector2(-12.99,-6.12),Vector2.LEFT,3.51,4],
		["Yifu north",YIFU,Vector2(-3.4,38.2),Vector2.DOWN,2.2,4],
		["Yifu east",YIFU,Vector2(25.955,-16.91),Vector2.RIGHT,2.12,4],
		["Yifu library",HALL,Vector2(0.,-32.74),Vector2.UP,2.63,4],
		["Yifu lecture hall",HALL,Vector2(29.29,-15.86),Vector2.RIGHT,1.98,3],
	]:
		var origin: Vector2 = row[1]+Vector2(row[2]).rotated(B)
		var out := Vector2(row[3]).rotated(B)
		var n: int = row[5]
		for i in n: level(row[0],origin+out*(row[4]+(i+.5)*.34),.16*(n-i))
		stairs(row[0],origin+out*(row[4]+.34*n+1.61),origin+out*1.50,.16*n)
	var passage := YIFU+Vector2(27.,15.34).rotated(B)
	var entry := YIFU+Vector2(18.,15.34).rotated(B)
	stairs("Yifu service passage",passage,entry,.64,false)
	# Follow the actual tiled approaches from the sidewalks past the lawns.
	for line in [
		[Vector2(-63.,50.), Vector2(-63.,-6.12), Vector2(-22.,-6.12)],
		[Vector2(-66.,-91.),Vector2(-66.,-59.),Vector2(-15.7,-59.),Vector2(-15.7,-51.)],
		[Vector2(-1.1,-90.3),Vector2(-1.1,-51.)],
		[Vector2(63.,-16.91),Vector2(34.,-16.91)]
	]:
		for j in range(1,line.size()):
			var a: Vector2 = YIFU+line[j-1].rotated(B)
			var b: Vector2 = YIFU+line[j].rotated(B)
			var n := ceili(a.distance_to(b)/.25)
			for i in n+1:
				var q := point(a.lerp(b,float(i)/n))
				check(game.town.surface(q)==3 and absf(q.y)<.23, "Yifu tiled connection",q)
				samples += 1
	print("Yifu doors and paths, errors=",errors)

func older_facades():
	var kuang := Vector2(-570.56,1151.03)
	for i in 31:
		var p := kuang+Vector2(0.,-26.47+12.94*(i+.5)/31.).rotated(A)
		level("Kuang tread "+str(i),p,5.15*(i+1)/31.)
	stairs("Kuang",kuang+Vector2(0.,-28.).rotated(A),kuang+Vector2(0.,-11.96).rotated(A),5.15)
	# The short flights end directly at the glazing. Verify the last tread
	# with a point probe and stop the capsule a radius short of the door.
	for row in [
		["Wang",Vector2(-702.51,1172.05),A,Vector2(0.,35.85),Vector2.DOWN,.55,1.8,4],
		["Lv",Vector2(-629.57,863.48),A,Vector2(5.23,-16.47),Vector2.UP,.72,2.94,5],
		["Dongrong",Vector2(-1055.59,1236.19),deg_to_rad(146.5),Vector2(-25.33,94.59),Vector2.DOWN,.48,2.36,3],
		["Exchange",Vector2(-1055.59,1236.19),deg_to_rad(146.5),Vector2(54.17,3.58+43.54),Vector2.RIGHT,.51,2.03,3]
	]:
		var origin: Vector2 = row[1]+row[3].rotated(row[2])
		var out: Vector2 = row[4].rotated(row[2])
		var n: int = row[7]
		for i in n:
			level(row[0],origin+out*(row[6]*(i+.5)/n),row[5]*(n-i)/n)
		var top := origin+out*.81
		var approach: Vector2 = origin+out*(row[6]+.88)
		start_at(approach,row[0])
		if not go(top,1.78,row[0]): continue
		settle(top,row[0])
		for i in 24: game.walk(Vector3(-out.x,0.,out.y)*2.4,dt,true)
		var stop := (xy()-origin).dot(out)
		check(stop>.18 and stop<.68,row[0]+" door distance "+str(stop),game.avatar.position)
		if go(approach,2.1,row[0]): settle(approach,row[0])
	print("Older facades, errors=",errors)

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
	dingxin()
	drive()
	law()
	yifu()
	older_facades()
	print("Entrances samples=",samples," motion ticks=",ticks," max lag=",snappedf(lag,.001)," errors=",errors)
	game.queue_free()
	await create_timer(.2).timeout
	quit(1 if errors else 0)
