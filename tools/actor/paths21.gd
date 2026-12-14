extends SceneTree
## Search flat paved corridors around the game's map pins. Run by hand after
## changes to the district bake. The generated table is inspected, then copied
## into routes.gd. The game itself does not run this search.
const Atlas=preload("res://ui/atlas.gd")
const SITES={
	"bike":[41,6,1,22,17,15,52,20,53,27,24,19],
	"campus":[0,23,54,41,30,31,6,1,15,17,19,20,21,22,35,32,42,37,29,28,34,13,14,16,7,11],
	"dining":[12,24,25,26,27],
	"home":[2,57,58,59,60,61,62,63,64,65,66,67,68,69,70,72,74,77],
	"leisure":[3,5,33,55,18,45,47]
}
var game
var shape=CylinderShape3D.new()
var query=PhysicsShapeQueryParameters3D.new()
var space
var rng=RandomNumberGenerator.new()
var used=[]
var bike:bool
var clearance:float
func _initialize():run.call_deferred()
func point(p:Vector2)->Vector3:return Vector3(p.x,0.,-p.y)
func free_at(p:Vector2)->bool:
	if p.distance_to(Vector2(-1067.797,1023.844))<13.:return false
	var v=point(p)
	if game.town.surface(v) not in ([2] if bike else [3]):return false
	v.y=game.town.level(v)
	query.transform=Transform3D(Basis.IDENTITY,v+Vector3.UP*1.1)
	if not space.intersect_shape(query,1).is_empty():return false
	for pair in used:
		if Geometry2D.get_closest_point_to_segment(p,pair[0],pair[1]).distance_squared_to(p)<pow(pair[2]+clearance,2.):return false
	return true

func height(p:Vector2)->float:
	return game.town.level(point(p))

func span(p:Vector2,f:Vector2,r:float)->float:
	var step:=1.3 if bike else .95
	var n:=Vector2(f.y,-f.x)
	var count:=0
	var h=height(p)
	for i in (84 if bike else 54):
		var q=p+f*(i*step)
		if not free_at(q):break
		if absf(height(q)-h)>.072:break
		h=height(q)
		var valid:=true
		for s in [-1.,1.]:
			var edge=q+n*(r*s)
			if game.town.surface(point(edge)) not in ([2] if bike else [3]):valid=false;break
			if absf(height(edge)-h)>.08:valid=false;break
		if not valid:break
		count+=1
	return maxf(0.,step*(count-1)-r-.55)

func route(id:int,kind:String)->void:
	bike=kind=="bike"
	var site=Atlas.NAMES[id]
	var start=Vector2(site[1],site[2])
	var goal:=68. if bike else 36.
	var best:=[]
	var score:=0.
	for radius in ([3.1,2.6] if bike else [1.59,.83,.54]):
		clearance=radius+(.87 if bike else (1.4 if radius>1. else .86))
		shape.radius=clearance
		for i in (940 if bike else 420):
			var p=start+Vector2.from_angle(rng.randf()*TAU)*rng.randf_range(0.,63. if bike else 27.)
			if not free_at(p):continue
			var f=Vector2.from_angle(PI*rng.randf())
			for j in 2:
				var a=span(p,f,radius)
				var b=span(p,-f,radius)
				var length=a+b
				if length>(33. if bike else (15. if radius>1 else 10.)):
					var value=minf(length,goal*1.7)-p.distance_to(start)*.48
					if value>score:
						score=value
						best=[p-f*b,p+f*a,radius,clearance]
				f=f.orthogonal()
			if score>=goal:break
		if score>0:break
	if best.is_empty():print("# skip ",site[0]);return
	used.append([best[0],best[1],best[3]])
	print('  [',id,', ',snappedf(best[0].x,.01),', ',snappedf(best[0].y,.01),', ',snappedf(best[1].x,.01),', ',snappedf(best[1].y,.01),', ',best[2],'], # ',site[0])

func run():
	game=load("res://campus.tscn").instantiate()
	root.add_child(game)
	while not game.ready_to_play:await physics_frame
	game.set_physics_process(false)
	await physics_frame
	shape.height=2.05
	query.shape=shape
	query.collision_mask=3
	space=game.get_world_3d().direct_space_state
	rng.seed=20261214
	for k in SITES:
		print("# ",k)
		for pin in SITES[k]:route(pin,k)
	for i in game.street.all.size():
		var s=game.street.all[i]
		if s.is_bike or s.is_ring:continue
		var p=s.pos()
		var v=s.visual.basis.x
		var front=p+v*.82-s.visual.basis.z*.42
		if absf(front.y-game.town.level(front))<.042:
			print("bench ",i," ",Vector2(p.x,-p.z)," angle ",s.heading())
	quit()
