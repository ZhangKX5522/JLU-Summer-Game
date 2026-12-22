extends SceneTree
## Export actual town surface codes and physical clearance for planning.
const Roads=preload("res://after/roads.gd")

func _initialize():
	if "--check" not in OS.get_cmdline_user_args():quit(2)
	else:run.call_deferred()

func run():
	var g=load("res://campus.tscn").instantiate()
	root.add_child(g)
	while not g.ready_to_play:await physics_frame
	var query:=PhysicsShapeQueryParameters3D.new()
	var body:=CapsuleShape3D.new()
	body.radius=.8
	body.height=1.85
	query.shape=body
	query.collision_mask=3
	var space:=root.world_3d.direct_space_state
	var failed:=0
	for path in [Roads.loop(Roads.FIELD,false),Roads.loop(Roads.FIELD,true),Roads.loop(Roads.DINING,false),Roads.loop(Roads.DINING,true),Roads.hupan()]:
		var mismatches:=0
		var last:=""
		var previous:=0.
		for i in ceili(path.get_baked_length()*3):
			var q:Vector2=path.sample_baked(i/3.)
			var p:=Vector3(q.x,0,-q.y)
			p.y=g.town.level(p)
			query.transform.origin=p+Vector3.UP*1.
			var kind:=Roads.kind(g.town,p)
			if not space.intersect_shape(query,1).is_empty():kind="obstruction"
			if i>0 and absf(p.y-previous)>.09:kind="step"
			previous=p.y
			if kind!="road":
				mismatches+=1
				if last!=kind:print("  ",kind," ",p)
			last=kind
		print("route ",path.get_baked_length()," issues ",mismatches)
		failed+=mismatches
	if not "--grid" in OS.get_cmdline_user_args():
		g.queue_free()
		await process_frame
		quit(int(failed>0))
		return
	var dir:=ProjectSettings.globalize_path("res://../qa/v33/traffic/")
	DirAccess.make_dir_recursive_absolute(dir)
	var file:=FileAccess.open(dir+"grid.csv",FileAccess.WRITE)
	for y in range(580,980):
		var cols:=PackedStringArray()
		for x in range(-445,-20):
			var p:=Vector3(x,0,-y)
			var code:int=g.town.surface(p)
			if code in [1,2,3]:
				p.y=g.town.level(p)
				query.transform.origin=p+Vector3.UP*1.
				if not space.intersect_shape(query,1).is_empty():code=-code
			cols.append(str(code))
		file.store_csv_line(cols)
	file.close()
	g.queue_free()
	await process_frame
	quit()
