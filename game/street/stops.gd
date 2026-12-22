extends Node3D
const Contact=preload("res://world/contact.gd")
const Pier=preload("res://world/pier.gd")
const Cycle=preload("res://street/bike.gd")
const Seat=preload("res://street/bench.gd")
class Stop:
	var is_bike := false
	var bike_id := ""
	var kind := "bike"
	var boarding_side := -1.
	var is_ring := false
	var is_tier := false
	# The mesh is part of the district. Only the seating pivot follows the
	# approach direction. The circular collision remains fixed at the trunk.
	func face_lawn(player:Vector3):
		var outward=player-body.position
		outward.y=0.
		if outward.length_squared()<.01:return
		outward=outward.normalized()
		visual.position=body.position+outward*1.725
		visual.rotation.y=atan2(-outward.x,-outward.z)

	var visual:Node3D
	var body:StaticBody3D
	var wheel:=0.
	var crank:=PI
	var rack:Transform3D
	func pos() -> Vector3: return visual.position
	func heading() -> float: return visual.rotation.y
	func onto() -> Vector3:
		if kind=="cart":return visual.position+visual.basis*Vector3(boarding_side*1.14,0,-.335)
		return visual.position+visual.basis*(Vector3(-.64,0,.1) if is_bike else Vector3(0,0,-.69))
	func active(on:bool):
		if is_ring or is_tier:return
		body.transform=visual.transform
		body.collision_layer=2 if on else 0
var all:Array[Stop]=[]
var town
var forest
var intro_bike:Stop
var intro_seat:Stop
var spot_shape:=CylinderShape3D.new()
var check:=PhysicsShapeQueryParameters3D.new()

# A rack's source ID survives a campus reload, a change of ground height,
# or a failed placement earlier in the list. Keep source rows append-only.
func parked_bikes()->Dictionary:
	var poses:={}
	for s in all:
		if s.is_bike and not s.rack.is_equal_approx(s.visual.transform):
			# A save during a turn is a parked bicycle on resume.
			var parked:=Transform3D(Basis(Vector3.UP,s.heading()),s.pos())
			poses[s.bike_id]=[parked,s.wheel,s.crank]
	return poses

func restore_bikes(poses:Dictionary):
	for s in all:
		if not s.is_bike or not poses.has(s.bike_id):continue
		var saved=poses[s.bike_id]
		if not saved is Array or saved.size()!=3 or not saved[0] is Transform3D:continue
		if not saved[0].is_finite() or not saved[0].basis.is_conformal():continue
		if not saved[1] is float or not saved[2] is float or not is_finite(saved[1]) or not is_finite(saved[2]):continue
		s.visual.transform=saved[0]
		s.visual.position.y=town.level(s.visual.position)
		s.wheel=saved[1]
		s.crank=saved[2]
		s.visual.roll(s.wheel,s.crank,0.,true)
		s.active(true)

func fill(district,trees,home:Vector3,yaw:float):
	town=district
	forest=trees
	spot_shape.radius=1.24
	spot_shape.height=1.49
	check.shape=spot_shape
	check.collision_mask=3
	var axis=Basis(Vector3.UP,yaw)
	intro_bike=place(home+axis*Vector3(1.59,0,-1.72),yaw-.72,true,true,"intro")
	intro_seat=place(home+axis*Vector3(-2.54,0,-1.9),yaw-1.84,false,true)
	for side in [-1,1]:
		for y in [37.,78.]:place(Vector3(side*27.53,0,-y),side*PI*.5,false)
	# Replace the decorative parked cycles at Jingxin with rideable ones.
	var jx=Basis(Vector3.UP,deg_to_rad(-35.3))
	var racks:=[-13.5,-10.,-6.5,5.7,9.2]
	for index in racks.size():
		var u:float=racks[index]
		# The outermost bike stands forward of the curved brick return.
		var depth=80.4*.917+(1.18 if u < -13. else 0.)
		place(Vector3(157.8,0,-881.7)+jx*Vector3(.85*u,0,depth),-.71,true,false,"jingxin-%d"%index)
	for u in [-5.7,0.,5.7]:place(Pier.CENTER+Pier.AXIS*Vector3(u,0,-2.29),PI+Pier.ANGLE,false,true)
	place(Pier.CENTER+Pier.AXIS*Vector3(3.22,0,-1.97),-1.91,true,true,"pier")
	var slot:=0
	for e in [[71,775,-2.7,0],[81,771,-2.88,0],[97,767,-2.9,0],[128,749,2.42,0],[132,677,1.94,0],[46,790,-1.47,1],[54,792,-2.07,1],[101,770,-1.87,1],[88,642,-2.82,0],[102,642,2.78,0],[73,637,0,1],[-8,29,-.1,1],[7,29,.1,0],[-17,83,-.23,1],[-16,87,-.8,0],[25,121,.6,0],[20,124,-.14,1],[-21,124,.18,1],[-22,130,-1.,0],[30,275,.96,0],[30,279,.02,1],[-30,275,-.96,0],[-30,279,-.12,1],[20,348,1.45,0],[-20,348,-1.45,0],[40,410,1.31,0],[-32,390,-1.38,1],[53,458,1.35,1],[-51,461,-1.35,0]]:
		place(Vector3(e[0],0,-e[1]),e[2],bool(e[3]),false,"walk-%d"%slot)
		slot+=1
	var sites=FileAccess.get_file_as_bytes("res://street/stops.jlu").to_float32_array()
	for i in range(0,sites.size(),4):
		# Keep the narrow North Qing Lake footway free of roadside parking.
		if sites[i+3]>.5 and Vector2(sites[i]-94.17,sites[i+1]-567.44).length_squared()<1.:continue
		place(Vector3(sites[i],0,-sites[i+1]),sites[i+2],sites[i+3]>.5,false,"survey-%d"%(i/4))
	for pair in JSON.parse_string(FileAccess.get_file_as_string("res://street/willows.txt")):
		ring(Vector3(pair[0],0.,-pair[1]))
	# South residence 7. Rear wheels line up with the field-documented rack.
	slot=0
	for e in [[-58.9540,994.1449],[-56.1384,993.1094],[-53.3227,992.0740]]:
		place(Vector3(e[0],0,-e[1]),2.789204,true,false,"south7-%d"%slot)
		slot+=1
	# Stone steps by the east net, plus the front row of the raised west
	# stand. All share their permanent mesh and collider with the district.
	for i in range(-12,13):
		terrace_seat(-58.59,i*4.8,-1.)
	for side in [-1.,1.]:
		for i in range(11):
			terrace_seat(53.2,side*(14.+5.*i),1.)
	var count=all.filter(func(item):return item.is_bike).size()
	print("Interactive parking and seating: ",all.size(),"  bicycles ",count,"  seats ",all.size()-count)

