extends SceneTree
## Offline: after baking the updated survey, move only trunks that conflict
## with the revised buildings and walks. Keep tree IDs stable across relocation and canopy tuning.
const GROVE="res://nature/grove.res"
const BEDS="res://nature/garden.res"
var survey:PackedByteArray
var court_edges:PackedByteArray
var wells:Dictionary
var planned:Dictionary
var fence:PackedByteArray
var sites:PackedFloat32Array
var points=PackedVector2Array()
var boardwalk=PackedVector2Array()
var southpath=PackedVector2Array()
var rings=PackedVector2Array()

func tree_seats(p:Vector2)->bool:
	for center in rings:
		if p.distance_squared_to(center)<24.:return true
	return false

func surface(p:Vector2)->int:
	return survey[2*(roundi((p.y+256)*2)*6144+roundi((p.x+1792)*2))+1]

func near(p:Vector2,c:Vector2,w:float,d:float)->bool:
	return absf(p.x-c.x)<w and absf(p.y-c.y)<d

func north_walk(p:Vector2,r:float)->bool:
	if not near(p,Vector2(85,598),58,35):return false
	for q in boardwalk:
		if p.distance_squared_to(q)<r*r:return true
	return false

func on_south_path(p:Vector2,r:float)->bool:
	if not near(p,Vector2(78,718),76,78):return false
	for q in southpath:
		if p.distance_squared_to(q)<r*r:return true
	return false

func jingxin(p:Vector2)->bool:
	return near(p,Vector2(102,803.5),74,42)

func jingxin_bed(p:Vector2)->bool:
	if not jingxin(p):return false
	var q:=(p-Vector2(116.35,823.55)).rotated(deg_to_rad(35.3))
	return absf(q.y+11.)<1.76 and minf(absf(absf(q.x)-13.5),absf(absf(q.x)-21.))<2.57

func replant_jingxin()->int:
	# Match the original trunk locations, preserving species, scales and IDs.
	# The four raised stone planters have their own topsoil level.
	var destinations=[
		Vector4(53.901,795.935,60,790),Vector4(62.753,794.152,66,791),
		Vector4(71.68,793,72,791),Vector4(85.729,824.904,74,823),
		Vector4(91.562,830.073,92.855,826.707),Vector4(93.074,819.703,81,813),
		Vector4(95.39,815.233,87,811),Vector4(98.329,824.057,98.976,822.374),
		Vector4(115.467,801.017,81,790),Vector4(118.132,802.587,90,789),
		Vector4(120.007,800.634,99,788),Vector4(122.813,806.721,121.011,806.771),
		Vector4(127.079,801.607,127.132,802.437),Vector4(130.737,802.336,142,784)]
	var moved:=0
	for i in points.size():
		if not jingxin(points[i]):continue
		for item in destinations:
			if points[i].distance_squared_to(Vector2(item.x,item.y))>.01:continue
			var q:=Vector2(item.z,item.w)
			if not jingxin_bed(q) and not open_ground(q):break
			points[i]=q
			sites[i*8]=q.x
			sites[i*8+1]=.78 if jingxin_bed(q) else -.055
			sites[i*8+2]=-q.y
			moved+=1
			break
	return moved

func plaza(p:Vector2)->bool:
	if jingxin(p):
		for stop in [Vector2(46,790),Vector2(54,792),Vector2(71,775),Vector2(81,771),Vector2(97,767),Vector2(101,770)]:
			if p.distance_squared_to(stop)<8.41:return true
	# The eastern edge of the new parking court adjoins an existing
	# shared-bike stop. Leave enough clear space to board from the path.
	if p.distance_squared_to(Vector2(-166.478,196.301))<8.41:return true
	var sport:=(p-Vector2(-445,956)).rotated(deg_to_rad(9.6))
	if near(sport,Vector2(0,-37),30,20) or near(sport,Vector2(0,9),61,16):return true
	var cafe:=(p-Vector2(-99,862.2)).rotated(deg_to_rad(10.3))
	if near(cafe,Vector2(0,32),13.5,14) or near(cafe,Vector2(62,0),11.3,26.8):return true
	if near(p,Vector2(61,636),7.4,19.2):return true
	if p.distance_to(Vector2(-1067.797,1023.844))<19.:return true
	if near(p,Vector2(61,647.7),11.8,4.9) or p.distance_to(Vector2(95,649))<9.6:return true
	if near(p,Vector2(-967.7,1159.3),3.,3.):return true
	if near(p,Vector2(-835,608),18,12):return true
	return false

