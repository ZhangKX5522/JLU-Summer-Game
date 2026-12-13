extends SceneTree
func _initialize():run.call_deferred()
func run():
	var g=load("res://campus.tscn").instantiate()
	root.add_child(g)
	while not g.ready_to_play:await physics_frame
	await physics_frame
	var count=0
	var tested=0
	var failed=0
	g.set_physics_process(false)
	for s in g.street.all:
		count+=1
		var preflight=false
		g.settle=0.
		for offset in [Vector3(0,0,-1.65),Vector3(-1.65,0,.4),Vector3(0,0,1.68),Vector3(-1.5,0,-.56),Vector3(1.4,0,-.57),Vector3(0,0,-1.12)]:
			var pos=s.pos()+s.visual.basis*offset
			pos.y=g.town.level(pos)
			if not g.clear_segment(pos,pos):continue
			g.avatar.position=pos
			g.focus=pos
			g.yaw=atan2(pos.x-s.pos().x,pos.z-s.pos().z)
			g.pitch=-.154
			g.heading=g.yaw
			g.follow(.4)
			g.update_near()
			if g.near==s and g.plan_path(s).size()>0:
				preflight=true
				break
		if not preflight:
			print("Route not selected ",count," ",s.pos())
			failed+=1
			continue
		g.interact()
		var entered=false
		for i in 747:
			g._physics_process(1./60.)
			if g.mode=="ride" or g.mode=="sit" and g.phase>=1.:
				entered=true
				g.interact()
			if g.mode=="walk":break
		if not entered or g.mode!="walk" or not g.hero.transform.is_finite():
			print("Failure ",count," ",s.pos()," ",s.is_bike," ",g.mode," ",g.avatar.position," ",g.message)
			failed+=1
			g.set_wheels(false)
			if g.selected!=null:g.resume_walk()
		else:tested+=1
		if count%40==0:print("Completed ",count," of ",g.street.all.size(),", passed ",tested)
		await physics_frame
	print("Passed ",tested," of ",count,"   Failed ",failed)
	quit(1 if failed else 0)
