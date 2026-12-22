extends SceneTree
## Test continuous lane clearance and every contact patch of service carts.
const Roads=preload("res://after/roads.gd")

func _initialize():
	if "--check" not in OS.get_cmdline_user_args():quit(2)
	else:run.call_deferred()

func run():
	var g=load("res://campus.tscn").instantiate()
	g.waiting_for_intro=true
	g.session=preload("res://after/session.gd").new()
	g.session.start(false)
	root.add_child(g)
	while not g.ready_to_play:await physics_frame
	g.set_physics_process(false)
	g.trip=preload("res://after/ride.gd").new()
	g.trip.setup(g)
	await physics_frame
	var query:=PhysicsShapeQueryParameters3D.new()
	var body:=CapsuleShape3D.new()
	body.radius=.8
	body.height=1.85
	query.shape=body
	query.collision_mask=3
	var space:=root.world_3d.direct_space_state
	var failed:=0
	var sampled:=0
	var distance:=0.
	var drivers:=0
	var cart:=BoxShape3D.new()
	cart.size=preload("res://after/fleet_cart.gd").SIZE
	for line in preload("res://after/roads_campus.gd").lines():
		var path:Curve2D=line[0]
		print(line[3])
		query.shape=cart if line[4] else body
		var length:=path.get_baked_length()
		drivers+=line[1]
		distance+=length
		var mismatches:=0
		var last:=""
		var previous:=0.
		for i in ceili(path.get_baked_length()*3):
			sampled+=1
			var q:Vector2=path.sample_baked(i/3.)
			var p:=Vector3(q.x,0,-q.y)
			p.y=g.town.level(p)
			query.transform.origin=p+Vector3.UP*1.
			var kind:=Roads.kind(g.town,p)
			if line[4]:
				var tangent:=path.sample_baked(fposmod(i/3.-.36,length)).direction_to(path.sample_baked(fposmod(i/3.+.36,length)))
				query.transform.basis=Basis.looking_at(Vector3(tangent.x,0.,-tangent.y))
				for x in [-.553,.553]:
					for z in [-.81,.81]:
						var patch:=p+query.transform.basis*Vector3(x,0,z)
						if g.town.surface(patch)!=2:kind="tyre"
			if not space.intersect_shape(query,1).is_empty():kind="obstruction"
			if i>0 and absf(p.y-previous)>.09:kind="step"
			previous=p.y
			if kind!="road":
				mismatches+=1
				if last!=kind:print("  ",kind," ",p)
			last=kind
		print("route ",path.get_baked_length()," issues ",mismatches)
		failed+=mismatches
	print("drivers ",drivers,", metres ",distance,", samples ",sampled,", issues ",failed)
	g.queue_free()
	await process_frame
	quit(int(failed>0))