func stadium(p:Vector2)->bool:
	var q=(p-Vector2(-325.4,717.)).rotated(deg_to_rad(10.4))
	return q.x>=(-66.5 if absf(q.y)<48. else -60.) and q.x<=68. and absf(q.y)<=93.

func residence_court(p:Vector2)->bool:
	# Paved courts between Dingxin and the two Beiyuan entrances. Do not
	# repopulate their narrow planting strips with full-sized trees.
	return near(p,Vector2(-171.,92.),30.,74.) or near(p,Vector2(-166.5,367.5),28.5,66.5)

func library_front(p:Vector2)->bool:
	if not near(p,Vector2(-712.,687.),83.,72.):return false
	# The diagonal from the north gate meets the round sign tower.
	var view=Geometry2D.get_closest_point_to_segment(p,Vector2(-785.,628.),Vector2(-694.74,693.88))
	if view.distance_squared_to(p)<8.0*8.0:return true
	var local=(p-Vector2(-663.5,714.6)).rotated(deg_to_rad(-171.))
	return (local.x>27. and local.x<48. and local.y> -34. and local.y<58.) \
		or (local.x>9. and local.x<=27. and local.y>28. and local.y<59.)

func clear_verge(p:Vector2)->bool:
	if wells.has(p):return true
	var cell:=roundi((p.y+256)*2)*6144+roundi((p.x+1792)*2)
	if court_edges[cell]!=0 or fence[cell]!=0:return false
	# Keep roots away from the stone returns, paths and steps.
	if near(p,Vector2(146,224),27,44) or near(p,Vector2(-526,959),47,83):
		for j in 8:
			if surface(p+Vector2.from_angle(j*TAU/8.)*.94) in [2,3,4,6]:return false
	if near(p,Vector2(125.,750.),6.,10.):
		for i in 12:
			if surface(p+Vector2.from_angle(i*TAU/12.)*.8)!=1:return false
	if stadium(p) or residence_court(p) or library_front(p):return false
	if near(p,Vector2(-777.,917.),105.,63.) or near(p,Vector2(-240.,442.),61.,12.):
		for offset in [Vector2.LEFT,Vector2.RIGHT,Vector2.UP,Vector2.DOWN]:
			if surface(p+offset*.93) in [2,3]:return false
	if not near(p,Vector2(-343.,742.),165.,158.):return true
	for offset in [Vector2.LEFT,Vector2.RIGHT,Vector2.UP,Vector2.DOWN]:
		if surface(p+offset*.76) in [2,3]:return false
	return true

func in_area(p:Vector2)->bool:
	if near(p,Vector2(-416.,800.),228.,187.):return true
	if jingxin(p) or near(p,Vector2(0,230),140,90):return true
	if near(p,Vector2(-880,800),104,97) or near(p,Vector2(-674,720),67,68) or near(p,Vector2(-617,976),78,83):return true
	if near(p,Vector2(-166.478,196.301),3.,3.):return true
	return near(p,Vector2(-445,956),65,59) or near(p,Vector2(-99,862),77,44) \
		or near(p,Vector2(85,599),60,62) or near(p,Vector2(-570,603),48,42) \
		or near(p,Vector2(-813,658),50,85) or near(p,Vector2(-956,1175),33,29) \
		or near(p,Vector2(222,418),53,88) \
		or near(p,Vector2(-250,682),290,143) or near(p,Vector2(-291,235),113,60) \
		or near(p,Vector2(-1068,1024),62,62) or near(p,Vector2(-1376,1222),64,60)

