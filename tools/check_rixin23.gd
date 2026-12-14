extends "check_entrances.gd"
## godot --headless --path game -s "$PWD/tools/check_rixin23.gd" -- --check
## Use the live model tiles, ground sampler, collision shape and avatar capsule.
const CENTRE := Vector2(-326.7,909.)

func facade():
	var name_vertices := 0
	var fins := 0
	var corners := 0
	var bounds := AABB(Vector3(-354.,4.,-961.),Vector3(65.,20.,16.))
	for node in game.town.get_children():
		if not node is MeshInstance3D or not node.name.begins_with("Tile_"): continue
		if not node.mesh.get_aabb().intersects(bounds): continue
		var arr: Array = node.mesh.surface_get_arrays(0)
		var points: PackedVector3Array = arr[Mesh.ARRAY_VERTEX]
		for p in points:
			if not bounds.has_point(p): continue
			var local := (Vector2(p.x,-p.z)-CENTRE).rotated(-B)
			var depth := -local.y-43.9
			if local.x>27.5 and local.x<29.4 and p.y>10. and absf(depth-1.25)<.11:
				name_vertices+=1
			if p.y>10. and absf(depth-1.727)<.01 and absf(local.x-4.)<14.6:
				fins+=1
			if absf(absf(local.x-4.)-6.12)<.01 and absf(depth-3.0595)<.006 and absf(absf(p.y-7.023)-1.705)<.02:
				corners+=1
	check(name_vertices>900,"right wing lettering",Vector3(name_vertices,0,0))
	check(fins>170,"folded fins",Vector3(fins,0,0))
	check(corners>=6,"screen",Vector3(corners,0,0))
	print("Rixin mesh checks ",name_vertices," / ",fins," / ",corners)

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
	for row in [
		["front",Vector2(4.,-43.9),Vector2.UP,2.55],
		["side",Vector2(30.2,0.),Vector2.RIGHT,2.55],
		["back",Vector2(0.,43.9),Vector2.DOWN,1.91],
		["flank",Vector2(-30.2,0.),Vector2.LEFT,1.91],
	]:
		var centre: Vector2 = CENTRE+row[1].rotated(B)
		var out: Vector2 = row[2].rotated(B)
		for offset in [-2.1,0.,2.1]:
			var loc: Vector2 = centre+out.orthogonal()*offset
			level(row[0],loc+out*(row[3]+.51),.16)
			level(row[0],loc+out*(row[3]+.17),.32)
			stairs(row[0],loc+out*(row[3]+1.31),loc+out*1.47,.32)
	print("Rixin entries, samples=",samples," ticks=",ticks," errors=",errors)
	game.queue_free()
	await create_timer(.2).timeout
	quit(1 if errors else 0)
