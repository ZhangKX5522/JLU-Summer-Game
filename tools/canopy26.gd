extends RefCounted
## 2.6 local canopy recipe. XY are Blender metres (west, south), not Godot XZ.
## Tree IDs match tools/nature/trees.raw and the Blender asset table.
## The 55 trunks displaced by the new courts fill conspicuous gaps in the
## two rows. Coordinates were sampled on the 0.5 m survey; leave the wood
## paths, crossing sight triangles, lamps and stadium entrances open.
const TRANSPLANTS := {
	# Qinghu Road, between the lake and the football/basketball courts.
	4455: Vector2(8, 579.5),
	4484: Vector2(8, 588),
	4515: Vector2(8.5, 597),
	4536: Vector2(8.5, 605.5),
	4547: Vector2(9, 614),
	4598: Vector2(9, 622.5),
	4615: Vector2(9, 630.5),
	4628: Vector2(8.5, 639.5),
	4629: Vector2(8.5, 648),
	4701: Vector2(6.5, 656),
	4704: Vector2(-2.5, 660.5),
	4718: Vector2(-8, 667.5),
	4727: Vector2(-15, 671),
	4809: Vector2(-28, 735),
	4833: Vector2(-27.5, 743.5),
	4861: Vector2(-27.5, 752.5),
	4893: Vector2(-27, 761),
	4928: Vector2(-26.5, 769.5),
	4929: Vector2(-26.5, 778),
	4953: Vector2(24.5, 614),
	4956: Vector2(24.5, 622.5),
	4982: Vector2(24.5, 631.5),
	4985: Vector2(-0.5, 680.5),
	5008: Vector2(-7.5, 685),
	5011: Vector2(-9.5, 691.5),
	5037: Vector2(-13.5, 697),
	5066: Vector2(-13.5, 709),
	5091: Vector2(-13, 717.5),
	5094: Vector2(-13, 726),
	5103: Vector2(-12.5, 734.5),
	5118: Vector2(-12, 743),
	5119: Vector2(-12, 752),
	5127: Vector2(-11.5, 760.5),
	5132: Vector2(-11, 769),
	5143: Vector2(-11, 777.5),
	5155: Vector2(-9.5, 784.5),
	# Tuqiang Road, between the pitches and the west grandstand.
	5162: Vector2(-198.5, 795),
	5165: Vector2(-203, 778),
	5166: Vector2(-205, 769.5),
	5168: Vector2(-207, 761.5),
	5170: Vector2(-209.5, 753.5),
	3998: Vector2(-211.5, 744.5),
	2673: Vector2(-214, 736.5),
	2679: Vector2(-216, 728),
	2695: Vector2(-218, 720),
	2700: Vector2(-220, 711.5),
	2710: Vector2(-222.5, 703),
	2716: Vector2(-224.5, 694.5),
	2719: Vector2(-237, 629),
	2722: Vector2(-237.5, 620),
	2727: Vector2(-238.5, 611.5),
	2728: Vector2(-239.5, 603),
	2736: Vector2(-251, 656),
	2744: Vector2(-251.5, 647.5),
	2747: Vector2(-252.5, 639),
}

enum { MINGZHI, QINGHU, TUQIANG, EAST, SHORE }
# Bound the five corridors by their actual ends. In 2.5 the first two
# sections are labelled 鼎新前三路 and 湖畔东路 in the road drawing.
const ROWS := [
	[14.5, Vector2(155,564), Vector2(15,558), Vector2(-143,559),
		Vector2(-183,559.8), Vector2(-203,563), Vector2(-224,566.3), Vector2(-247,582)],
	[13.5, Vector2(15,558), Vector2(17,628), Vector2(16,652), Vector2(11,664),
		Vector2(1,671), Vector2(-12,678), Vector2(-18,685), Vector2(-21.6,699),
		Vector2(-18.4,783), Vector2(-14,796), Vector2(-.3,809.5)],
	[17.0, Vector2(-247,582), Vector2(-248,600), Vector2(-242,661),
		Vector2(-224,730), Vector2(-199,826)],
	[13.0, Vector2(-418,624.5), Vector2(-397.7,744), Vector2(-379.2,863)],
	[15.5, Vector2(157.7,564), Vector2(134.52,784)],
]
# Design heights in metres. Terrace canopy at 11.92 m, highest steel at 17.51 m.
# Use envelope sizes from the actual high-detail meshes, not the impostor cards.
const CROWN_TOP := [11.385, 11.728, 11.159, 11.707, 10.061, 10.443]
const HEIGHT := [19.7, 20.8, 23.0, 20.2, 19.4]
const WIDTH := [1.48, 1.53, 1.55, 1.39, 1.21]

static func transplant(points:PackedVector2Array,sites:PackedFloat32Array)->int:
	var moved:=0
	for i in TRANSPLANTS:
		var q:Vector2=TRANSPLANTS[i]
		if points[i]==q:continue
		points[i]=q
		sites[8*i]=q.x
		sites[8*i+1]=.02
		sites[8*i+2]=-q.y
		moved+=1
	return moved

