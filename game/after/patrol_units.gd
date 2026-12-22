extends RefCounted
## Volunteer posts stay put until called. Each one has a single identity
## and a persistent pose even when its model is unloaded near an interior.
const Visitor=preload("res://actor/visitor.gd")
const Dye=preload("res://actor/walker.gdshader")
const Roads=preload("res://after/roads.gd")
const FONT=preload("res://ui/han.ttf")
# Survey X, -Z. Pavement just off the traffic lane, and a point to face.
# These are fictional duty stations in the after-class story.
const POSTS={
	"rixin":[-327.,861.,-338.,861.,false],
	"rixin_cycle":[-346.,862.,-328.,859.,true],
	"shenzi":[-234.,844.,-239.,843.,false],
	"shenzi_cycle":[-240.,839.1,-234.,839.,true],
	"east":[-363.,808.,-364.,820.,false],
	"west":[-254.,787.,-244.,796.,false],
	"north_east":[-387.,645.,-395.,640.,false],
	"north_west":[-285.,627.,-279.,619.,false],
	"gate_cycle":[-380.,833.,-379.,861.,true],
	"hupan":[-101.,901.,-89.,900.,false],
	"hupan_cycle":[-87.,905.,-99.,902.,true],
	# Paved areas by the new lending stations.
	"desk_northwest":[3,27,11,28,false],
	"desk_dingxin_loads":[-131,218,-131,226,false],
	"desk_dingxin":[16,120,16,112,false],
	"desk_beiyuan":[-193,115,-185,115,false],
	"desk_jichu":[-349,292,-341,292,false],
	"desk_beiyuan3":[-190,389,-190,381,false],
	"desk_lisiguang":[156,463,156,471,false],
	"desk_lake":[127,576,131,569,false],
	"desk_jingxin":[109,813,109,805,false],
	"desk_southwest":[208,982,209,974,false],
	"desk_nanyuan":[-59,998,-67,998,false],
	"desk_nanyuan_south":[-285,1059,-277,1059,false],
	"desk_stadium":[-326,593,-322,599,false],
	"desk_gym":[-452,884,-444,884,false],
	"desk_pengcheng":[-471,757,-478,753,false],
	"desk_wenyuan_loads":[-565,658,-557,657,false],
	"desk_wenyuan":[-525,878,-517,879,false],
	"desk_kuang":[-587,1123,-587,1115,false],
	"desk_law":[-657,960,-657,968,false],
	"desk_cuiwen":[-747,728,-747,720,false],
	"desk_north":[-847,600,-840,603,false],
	"desk_yifu":[-845,831,-845,839,false],
	"desk_central":[-948,1029,-948,1021,false],
	"desk_third":[-965,1184,-965,1176,false],
	"desk_may":[-1060,1075,-1054,1071,false],
	"desk_tang":[-1102,964,-1094,964,false],
	"desk_yan":[-1314,1113,-1322,1118,false],
	"desk_east":[-1363,1221,-1370,1225,false],
	"desk_dongrong":[-1113,1138,-1113,1130,false],
	"desk_lab":[-884,727,-876,727,false],
	# Library entrances, classrooms, lakeside paths and residential blocks.
	"dingxin":[-96,225,-89,224,false],
	"central":[-935,1032,-940,1045,false],
	"law":[-582,951,-590,951,false],
	"jingxin":[107,822,115,822,false],
	"lisiguang":[173,480,181,480,false],
	"yifu":[-878,799,-886,799,false],
	"third":[-934,1221,-930,1228,false],
	"cuiwen":[-738,756,-738,764,false],
	"bridge":[53,643,61,643,false],
	"qinghu":[70,794,78,793,false],
	"pier":[92,650,92,658,false],
	"yanhu":[-1301,1024,-1294,1028,false],
	"garden":[-543,638,-544,630,false],
	"beiyuan":[-355,440,-347,440,false],
	"north_two":[-362,153,-354,153,false],
	"nanyuan":[-213,946,-205,946,false],
	"south_five":[-264,1157,-272,1157,false],
	"south_six":[141,1015,149,1015,false],
	"wenyuan":[-556,769,-564,769,false],
	"south_square":[4,305,12,305,false],
	"may":[-1072,1035,-1064,1035,false],
	"wang":[-701,1136,-701,1128,false],
	"yifu_library":[-654,756,-654,764,false],
	"palace":[146,224,154,224,false],
	"dorms":[-254,265,-262,264,false],
	"mall":[-51,896,-43,896,false],
	"tang":[-1132,929,-1124,929,false],
	"language":[-844,742,-852,742,false],
	"honghu":[-478,713,-486,713,false],
	"xiang":[-431,825,-423,825,false],
	# Road shoulders. Lane numbers refer to the campus road survey.
	"lane_1_1":[186.27,79.9,186.62,72.91,true],
	"lane_1_2":[177.29,260.68,177.64,253.69,true],
	"lane_1_3":[169.56,406.88,169.95,399.89,true],
	"lane_2_1":[-140.39,63.53,-140.76,56.54,true],
	"lane_2_2":[-144.76,223.03,-144.7,230.03,true],
	"lane_2_3":[-135.99,348.93,-136.1,341.94,true],
	"lane_2_4":[-133.63,491.91,-133.75,484.92,true],
	"lane_3_1":[-67.75,325.17,-60.75,325.29,true],
	"lane_3_2":[65.89,326.46,72.89,326.48,true],
	"lane_3_3":[159.89,326.63,166.89,326.64,true],
	"lane_5_1":[-48.05,516.86,-41.05,516.99,true],
	"lane_5_2":[103.96,519.33,110.96,519.42,true],
	"lane_6_1":[-211.31,568.1,-204.39,567.02,true],
	"lane_6_2":[-120.97,562.61,-113.97,562.57,true],
	"lane_6_3":[2.02,561.83,9.02,561.79,true],
	"lane_6_4":[88.9,564.92,95.89,565.22,true],
	"lane_8_1":[17.28,656.87,19.97,650.4,true],
	"lane_8_2":[-16.15,761.84,-16.42,754.84,true],
	"lane_9_1":[-63.43,809.01,-56.46,808.31,true],
	"lane_9_2":[-165.55,823.31,-158.67,822.04,true],
	"lane_9_3":[73.72,802.39,80.69,801.78,true],
	"lane_11_2":[173.57,1001.67,180.55,1001.17,true],
	"lane_12_1":[-237.53,692.19,-235.76,698.96,true],
	"lane_12_2":[-156,958.2,-153.88,964.87,true],
	"lane_12_3":[-124.78,1072.25,-123.72,1079.17,true],
	"lane_13_1":[-405.29,715.87,-404.12,722.77,true],
	"lane_14_1":[-345.11,613.9,-338.25,612.54,true],
	"lane_14_2":[-479.02,640.6,-472.16,639.22,true],
	"lane_15_1":[-225.86,945.65,-219.07,943.96,true],
	"lane_20_1":[-698.53,655.65,-691.62,654.51,true],
	"lane_21_1":[-597.2,765.2,-598.57,758.33,true],
	"lane_21_2":[-571.9,891.69,-573.27,884.83,true],
	"lane_21_3":[-553.04,1029.38,-553.97,1022.44,true],
	"lane_21_4":[-524.65,1148.91,-526.38,1142.13,true],
	"lane_22_1":[-463.87,881.94,-456.97,880.73,true],
	"lane_25_1":[-700.82,777.29,-702.14,770.41,true],
	"lane_25_2":[-667.44,978.36,-666.02,985.21,true],
	"lane_26_1":[-756.82,837.58,-749.9,836.55,true],
	"lane_26_2":[-884.48,857.24,-877.57,856.16,true],
	"lane_28_1":[-757.9,934.86,-751.02,933.54,true],
	"lane_28_2":[-848.96,952.32,-842.09,951.01,true],
	"lane_29_1":[-732.46,1075.77,-725.68,1074.04,true],
	"lane_35_1":[-940.41,1117.59,-944.28,1111.76,true],
	"lane_36_1":[-1000.53,783.91,-997.2,790.06,true],
	"lane_37_1":[-471.64,790.51,-472.74,783.6,true],
	"lane_48_1":[-293.38,380.95,-293.53,387.95,true],
	"lane_52_1":[-786.7,724.45,-779.79,723.35,true],
	"lane_52_2":[-919.43,745.19,-912.52,744.07,true],
	"lane_57_1":[-86,107.75,-79,107.75,true],
	"lane_57_2":[78,107.75,85,107.75,true],
	"lane_60_1":[-976.85,1032.58,-971,1028.73,true],
	"lane_60_2":[-1077.9,1099.14,-1072.05,1095.29,true],
	"lane_60_3":[-1168.09,1158.55,-1162.24,1154.7,true],
	"lane_60_4":[-1247.75,1210.82,-1241.9,1206.98,true],
	"lane_62_1":[-1008.35,924.81,-1002.5,920.97,true],
	"lane_62_2":[-1108.72,990.58,-1102.87,986.75,true],
	"lane_62_3":[-1198.22,1049.23,-1192.36,1045.4,true],
	"lane_63_1":[-1305.09,998.81,-1301.25,1004.67,true],
}
var world
var _host:Node3D
var _models:={}
const BLOCK=72.
var _cells:={}
var _peers:Dictionary
var moving:={}
var _query:=PhysicsShapeQueryParameters3D.new()