func south_lawn(p:Vector2)->bool:
	return near(p,Vector2(0,317),50,11) or near(p,Vector2(4,330),131,5) or near(p,Vector2(5,432),130,5)

func open_ground(p:Vector2)->bool:
	if not clear_verge(p) or south_lawn(p) or near(p,Vector2(7,380),136,56):return false
	if plaza(p) or tree_seats(p) or surface(p)!=1:return false
	for d in [Vector2.LEFT,Vector2.RIGHT,Vector2.UP,Vector2.DOWN]:
		if surface(p+d*1.0)!=1:return false
	if north_walk(p,2.4) or on_south_path(p,2.15):return false
	return true

func available(p:Vector2,i:int)->bool:
	for j in points.size():
		if i!=j and p.distance_squared_to(points[j])<7.8:return false
	return true

func sedge_beds(bank:PackedVector2Array)->Array:
	# Same layout and cell dimensions as nature/understory.py. Leave breaks
	# between clumps and vary reed height with distance from the water.
	var rng=RandomNumberGenerator.new()
	rng.seed=40261
	var cells={}
	for i in bank.size():
		var fringe=.5+.32*sin(.19*i)+.22*cos(i*.47)
		if rng.randf()>.32+.69*fringe:continue
		var tangent=(bank[(i+1)%bank.size()]-bank[i-1]).normalized()
		var outward=Vector2(-tangent.y,tangent.x)
		for j in range(2+roundi(fringe*4)):
			var d=rng.randf_range(-.51,1.06)
			var p=bank[i]+tangent*rng.randf_range(-.43,.43)+outward*d
			if north_walk(p,1.68) or near(p,Vector2(61,620),4.55,5.):continue
			var anchor=Vector3(floorf(p.x/40.)*40.+20.,0.,floorf(-p.y/40.)*40.+20.)
			if not cells.has(anchor):cells[anchor]=[]
			var t=rng.randf_range(0,TAU)
			var w=rng.randf_range(.55,.97)
			var h=rng.randf_range(.39,.74)*(.62+fringe*.7)*clampf(1.-d*.42,.58,1.18)
			var shade=rng.randf_range(.69,1.12)
			cells[anchor].append_array([w*cos(t),0.,w*sin(t),p.x-anchor.x,0.,h,0.,.061,
				-w*sin(t),0.,w*cos(t),-p.y-anchor.z,shade*rng.randf_range(.75,1.17),shade,shade*.86,t])
	var out=[]
	for origin in cells:out.append([4,origin,PackedFloat32Array(cells[origin])])
	return out

# Each well is cut around the same point in the floor recipe. Reuse stable
# IDs rather than deleting trees, so Grove and the Blender instances agree.
func layout27(path:String)->int:
	var moved:=0
	var spec:Dictionary=JSON.parse_string(FileAccess.get_file_as_string(path))
	for key in spec:
		var i:=int(key)
		assert(not planned.has(i) and i>=0 and i<points.size())
		var a:Array=spec[key]
		var target:=PackedFloat32Array([a[0],.02,-a[1],a[2],a[3],a[4],sites[i*8+6],a[5]])
		planned[i]=true
		points[i]=Vector2(target[0],-target[2])
		wells[points[i]]=true
		if sites.slice(i*8,i*8+8)!=target:
			for j in 8:sites[i*8+j]=target[j]
			moved+=1
	return moved

