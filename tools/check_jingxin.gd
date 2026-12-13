extends SceneTree
## After baking: godot --headless --path game -s "$PWD/tools/check_jingxin.gd" -- --check
## All horizontal coordinates here use Blender XY; Godot Z points the other way.
const AREA:=Rect2(-15,735,222,117)
const BIN:=12.
const BASE:=Vector2(157.8,881.7)
var game
var bins:={}
var failures:=0

func _initialize():
	run.call_deferred()

func entrance(u:float,t:float)->Vector2:
	return BASE+Vector2(.85*u,-.917*t).rotated(deg_to_rad(-35.3))

func foot(q:Vector2)->Vector3:
	var p:=Vector3(q.x,0.,-q.y)
	p.y=game.town.level(p)
	return p

# Trace the rendered geometry, not the survey lookup being verified. Grass,
# granite and road surfaces are decorative triangles without physics bodies.
func index_ground():
	for tile in game.town.get_children():
		if tile is not MeshInstance3D or not tile.name.begins_with("Tile_"):continue
		var bounds=tile.mesh.get_aabb()
		if not AREA.intersects(Rect2(bounds.position.x,-bounds.end.z,bounds.size.x,bounds.size.z)):continue
		var mesh=tile.mesh.surface_get_arrays(0)
		var vertices:PackedVector3Array=mesh[Mesh.ARRAY_VERTEX]
		var colors:PackedColorArray=mesh[Mesh.ARRAY_COLOR]
		for i in range(0,vertices.size(),3):
			var kind=roundi(colors[i].a*255.)
			if kind not in [0,1,2,3,6,12,19]:continue
			var a=vertices[i]
			var b=vertices[i+1]
			var c=vertices[i+2]
			if max(a.y,b.y,c.y)>1.25:continue
			var origin=Vector2(a.x,-a.z)
			var ab=Vector2(b.x,-b.z)-origin
			var ac=Vector2(c.x,-c.z)-origin
			var det=ab.cross(ac)
			if absf(det)<.02:continue
			var box=Rect2(origin,Vector2.ZERO).expand(origin+ab).expand(origin+ac)
			var subset=AREA.intersection(box)
			if not subset.has_area():continue
			var triangle=[origin,ab,ac,det,a.y,b.y-a.y,c.y-a.y,kind]
			for x in range(floori(subset.position.x/BIN),floori(subset.end.x/BIN)+1):
				for y in range(floori(subset.position.y/BIN),floori(subset.end.y/BIN)+1):
					var key=Vector2i(x,y)
					if not bins.has(key):bins[key]=[]
					bins[key].append(triangle)

func visible_floor(q:Vector2)->Vector2:
	var hit:=Vector2(-INF,-1)
	for t in bins.get(Vector2i((q/BIN).floor()),[]):
		var p:Vector2=q-t[0]
		var u=p.cross(t[2])/t[3]
		var v=t[1].cross(p)/t[3]
		if u<-.00001 or v<-.00001 or u+v>1.00001:continue
		var z=t[4]+u*t[5]+v*t[6]
		if z>hit.x:hit=Vector2(z,t[7])
	return hit

# Match the bilinear blade density sample, including texel centres.
func visible_grass(q:Vector2)->bool:
	var density:PackedByteArray=game.town.meadow.control
	var i=(floori(q.x)+1792+(floori(q.y)+256)*3072)*4+2
	var uv=q-q.floor()
	var a=lerpf(density[i],density[i+4],uv.x)
	var b=lerpf(density[i+12288],density[i+12292],uv.x)
	return lerpf(a,b,uv.y)>.28*255.

func check_samples(label:String,points:PackedVector2Array,expected:int,tolerance:float):
	var bad:=0
	var worst:=0.
	for q in points:
		var p=foot(q)
		var floor_hit=visible_floor(q)
		var gap=absf(floor_hit.x-p.y)
		worst=maxf(worst,gap)
		var covered=floor_hit.y==1 or visible_grass(q) or game.town.meadow.rise(p)>.02
		if covered or gap>tolerance or game.town.surface(p)!=expected or (expected==2 and floor_hit.y!=2):
			if bad<2:print(label," ",q," foot=",p.y," mesh=",floor_hit.x," material=",floor_hit.y," surface=",game.town.surface(p)," covered=",covered)
			bad+=1
	if points.is_empty():bad+=1
	print(label," samples=",points.size()," max gap=",snappedf(worst,.001)," m errors=",bad)
	failures+=bad

func road(a:Vector2,b:Vector2,half_lane:float)->PackedVector2Array:
	var out:=PackedVector2Array()
	var count:=ceili(a.distance_to(b)/.25)
	for offset in [-half_lane,0.,half_lane]:
		for i in range(1,count):
			out.append(a.lerp(b,float(i)/count)+a.direction_to(b).orthogonal()*offset)
	return out