static func valid_point(p)->bool:
	return p is Vector3 and p.is_finite() and absf(p.x)<2300. and absf(p.z)<2300. and absf(p.y)<50.

static func valid(staff:Dictionary)->bool:
	for id in staff:
		if not POSTS.has(id) or not staff[id] is Dictionary:return false
		var unit:Dictionary=staff[id]
		if not valid_point(unit.get("pos")) or not valid_point(unit.get("home")):return false
		if not unit.get("assigned") is bool or not unit.get("bike") is bool:return false
		var row:Array=POSTS[id]
		if unit.bike!=row[4] or absf(unit.home.x-row[0])>.001 or absf(unit.home.z+row[1])>.001:return false
		for key in ["face","start","speed","walked","turn","blocked"]:
			if not unit.get(key) is float or not is_finite(unit[key]):return false
		if unit.speed<0. or unit.speed>8. or absf(unit.turn)>.4:return false
		if absf(unit.face)>1000. or absf(unit.start)>PI or unit.walked<0.:return false
	return true

func setup(host:Node3D,game,staff:Dictionary):
	world=game
	_host=host
	_query.shape=CapsuleShape3D.new()
	_query.shape.radius=.26
	_query.shape.height=1.69
	# Restore against the static map only. A passing bicycle occupying the
	# same place for one frame should never send a responder back to base.
	_query.collision_mask=1
	for id in POSTS:
		var row:Array=POSTS[id]
		var at:=floor_at(Vector3(row[0],0.,-row[1]))
		var face:=atan2(row[0]-row[2],row[3]-row[1])
		if staff.has(id):
			var fresh:=floor_at(staff[id].pos)
			if clear(fresh,row[4]):
				staff[id].home=at
				staff[id].pos=fresh
				continue
		staff[id]={"home":at,"pos":at,"face":face,"start":face,"bike":row[4],
			"speed":0.,"walked":0.,"assigned":false,"turn":0.,"blocked":0.}
	_query.collision_mask=1|2|16
	for id in staff:
		var unit:Dictionary=staff[id]
		_add(id,unit)
		if unit.assigned or _returning(unit):moving[id]=unit