func _initialize():
	survey=FileAccess.get_file_as_bytes("res://world/survey.jlu").decompress(6144*4096*2,FileAccess.COMPRESSION_ZSTD)
	var out=ProjectSettings.globalize_path("res://../qa/")
	boardwalk=FileAccess.get_file_as_bytes(out+"boardwalk.xy").to_vector2_array()
	southpath=FileAccess.get_file_as_bytes(out+"southwalk.xy").to_vector2_array()
	var bank=FileAccess.get_file_as_bytes(out+"northbank.xy").to_vector2_array()
	if boardwalk.size()<160 or southpath.size()!=400 or bank.size()!=466:
		push_error("Run the district bake first.")
		quit(1)
		return
	var input=OS.get_environment("JLU_NATURE_INPUT")
	if input.is_empty():input="res://nature"
	var grove:Resource=load(input+"/grove.res")
	var garden:Resource=load(input+"/garden.res")
	sites=grove.get_meta("sites").duplicate()
	for i in range(0,sites.size(),8):
		points.append(Vector2(sites[i],-sites[i+2]))
	court_edges=FileAccess.get_file_as_bytes(out+"clearance26.bin")
	fence=FileAccess.get_file_as_bytes(out+"fence27.bin")
	if court_edges.size()!=6144*4096 or fence.size()!=6144*4096:
		push_error("Rebuild paving26 and map.py before relocating trunks.")
		quit(1)
		return
	var changed=replant_jingxin()
	# Keep both trees from the old glass lobby threshold in the same
	# row, outside the stair rails on either side of the new landing.
	for move in [Vector4(-959.773,1079.786,-961.43,1076.266),
			Vector4(-954.717,1087.711,-950.413,1092.356)]:
		for i in points.size():
			if points[i].distance_squared_to(Vector2(move.x,move.y))>.01:continue
			var q:=Vector2(move.z,move.w)
			if not open_ground(q) or not available(q,i):
				push_error("No clear soil at the central library stair return "+str(q))
				quit(1)
				return
			points[i]=q
			sites[i*8]=q.x
			sites[i*8+2]=-q.y
			changed+=1
			break
	var canopy=load(get_script().resource_path.get_base_dir().path_join("canopy26.gd"))
	changed+=canopy.transplant(points,sites)
	# Shared with the physical openings in the gym terrace.
	var west:Dictionary=JSON.parse_string(FileAccess.get_file_as_string(out+"west26.json"))
	for key in west:
		var idx:=int(key)
		var spot:=Vector2(west[key][0],west[key][1])
		wells[spot]=true
		if points[idx]!=spot:
			points[idx]=spot
			sites[idx*8]=spot.x
			sites[idx*8+1]=.02
			sites[idx*8+2]=-spot.y
			changed+=1
	changed+=layout27(out+"nanyuan27.json")
	changed+=layout27(out+"sites27.json")
	var willow_sites=JSON.parse_string(FileAccess.get_file_as_string("res://street/willows.txt"))
	for pair in willow_sites:rings.append(Vector2(pair[0],pair[1]))
	# Preserve tree IDs so the same pass can be run on an updated grove.
	var old=[Vector2(82,396),Vector2(-92,356),Vector2(-8,386)]
	var beds_for_trees=[rings[0],rings[1],Vector2(-121.7,342.8)]
	for j in old.size():
		var i=points.find(old[j])
		if i<0:continue
		points[i]=beds_for_trees[j]
		sites[i*8]=points[i].x
		sites[i*8+2]=-points[i].y
		if j<2:
			sites[i*8+3]=1.72-.1*j
			sites[i*8+4]=1.15+.13*j
			sites[i*8+5]=1.67+.08*j
			sites[i*8+7]=5.
		changed+=1
	# Relocate the trunks that formerly stood across the east library
	# threshold and along the lane through the dining pavilion. Match
	# positions, not array indices, so subsequent bakes keep the same IDs.
	var displaced=[Vector2(-137.240,220.251),Vector2(-136.979,229.250),
		Vector2(-286.594,217.370),Vector2(-285.899,208.377),
		Vector2(-299.996,201.896),Vector2(-301.966,199.186),
		Vector2(-286.311,199.372),Vector2(-299.844,219.288)]
	for j in displaced.size():
		for i in points.size():
			if points[i].distance_squared_to(displaced[j])>.01:continue
			var target:=Vector2(-133.+8.*floori(j/2.),223.9+(-3.72 if j%2==0 else 3.72))
			points[i]=target
			var size:=.366+.028*float((j*5)%4)
			sites[i*8]=target.x
			sites[i*8+1]=.04
			sites[i*8+2]=-target.y
			sites[i*8+3]=size*.79
			sites[i*8+4]=size
			sites[i*8+5]=size*.81
			sites[i*8+7]=2.
			changed+=1
			break
	for i in points.size():
		var p=points[i]
		if planned.has(i) or p in rings or jingxin_bed(p):continue
		if absf(absf(p.y-223.9)-3.72)<.05 and p.x>=-133.1 and p.x<=-108.9:continue
		if not (not clear_verge(p) or south_lawn(p) or surface(p) in [2,3] or on_south_path(p,1.6) or (in_area(p) and (surface(p) in [2,3,4,6] or plaza(p) or north_walk(p,2.03)))):continue
		var found=false
		for dist in range(2,74):
			for j in 34:
				var q=p+Vector2.from_angle(j*TAU/34.+i*2.399)*dist*.54
				if not open_ground(q) or not available(q,i):continue
				points[i]=q
				sites[i*8]=q.x
				sites[i*8+2]=-q.y
				found=true
				break
			if found:break
		if not found:
			# Large paved areas may only have an isolated planting bed.
			for dist in range(40,89,2):
				for j in 40:
					var q=p+Vector2.from_angle(j*TAU/40.+i*2.399)*dist
					if not open_ground(q) or not available(q,i):continue
					points[i]=q
					sites[i*8]=q.x
					sites[i*8+2]=-q.y
					found=true
					break
				if found:break
		if not found:
			push_error("No alternate tree bed at %s"%p)
			quit(1)
			return
		changed+=1
	changed+=canopy.settle(self)
	var resized=canopy.grow(grove,points,sites)
	grove.set_meta("sites",sites)
	var blocks=[]
	var removed=0
	var sectors=garden.get_meta("sectors")
	# The last N sectors are generated here. Replace those on a subsequent bake.
	var keep_count=sectors.size()-garden.get_meta("north_sedge_count",0)
	for block in sectors.slice(0,keep_count):
		var anchor:Vector3=block[1]
		var buf:PackedFloat32Array=block[2]
		var kept=PackedFloat32Array()
		for j in range(0,buf.size(),16):
			var p=Vector2(anchor.x+buf[j+3],-anchor.z-buf[j+11])
			var r=1.19 if block[0]==0 else .37
			# A tuft rooted just off the library landing can still reach
			# over its edge. Account for the clump radius on all four sides.
			if near(p,Vector2(-956.579,1085.67),10.,11.):
				var delta:=(p-Vector2(-956.579,1085.67)).rotated(deg_to_rad(-55.6))
				if absf(delta.x)<7.33+r and absf(delta.y)<1.13+r:
					removed+=1
					continue
			if jingxin(p) and (jingxin_bed(p) or block[0]==4):
				kept.append_array(buf.slice(j,j+16))
				continue
			if residence_court(p) or stadium(p) or surface(p) in [2,3] or tree_seats(p) or on_south_path(p,1.18+r) or (in_area(p) and (plaza(p) or north_walk(p,1.32+r) or surface(p) in [2,3,4])):
				removed+=1
				continue
			kept.append_array(buf.slice(j,j+16))
		if not kept.is_empty():blocks.append([block[0],anchor,kept])
	var beds=sedge_beds(bank)
	var dirty=beds!=sectors.slice(keep_count)
	blocks.append_array(beds)
	garden.set_meta("north_sedge_count",beds.size())
	garden.set_meta("sectors",blocks)
	# Do not reserialize unchanged committed resources on a repeat bake.
	var save=OK
	var save_beds=OK
	if changed or resized or input!="res://nature":
		save=ResourceSaver.save(grove,GROVE,ResourceSaver.FLAG_COMPRESS)
	if dirty or removed or input!="res://nature":
		save_beds=ResourceSaver.save(garden,BEDS,ResourceSaver.FLAG_COMPRESS)
	var file=FileAccess.open(out+"aligned-trees.raw",FileAccess.WRITE)
	file.store_buffer(sites.to_byte_array())
	file.close()
	print("Trunks moved ",changed," / ",points.size(),", obstructing plants cleared ",removed)
	quit(0 if save==OK and save_beds==OK else 1)
