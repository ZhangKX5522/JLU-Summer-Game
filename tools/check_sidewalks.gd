extends SceneTree
## Find a continuous capsule passage on each sidewalk after tools/bake.sh.
## Use the paired inner and outer edges from the bake, in Blender XY metres.
const RIBBONS:="res://../qa/ribbons17.json"
const SPACING:=.54
const INSET:=.25
var game
var tested:=0
var faults:=0

func _initialize():
	run.call_deferred()

func valid_row(row)->bool:
	if not row is Array or row.size()<5 or not row[0] is String:return false
	if not row[2] is Array or not row[3] is Array:return false
	var n:int=row[2].size()
	if n<4 or n%2!=0 or row[3].size()!=n:return false
	for edge in [row[2],row[3]]:
		for p in edge:
			if not p is Array or p.size()<2:return false
			for v in [p[0],p[1]]:
				if typeof(v) not in [TYPE_INT,TYPE_FLOAT] or not is_finite(v):return false
	return true

func floor_at(pt:Vector2)->Vector3:
	var vec:=Vector3(pt.x,0.,-pt.y)
	vec.y=game.town.level(vec)
	return vec

# Keep all reachable positions. Furniture can block one line without blocking
# the walk. Require a swept connection between successive cross sections.
func reachable(p:Vector2,q:Vector2,cuts:int,prior:Array[Vector3])->Array[Vector3]:
	var points:Array[Vector3]=[]
	var width:=p.distance_to(q)
	if width<=2.*INSET:return points
	for k in cuts:
		var u:=lerpf(INSET/width,1.-INSET/width,float(k)/(cuts-1))
		var goal:=floor_at(p.lerp(q,u))
		if not game.clear_segment(goal,goal):continue
		if prior.is_empty():
			points.append(goal)
			continue
		for x in prior:
			if absf(goal.y-x.y)<.32 and goal.distance_to(x)<1.25 and game.clear_segment(x,goal):
				points.append(goal)
				break
	return points

func check_side(row:Array,side:int):
	var prev_a:Vector2
	var prev_b:Vector2
	var prior:Array[Vector3]=[]
	var last_break:=false
	var cuts:=5 if row[4] else 4
	for i in range(row[2].size()/2):
		var index:int=i if side>0 else -1-i
		var a:=Vector2(row[2][index][0],row[2][index][1])
		var b:=Vector2(row[3][index][0],row[3][index][1])
		if not i:
			prev_a=a
			prev_b=b
		var parts:=maxi(1,ceili(maxf(a.distance_to(prev_a),b.distance_to(prev_b))/SPACING))
		for j in parts:
			var u:=(j+1.)/parts
			var p:=prev_a.lerp(a,u)
			var q:=prev_b.lerp(b,u)
			prior=reachable(p,q,cuts,prior)
			tested+=1
			# Restart after a gap so later obstructions are reported separately.
			if prior.is_empty():
				if not last_break:print("Blocked ",row[0]," side=",side," XY=",p.lerp(q,.5))
				faults+=1
			last_break=prior.is_empty()
		prev_a=a
		prev_b=b

func run():
	if not FileAccess.file_exists(RIBBONS):
		push_error("Missing "+RIBBONS+". Run tools/bake.sh first.")
		quit(1)
		return
	var data=JSON.parse_string(FileAccess.get_file_as_string(RIBBONS))
	if not data is Array or data.is_empty() or not data[0] is Array or data[0].is_empty():
		push_error("No road ribbons in "+RIBBONS)
		quit(1)
		return
	var layers:Array=data[0]
	for i in layers.size():
		if not valid_row(layers[i]):
			push_error("Invalid road ribbon at row "+str(i))
			quit(1)
			return
	game=load("res://campus.tscn").instantiate()
	root.add_child(game)
	for i in 120:
		await physics_frame
		if game.ready_to_play:break
	if not game.ready_to_play:
		push_error("Campus did not load in time.")
		quit(1)
		return
	game.set_physics_process(false)
	await physics_frame
	for row in layers:
		for side in [-1,1]:
			check_side(row,side)
	print("Routes=",layers.size()," sides=",2*layers.size()," sections=",tested," blocked=",faults)
	game.queue_free()
	await create_timer(.2).timeout
	quit(1 if faults or not tested else 0)