func _returning(unit:Dictionary)->bool:
	var offset:Vector3=unit.home-unit.pos
	offset.y=0.
	return offset.length_squared()>.051 or absf(angle_difference(unit.face,unit.start))>.01 or unit.speed>0.

static func _cell(p:Vector3)->Vector2i:
	return Vector2i(floori(p.x/BLOCK),floori(p.z/BLOCK))

func _add(id:String,unit:Dictionary):
	var key:=_cell(unit.pos)
	if not _cells.has(key):_cells[key]={}
	_cells[key][id]=unit

func around(p:Vector3,radius:float)->Dictionary:
	var nearby:={}
	var start:=_cell(p-Vector3.ONE*radius)
	var end:=_cell(p+Vector3.ONE*radius)
	for x in range(start.x,end.x+1):
		for y in range(start.y,end.y+1):
			var key:=Vector2i(x,y)
			if not _cells.has(key):continue
			var bucket:Dictionary=_cells[key]
			for id in bucket:
				var unit:Dictionary=bucket[id]
				if p.distance_squared_to(unit.pos)<=radius*radius:nearby[id]=unit
	return nearby

func floor_at(p:Vector3)->Vector3:
	p.y=world.town.level(p)
	return p

func clear(p:Vector3,bike:bool)->bool:
	var terrain:int=world.town.surface(p)
	if terrain not in [1,2,3]:return false
	if bike and Roads.kind(world.town,p) not in ["road","plaza"]:return false
	_query.transform.origin=p+Vector3.UP*.99
	return world.get_world_3d().direct_space_state.intersect_shape(_query,1).is_empty()

