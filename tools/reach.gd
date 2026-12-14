extends SceneTree
var g
func _initialize():run.call_deferred()
func run():
	g=load("res://campus.tscn").instantiate()
	root.add_child(g)
	while not g.ready_to_play:await physics_frame
	await physics_frame
	var bad=0
	var tested=0
	var ok=0
	var bikes=0
	var j=0
	for s in g.street.all:
		j+=1
		if s.is_bike:bikes+=1
		var a=s.onto()
		# The stepped seats share the district collider. Always test that
		# collider, even when bypassing a freestanding bench's own body.
		var exclude:Array[RID]=[]
		if s.body:exclude.append(s.body.get_rid())
		if not g.clear_segment(a,a,exclude):
			print("BLOCKED ",j," ",s.is_bike," ",s.pos())
			bad+=1
			continue
		var usable=false
		for off in [Vector3(0,0,-1.45),Vector3(-1.19,0,.42),Vector3(.0,0,1.6),Vector3(-1.5,0,-.56),Vector3(1.4,0,-.57)]:
			var p=s.pos()+s.visual.basis*off
			p.y=g.town.level(p)
			if not g.clear_segment(p,p):continue
			g.avatar.position=p
			g.heading=s.heading()
			if g.plan_path(s).size()>0:
				usable=true
				break
		if usable:ok+=1
		else:
			print("NO ROUTE ",j," ",s.is_bike," ",s.pos()," ",a)
			bad+=1
		tested+=1
	print("Reachable ",ok," / ",g.street.all.size(),", bikes ",bikes,", no route ",bad)
	quit(bad)