# The survey's half-metre texel is wider than one tread. Verify the exact
# heights against the three stone treads, including both ends of each.
func check_steps():
	for j in 3:
		var bad:=0
		var edge:=3.7+.2*j
		var height:=.48-.16*j
		for x in [-edge,-3.25,-1.67,0.,1.67,3.25,edge]:
			var q=entrance(x-.55,[78.5,78.87,79.2][j])
			var hit=visible_floor(q)
			var p=foot(q)
			if absf(hit.x-height)>.002 or absf(p.y-height-.012)>.002 or game.town.surface(p)!=3:
				if bad<2:print("Step ",q," foot=",p.y," mesh=",hit.x," surface=",game.town.surface(p))
				bad+=1
		print("Jingxin step ",j+1," target=",height," m samples=7 errors=",bad)
		failures+=bad

# Drive the live CharacterBody3D all the way across the road and the square.
# Only the initial placement uses travel_to. Allow one riser of transient
# lag during the game's smoothed vertical interpolation on the steps.
func walk_to_door():
	var start=entrance(-.55,120.)
	var goal=entrance(-.55,78.55)
	var d=start.direction_to(goal)
	var landing=game.travel_to(start,atan2(-d.x,d.y))
	if landing<0 or landing>.05:
		print("Jingxin walk failed start ",start," landing=",landing)
		failures+=1
		return
	var dt=1./Engine.physics_ticks_per_second
	var worst:=0.
	var stair_error:=0.
	var bad:=0
	var ticks:=0
	while true:
		var p:Vector3=game.avatar.position
		var q:=Vector2(p.x,-p.z)
		var gap=absf(visible_floor(q).x-p.y)
		var steps=q.distance_to(goal)<1.
		if steps:stair_error=maxf(stair_error,gap)
		else:worst=maxf(worst,gap)
		if gap>(.16 if steps else .1):
			if bad<2:print("Jingxin walk gap ",q," foot=",p.y," gap=",gap)
			bad+=1
		if q.distance_to(goal)<.03:
			for i in 12:game.walk(Vector3.ZERO,dt,true)
			if absf(game.avatar.position.y-.492)>.005:
				print("Jingxin top landing ",game.avatar.position)
				bad+=1
			break
		game.walk(Vector3(d.x,0,-d.y)*1.78,dt,true)
		ticks+=1
		if game.avatar.get_slide_collision_count()>0 or ticks>30*Engine.physics_ticks_per_second:
			print("Jingxin walk blocked ",q," remaining=",q.distance_to(goal))
			bad+=1
			break
	print("Jingxin walk ",ticks," ticks, max gap ground=",snappedf(worst,.001)," m stairs=",snappedf(stair_error,.001)," m errors=",bad)
	failures+=bad

func run():
	game=load("res://campus.tscn").instantiate()
	root.add_child(game)
	for i in 12:await physics_frame
	if not game.ready_to_play:
		quit(1)
		return
	game.set_physics_process(false)
	index_ground()
	# CPU samples outside the chart are zero; a clamped GPU texel must match.
	var grade=game.town.Grade
	var last=grade.W*(grade.H-1)
	var peak:=0.
	for i in grade.W:peak=maxf(peak,absf(grade.values[last+i]))
	print("South grade boundary max=",peak)
	if peak>.001:failures+=1
	var shore:=PackedVector2Array()
	for q in FileAccess.get_file_as_bytes("res://../qa/southwalk.xy").to_vector2_array():
		if q.y>755. and q.x>23.:shore.append(q)
	check_samples("South Qing path",shore,3,.055)
	check_samples("South Qing benches",PackedVector2Array([Vector2(54.1,785.9),Vector2(50.,787.5),Vector2(58.,784.2)]),3,.04)
	var corner:=Vector2(131.2,793.9)
	check_samples("East lake junction",road(Vector2(-8.,805.8),Vector2(2.,810.28),1.9),2,.04)
	check_samples("Stadium road",road(Vector2(52,800.825),corner,2.6),2,.04)
	check_samples("Jingxin road",road(corner,Vector2(199.,773.7),1.8),2,.04)
	var square:=PackedVector2Array()
	for x in [-2.25,-.55,1.15]:
		for j in range(80,100):
			square.append(entrance(x,j))
	check_samples("Jingxin square",square,3,.055)
	check_steps()
	walk_to_door()
	var sites:PackedFloat32Array=game.trees.TREE_BANK.get_meta("sites")
	var trunks:=0
	var planted:=0
	for i in range(0,sites.size(),8):
		var q=Vector2(sites[i],-sites[i+2])
		var local=(q-BASE).rotated(deg_to_rad(35.3))
		if absf(local.x)<32.5 and local.y>-94.5 and local.y< -69.5 and game.town.surface(foot(q)) in [2,3]:
			# Four trunks in raised planters are rooted in the topsoil.
			var root_y=sites[i+1]
			var top=visible_floor(q)
			if top.y==0 and top.x>.8 and absf(root_y-top.x)<.06:
				planted+=1
				continue
			if trunks<3:print("Tree in paving ",q," root=",root_y," top=",top)
			trunks+=1
	failures+=trunks+absi(planted-4)
	print("Jingxin trees in planters=",planted," in paving=",trunks," total errors=",failures)
	game.queue_free()
	await create_timer(.2).timeout
	quit(1 if failures else 0)