func _separated(unit:Dictionary,next:Vector3)->bool:
	for peer in _peers.values():
		if is_same(unit,peer):continue
		var gap:=1.44 if peer.bike or unit.bike else .78
		if next.distance_squared_to(peer.pos)<minf(gap*gap,unit.pos.distance_squared_to(peer.pos)):return false
	return true

func visible_from(spot:Vector3,p:Vector3)->bool:
	var ray:=PhysicsRayQueryParameters3D.create(spot+Vector3.UP*1.56,p+Vector3.UP*1.19,3)
	return world.get_world_3d().direct_space_state.intersect_ray(ray).is_empty()

func sees(unit:Dictionary,p:Vector3,weather:bool,alert:=false)->bool:
	var delta:Vector3=p-unit.pos
	var distance:=delta.length()
	var horizon:=35. if unit.assigned else (25. if alert else 17.)
	if weather:horizon*=.75
	if distance>horizon:return false
	if distance>3.8:
		var front:=Vector3.FORWARD.rotated(Vector3.UP,unit.face)
		if front.dot(delta.normalized())<(-.48 if unit.assigned or alert else -.13):return false
	return visible_from(unit.pos,p)

func halt_distance(unit:Dictionary)->float:
	if not unit.assigned:return .22
	if world.mode in ["ride","mount","dismount"]:
		# Leave room for the front tyre behind the utility cart's rear bed.
		if unit.bike and world.selected and world.selected.kind=="cart":return 2.62
		return 2.18
	return 1.88 if unit.bike else 1.1

func _step(unit:Dictionary,goal:Vector3,dt:float):
	var diff:Vector3=goal-unit.pos
	diff.y=0.
	var distance:=diff.length()
	var bike:bool=unit.bike
	var halt:=halt_distance(unit)
	var requested:=atan2(-diff.x,-diff.z)
	var turning:=clampf(angle_difference(unit.face,requested),-PI,PI)
	var speed:float=(7.3 if bike else 3.86) if unit.assigned else (3.2 if bike else 1.4)
	if bike:
		speed=minf(speed,sqrt(maxf(0.,7.8*(distance-halt))))
		speed*=1.-smoothstep(.65,1.63,absf(turning))
	unit.speed=move_toward(unit.speed,speed,dt*3.8)
	if distance<=halt+.002:
		unit.speed=0.
		if not unit.assigned:requested=unit.start
		unit.face=wrapf(rotate_toward(unit.face,requested,dt*2.6),-PI,PI)
		unit.turn=0.
		return
	var omega:=3. if not bike else clampf(5./maxf(.5,unit.speed),.6,2.34)
	var facing:=rotate_toward(unit.face,requested,dt*omega)
	var stride:=minf(distance-halt,unit.speed*dt)
	# Probe the swept footprint, including the front and rear tyres. A
	# foot patrol can negotiate the stairs, a mounted one waits by the road.
	for theta in ([0.,.25,-.25] if bike else [0.,.56,-.56,1.13,-1.13]):
		var yaw:float=facing+theta
		var axis:=Vector3.FORWARD.rotated(Vector3.UP,yaw)
		var proposed:=floor_at(unit.pos+axis*stride)
		if not _separated(unit,proposed):continue
		if absf(proposed.y-unit.pos.y)>(.18 if bike else .227) or not clear(proposed,bike):continue
		if bike and (not clear(floor_at(proposed+axis*.62),true) or not clear(floor_at(proposed-axis*.61),true)):continue
		unit.walked+=stride
		unit.turn=clampf(turning,-.37,.37) if bike else 0.
		unit.face=wrapf(yaw,-PI,PI)
		unit.pos=proposed
		unit.blocked=0.
		return
	unit.speed=0.
	unit.blocked+=dt
	unit.turn=0.

func advance(goal:Vector3,dt:float):
	# Officers at rest never need a movement tick. Only chase and return
	# paths update the index, which stays independent of scene visibility.
	for id in moving.keys():
		var unit:Dictionary=moving[id]
		if not unit.assigned and not _returning(unit):
			moving.erase(id)
			continue
		var before:=_cell(unit.pos)
		_peers=around(unit.pos,2.+dt*8.)
		var remaining:=dt
		while remaining>.0001:
			_step(unit,goal if unit.assigned else unit.home,minf(remaining,.025))
			remaining-=.025
		if before!=_cell(unit.pos):
			_cells[before].erase(id)
			_add(id,unit)

