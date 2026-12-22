extends RefCounted
## Survey coordinates (X, -Z) in metres. Only carriageways accept through
## traffic. Delivery bays end before the steps and stadium entrance walks.
const BAYS=[
	[Vector2(-370,861),Vector2(-298,846),10.], # 日新楼 north forecourt
	[Vector2(-237,834),Vector2(-237,843),5.1], # 莘子园 north approach
	[Vector2(-94,899),Vector2(-94,912),8.], # 湖畔 entrance apron
	[Vector2(-224,826),Vector2(-221,832),3.], # west gate drop-off
	[Vector2(-383,833),Vector2(-378,833),2.4],
	[Vector2(-410,626),Vector2(-409,632),2.5],
	[Vector2(-270,596),Vector2(-269,601),2.6]]
const DROP=[Vector2(-224,826),Vector2(-377.3,832.65),Vector2(-409,632),Vector2(-269,601)]
const WEST=Vector2(-199,826.5)
const EAST=Vector2(-379,862.5)
const SOUTH=Vector2(-162.5,926.5)
const FIELD=[WEST,EAST,Vector2(-392,781),Vector2(-418,624.5),
	Vector2(-266,594),Vector2(-248,583.5),Vector2(-242,661),Vector2(-221,740)]
const DINING=[EAST,Vector2(-358,973.5),Vector2(-280,956),SOUTH,WEST]
const LAKE=[Vector2(-149,923.5),Vector2(-90,912),Vector2(-51,904)]
const LANE=1.54

static func kind(town,p:Vector3)->String:
	match town.surface(p):
		2:return "road"
		3:
			if town.step_level(p)!=0.:return "blocked"
			var q:=Vector2(p.x,-p.z)
			if preload("res://after/fleet_sites.gd").in_bay(q):return "plaza"
			for strip in BAYS:
				var near:=Geometry2D.get_closest_point_to_segment(q,strip[0],strip[1])
				if q.distance_squared_to(near)<=strip[2]*strip[2]:return "plaza"
			return "walk"
	return "blocked"

# Join the two offset carriageway edges at the corner bisector and trim
# both tangents. Sampling the baked curve by distance gives a steady cadence.
static func loop(centers:Array,reverse:bool)->Curve2D:
	var points:=centers.duplicate()
	if reverse:points.reverse()
	var lane:=Curve2D.new()
	lane.bake_interval=.35
	for i in points.size():
		var q:Vector2=points[i]
		var a:Vector2=points[i-1].direction_to(q)
		var b:=q.direction_to(points[(i+1)%points.size()])
		var bend:=q+(a+b).orthogonal()*LANE/(1.+a.dot(b))
		var cut:=4.8 if a.cross(b)>0. else 3.1
		lane.add_point(bend-a*cut,Vector2.ZERO,a*cut*.55)
		lane.add_point(bend+b*cut,-b*cut*.55,Vector2.ZERO)
	lane.add_point(lane.get_point_position(0))
	return lane

# A short return circuit along the Hupan frontage. Semicircular turns stay
# on the asphalt, clear of the kerb, racks and the dining hall's forecourt.
static func hupan()->Curve2D:
	var lane:=Curve2D.new()
	lane.bake_interval=.25
	for direction in [1,-1]:
		var first:=0 if direction==1 else LAKE.size()-1
		var end:=LAKE.size()-1-first
		var axis:Vector2=LAKE[first].direction_to(LAKE[end])
		var side:=axis.orthogonal()
		lane.add_point(LAKE[first]+side*LANE,-axis*LANE*.55)
		lane.add_point(LAKE[1]+side*LANE)
		lane.add_point(LAKE[end]+side*LANE,Vector2.ZERO,axis*LANE*.55)
		lane.add_point(LAKE[end]+axis*LANE,side*LANE*.55,-side*LANE*.55)
	lane.add_point(lane.get_point_position(0),lane.get_point_in(0))
	return lane