func terrace_seat(x:float,y:float,side:float):
	var s=Stop.new()
	s.is_tier=true
	s.visual=Node3D.new()
	add_child(s.visual)
	var azimuth=deg_to_rad(-10.4)
	s.visual.rotation.y=azimuth+side*PI*.5
	s.visual.position=Vector3(-325.4,0.,-717.)+Vector3(x,0,-y).rotated(Vector3.UP,azimuth)
	# Sample the surface under the player's shoes. The seat itself lies
	# behind the leading edge and above the walkable aisle.
	s.visual.position.y=town.level(s.onto())
	all.append(s)

func place(p:Vector3,ang:float,bike:bool,force:bool=false,bike_id:="",model:Node3D=null)->Stop:
	p.y=town.level(p)
	if not force:
		if not forest.tree_clear(p,1.35) or town.surface(p)==6:return null
		check.transform=Transform3D(Basis.IDENTITY,p+Vector3.UP*.85)
		if not get_world_3d().direct_space_state.intersect_shape(check,1).is_empty():return null
		for other in all:
			if p.distance_squared_to(other.pos())<6.25:return null
	var s=Stop.new()
	s.is_bike=bike
	s.visual=model if model else (Cycle.new() if bike else Seat.new())
	add_child(s.visual)
	s.visual.position=p
	s.visual.rotation.y=ang
	if bike:
		s.bike_id=bike_id
		s.rack=s.visual.transform
		s.visual.roll(0.,PI,0.,true)
		for z in ([] if model else [-.54,.54]):
			var tyre=Contact.new(.42,.76,.65)
			tyre.position.z=z
			s.visual.add_child(tyre)
	else:s.visual.add_child(Contact.new(3.38,1.64,.4))
	s.body=StaticBody3D.new()
	s.body.collision_mask=0
	var col=CollisionShape3D.new()
	var shape=BoxShape3D.new()
	shape.size=Vector3(.48,1.08,1.71) if bike else Vector3(2.34,.86,.581)
	col.shape=shape
	col.position=Vector3(0,.54,0) if bike else Vector3(0,.43,.055)
	s.body.add_child(col)
	add_child(s.body)
	s.active(true)
	all.append(s)
	return s

func ring(center:Vector3):
	var s=Stop.new()
	s.is_ring=true
	s.visual=Node3D.new()
	add_child(s.visual)
	s.body=StaticBody3D.new()
	s.body.collision_layer=2
	s.body.collision_mask=0
	s.body.name="WillowSeat"+str(all.size())
	center.y=town.level(center)
	s.body.position=center
	var col=CollisionShape3D.new()
	var shape=CylinderShape3D.new()
	shape.height=.456
	shape.radius=2.
	col.shape=shape
	col.position.y=.228
	s.body.add_child(col)
	add_child(s.body)
	s.face_lawn(center+Vector3.FORWARD)
	all.append(s)