func cull(nearby:Dictionary):
	for id in _models.keys():
		if nearby.has(id):continue
		var m:Dictionary=_models[id]
		m.actor.hide()
		m.body.collision_layer=0
		# A wider unloading radius keeps the rig when the camera just
		# crosses the visibility boundary or orbits a stationary player.
		if world.cam.position.distance_squared_to(m.actor.position)>10000.:
			m.actor.queue_free()
			m.body.queue_free()
			_models.erase(id)

func _new(id:String,unit:Dictionary):
	var actor:=Visitor.new()
	_host.add_child(actor)
	var cloth:=ShaderMaterial.new()
	cloth.shader=Dye
	cloth.set_shader_parameter("shirt",Color("ffbd42") if unit.bike else Color("c1dc59"))
	cloth.set_shader_parameter("jeans",Color("233749"))
	cloth.set_shader_parameter("pack",Color("233749"))
	actor.outfit(world.extras._kit,world.extras._models[3],cloth,Visitor.RIDE if unit.bike else Visitor.WALK,1,false,.42)
	actor.exposure(1.)
	actor.body.set_instance_shader_parameter("straps",false)
	var label:=Label3D.new()
	label.font=FONT
	label.font_size=66
	label.outline_size=21
	label.outline_modulate=Color("14202b")
	label.billboard=BaseMaterial3D.BILLBOARD_ENABLED
	label.position.y=2.02
	actor.add_child(label)
	# Orange armband follows the upper arm bone while running or riding.
	var band:=MeshInstance3D.new()
	var mesh:=CylinderMesh.new()
	mesh.top_radius=.084
	mesh.bottom_radius=.078
	mesh.height=.069
	mesh.rings=0
	mesh.radial_segments=16
	var mat:=StandardMaterial3D.new()
	mat.albedo_color=Color("d94a29")
	mesh.material=mat
	band.mesh=mesh
	actor.add_child(band)
	var body:=StaticBody3D.new()
	body.collision_layer=0
	body.collision_mask=0
	var col:=CollisionShape3D.new()
	col.shape=CapsuleShape3D.new()
	col.shape.radius=.23
	col.shape.height=1.65
	col.position.y=.91
	body.add_child(col)
	_host.add_child(body)
	_models[id]={"actor":actor,"band":band,"label":label,"body":body,"next":-1.}

func labels_off():
	for model in _models.values():model.label.hide()

func show_unit(id:String,unit:Dictionary,t:float,title:String,alert:bool):
	var range_to_eye:float=unit.pos.distance_to(world.cam.position)
	if not _models.has(id):_new(id,unit)
	var m:Dictionary=_models[id]
	var rider:Visitor=m.actor
	rider.show()
	rider.position=unit.pos
	rider.rotation.y=unit.face
	m.body.position=unit.pos
	# A unit newly loaded on top of a restored player never pins them.
	if unit.pos.distance_squared_to(world.avatar.position)>.46:m.body.collision_layer=8
	var label:Label3D=m.label
	label.visible=range_to_eye<(28. if alert else 11.) and world.hud.visible and not world.photo.active
	if label.visible:
		label.text=title
		label.pixel_size=clampf(range_to_eye*.00042,.00082,.007)
		label.modulate=Color("ff9d72") if alert else Color("ceffca")
	if t<m.next:return
	m.next=t+(.11 if range_to_eye>26. else (.07 if unit.speed<.01 else 0.))
	var gait:float=unit.walked*TAU/lerpf(1.4,2.7,smoothstep(2.25,4.35,unit.speed))
	var style:=Visitor.RUN if unit.speed>2.4 else Visitor.WALK
	if unit.bike:
		style=Visitor.RIDE
		gait=unit.walked/(.34*2.3)
	rider.animate(style,unit.speed,gait,unit.walked,tan(unit.turn)/1.08,t,0.,0.,false,.8,false)
	if unit.bike and unit.speed<.4:
		var hip:=rider.rig.get_bone_pose(0)
		rider._leg(3,-1.,hip*Vector3(-.093,0,0),Vector3(-.276,.078,.152),Basis.IDENTITY,.3)
	m.band.transform=rider.rig.get_bone_pose(6).translated_local(Vector3.DOWN*.182)