static func corridor(p:Vector2)->Vector3:
	if p.x< -435. or p.x>175. or p.y<540. or p.y>865.:return Vector3(-1,0,0)
	var nearest:=INF
	var match_row:=Vector3(-1,0,0)
	for r in ROWS.size():
		var row:Array=ROWS[r]
		for j in range(2,row.size()):
			var c:=Geometry2D.get_closest_point_to_segment(p,row[j-1],row[j])
			if (j==2 and c==row[1]) or (j==row.size()-1 and c==row[j]):continue
			var offset:=c-p
			var d:=offset.length()
			if d>row[0] or d>=nearest:continue
			nearest=d
			match_row=Vector3(r,offset.x,-offset.y)
	return match_row

# Grown roots need more room than the young ones they replace. Test the
# planting circle against the baked 50 cm grid, and make the shortest
# correction within its own verge. The west terrace has its own tree pits.
static func root_clear(ground,p:Vector2)->bool:
	if ground.surface(p)!=1:return false
	for j in 16:
		if ground.surface(p+Vector2.from_angle(j*TAU/16.)*.88)!=1:return false
	return true

static func bed_for(ground,i:int,p:Vector2,r:int)->Vector2:
	for step in range(1,7):
		for j in 16:
			var q:=p+Vector2.from_angle(j*TAU/16.)*(.25*step)
			if int(corridor(q).x)!=r or not root_clear(ground,q):continue
			if ground.open_ground(q) and ground.available(q,i):return q
	return p

static func settle(ground)->int:
	var moved:=0
	for i in ground.points.size():
		var p:Vector2=ground.points[i]
		var r:=int(corridor(p).x)
		if r<0 or r==SHORE or int(ground.sites[i*8+7]) in [4,5]:continue
		if root_clear(ground,p):continue
		var q:=bed_for(ground,i,p,r)
		if q==p:continue
		ground.points[i]=q
		ground.sites[8*i]=q.x
		ground.sites[8*i+2]=-q.y
		moved+=1
	return moved

static func grow(grove:Resource,points:PackedVector2Array,sites:PackedFloat32Array)->bool:
	var before:=sites.duplicate()
	var marks:=PackedByteArray()
	marks.resize(points.size())
	var counts:=[0,0,0,0,0]
	for i in points.size():
		var p:=points[i]
		var lane:=corridor(p)
		var r:=int(lane.x)
		var k:=int(sites[8*i+7])
		if r<0 or k in [4,5]:continue # preserve flowering trees and waterside willows
		var delta:=Vector2(lane.y,lane.z)
		var depth:=smoothstep(9.0,15.5,delta.length())
		# Stable tree-level differences plus slower clusters along the route.
		# Re-bakes start from absolute targets, never scaled previous values.
		var phase:=sites[8*i+6]
		var age:=sin(i*3.681+phase*2.91)
		var row_wave:=cos(p.x*.086+p.y*.133)
		var h:float=HEIGHT[r]+1.94*age+1.48*row_wave-1.8*depth
		var w:float=WIDTH[r]+.085*row_wave+.071*age-.25*depth
		# From the track (node 278), a much taller, more slender back row
		# rises over the intermittent broad foliage behind the east net.
		# The inner row retains its lower branches and varied species.
		if r==EAST:
			if delta.x>0.:
				h+=2.9
				w-=.16
				if i%5!=0:k=2
			else:
				h=14.45+1.65*age+1.07*row_wave
				w-=.19
		# Narrow poplar crowns at the hall, wider crowns by the lake.
		if r==SHORE and delta.x<0. and delta.length()<6.5:k=2
		if k==2:
			h+=.84
			w+=.07
		sites[8*i+7]=k
		if r==SHORE and delta.length()<6.5:
			w=minf(w,1.22) # keep exposed roots within the tree surrounds
		var width:=clampf(w,.94,1.61)
		var bias:=.038*sin(phase*9.77)
		sites[8*i+3]=width*(1.+bias)
		sites[8*i+4]=h/CROWN_TOP[k]
		sites[8*i+5]=width*(1.-bias)
		# Nine compass codes in Godot XZ. Middle code = chalked, no lean.
		# The inner rows lean gently into light; outer rows stay upright.
		var lean:=Vector2i.ZERO
		if delta.length()<10.5 and r!=SHORE:lean=Vector2i(delta.normalized().round())
		marks[i]=5+lean.x+3*lean.y
		counts[r]+=1
	print("Avenue crowns (Mingzhi / Qinghu / Tuqiang / East / West shore) ",counts)
	var dirty:bool=before!=sites or marks!=grove.get_meta("avenues26",PackedByteArray())
	grove.set_meta("avenues26",marks)
	return dirty
