extends SceneTree
## Offline survey of paved shoulders, stairs and clear walkways. Output in
## game X, -Z coordinates, one metre per column/row with X starting at -1450.
const OUT="res://../qa/v35/patrol/"
func _initialize():
	if "--check" not in OS.get_cmdline_user_args():quit(2)
	else:run.call_deferred()

func run():
	var g=load("res://campus.tscn").instantiate()
	root.add_child(g)
	while not g.ready_to_play:await physics_frame
	g.set_physics_process(false)
	var query:=PhysicsShapeQueryParameters3D.new()
	query.shape=CapsuleShape3D.new()
	query.shape.radius=.7
	query.shape.height=1.8
	query.collision_mask=3
	var space=g.get_world_3d().direct_space_state
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(OUT))
	var file:=FileAccess.open(OUT+"clearance.bin",FileAccess.WRITE)
	for y in 1340:
		var row:=PackedByteArray()
		row.resize(1750)
		for i in row.size():
			var p:=Vector3(i-1450,0,-y)
			var kind:int=g.town.surface(p)
			if kind==2 or kind==3:
				p.y=g.town.level(p)
				query.transform.origin=p+Vector3.UP*1.04
				if g.town.step_level(p)!=0. or not space.intersect_shape(query,1).is_empty():kind=9
			row[i]=kind
		file.store_buffer(row)
	file.close()
	print("Patrol survey OK")
	g.free()
	quit()
