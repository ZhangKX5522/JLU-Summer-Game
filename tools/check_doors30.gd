extends SceneTree
const Doors=preload("res://interiors/doors.gd")
func _initialize():
	run.call_deferred()
func run():
	var g=load("res://campus.tscn").instantiate()
	root.add_child(g)
	while not g.ready_to_play:await physics_frame
	g.set_physics_process(false)
	var errors:=0
	for title in Doors.SITES:
		var site=Doors.SITES[title]
		var angle=deg_to_rad(site[4])
		var delta=g.travel_to(Doors.threshold(site),angle)
		var p:Vector3=g.avatar.position
		var view=-Basis(Vector3.UP,angle).z
		var probe=PhysicsRayQueryParameters3D.create(p+Vector3.UP*1.3,p+Vector3.UP*1.3+view*12.,1)
		var hit=g.get_world_3d().direct_space_state.intersect_ray(probe)
		var d=hit.position.distance_to(probe.from) if hit else -1.
		print(title,"  ",p,"  shift ",delta,"  door ",Doors.nearby(g),"  face ",d,"m")
		if delta<0. or delta>.05 or d<.28 or d>3. or Doors.nearby(g)!=title:errors+=1
		g.avatar.position=p-view*5.
		if Doors.nearby(g)!="":errors+=1
	print("Doors ",Doors.SITES.size()," failures ",errors)
	quit(int(errors>0))
