extends "check_entrances.gd"
## godot --headless --path game -s "$PWD/tools/check_rixin23.gd" -- --check
## Keep the 2.3 command usable. Test 2.4's north front, its three secondary
## entrances and the adjacent canteen against the actual district tiles.
const CENTRE := Vector2(-326.7,909.)
const ANGLE := deg_to_rad(-9.)
const DINING := Vector2(-229.4,883.5)
const CANTEEN_ANGLE := deg_to_rad(-10.1)

func facade():
	var name_vertices := 0
	var fins := 0
	var corners := 0
	var dining := 0
	var wrong_side := 0
	var bounds := AABB(Vector3(-370.,4.,-967.),Vector3(155.,24.,130.))
	for node in game.town.get_children():
		if not node is MeshInstance3D or not node.name.begins_with("Tile_"): continue
		if not node.mesh.get_aabb().intersects(bounds): continue
		var arr: Array = node.mesh.surface_get_arrays(0)
		var points: PackedVector3Array = arr[Mesh.ARRAY_VERTEX]
		for p in points:
			if not bounds.has_point(p): continue
			var xy_pos := Vector2(p.x,-p.z)
			var local := (xy_pos-CENTRE).rotated(-ANGLE)
			var depth := -local.y-41.1
			if absf(local.x-27.12)<.81 and p.y>10. and absf(depth-2.422)<.06:
				name_vertices+=1
			if p.y>9. and absf(depth-1.462)<.006 and absf(local.x)<14.6:
				fins+=1
			if absf(absf(local.x)-6.12)<.012 and absf(depth-3.0595)<.006 and absf(absf(p.y-7.34)-1.895)<.02:
				corners+=1
			if absf(local.x+28.39)<.85 and p.y>10. and absf(local.y-45.15)<.12:
				wrong_side+=1
			var west := (xy_pos-DINING).rotated(-CANTEEN_ANGLE)
			if absf(west.x)<3. and absf(west.y+36.048)<.008 and absf(p.y-14.33)<.5:
				dining+=1
	check(name_vertices>900,"right wing lettering",Vector3(name_vertices,0,0))
	check(fins>=90,"folded fins",Vector3(fins,0,0))
	check(corners>=6,"screen",Vector3(corners,0,0))
	check(dining>900,"canteen name",Vector3(dining,0,0))
	check(wrong_side<100,"old south lettering still visible",Vector3(wrong_side,0,0))
	print("North facade vertices ",name_vertices," / ",fins," / ",corners," / ",dining)

func street_edge():
	# Two rows of granite balls, four lamps and a clear walking line between
	# every pair of balls. Check the actual capsule rather than point rays.
	for sign_x in [-1.,1.]:
		for i in 21:
			var u: float = sign_x*(19.1+.845*i if i<19 else (17.35 if i==19 else 34.95))
			var v := -50.95-.051*u
			var p := point(CENTRE+Vector2(u,v-.91).rotated(ANGLE))
			var q := point(CENTRE+Vector2(u,v+.91).rotated(ANGLE))
			var gap := i<19 and i%2==1
			check(game.clear_segment(p,q)==gap,"roadside obstacle or gap",p)

func run():
	game=load("res://campus.tscn").instantiate()
	root.add_child(game)
	for i in 120:
		await physics_frame
		if game.ready_to_play: break
	if not game.ready_to_play:
		quit(1)
		return
	game.set_physics_process(false)
	await physics_frame
	facade()
	street_edge()
	for row in [
		["north", Vector2(0.,-41.1),Vector2.UP,2.55,1],
		["west", Vector2(29.8,0.),Vector2.RIGHT,1.91,2],
		["south", Vector2(0.,41.1),Vector2.DOWN,1.91,2],
		["east", Vector2(-29.8,0.),Vector2.LEFT,1.91,2],
	]:
		var centre: Vector2 = CENTRE+row[1].rotated(ANGLE)
		var out: Vector2 = row[2].rotated(ANGLE)
		for offset in [-2.1,0.,2.1]:
			var loc: Vector2 = centre+out.orthogonal()*offset
			for i in row[4]:
				level(row[0],loc+out*(row[3]+.17+i*.34),.16*(row[4]-i))
			stairs(row[0],loc+out*(row[3]+1.31),loc+out*1.47,.16*row[4])
	for offset in [-1.26,1.26]:
		var loc := DINING+Vector2(offset,-35.).rotated(CANTEEN_ANGLE)
		var out := Vector2.UP.rotated(CANTEEN_ANGLE)
		for i in 3:
			level("dining",loc+out*(2.93+i*.34),.14*(3-i))
		stairs("dining",loc+out*4.58,loc+out*2.22,.42)
	print("Rixin and canteen entries, samples=",samples," ticks=",ticks," errors=",errors)
	game.queue_free()
	await create_timer(.2).timeout
	quit(1 if errors else 0)
