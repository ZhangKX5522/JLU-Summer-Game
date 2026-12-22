extends RefCounted
## Outdoor services. The session holds only durable facts. A live race ends
## on dismount or reload and restores the player's own map pin.
const Sites=preload("res://ui/folio/sites.gd")
const STONE=2
const RACK=Vector3(-89.5,0,-900.)
# X, -Z in the same survey as the atlas. Use the broad road south of
# Hupan rather than sending riders up the entrance steps or over the lawn.
const COURSE=[
	Vector2(-72,901),Vector2(-40,902),Vector2(35,876),
	Vector2(2,815),Vector2(66,798)]
const NAMES=["湖畔起点","餐厅南侧","南路转弯","清湖路口","题名石前"]
const RADII=[2.9,6.,7.,7.,5.]
const MINT=Color("74e9d1")
const GOLD=Color("ffcc73")
var game
var session
var fleet
var carrier
var _next:=0
var _elapsed:=0.
var _previous:=Vector2.INF
var _axis:=Vector2.ZERO
var _line:MeshInstance3D
var _gate:Label3D

func setup(world):
	game=world
	session=game.session
	var d:Dictionary=session.d
	var ride:Dictionary=d.ride
	game.street.place(RACK,-1.515,true,false,"hupan-ride")
	fleet=preload("res://after/fleet.gd").new()
	fleet.setup(game)
	if ride.get("parking") is Dictionary:game.street.restore_bikes(ride.parking)
	if d.box=="bike":
		for bike in game.street.all:
			if bike.is_bike and bike.bike_id==ride.get("basket"):
				carrier=bike
				break
		# Recover the single item if a later map removes this rack.
		if not carrier:
			if session.carrying():
				if d.community.carrier=="hand":
					d.community.carrier=""
					d.community.job=-1
					d.community.step=""
				else:
					var index:int=d.dispatch.items.find("hand")
					d.dispatch.items[index]="source"
					if d.dispatch.items.count("source")==2:d.dispatch.started=-1.
				session.post("调度  ·  接回音箱，手持物资已退回原站。")
			d.box="hand"
			ride.erase("basket")
			session.say("原车位已撤，音箱已交回你手中")
			session.changed()
	# The player resumes next to the parked bike, never halfway through a run.
	if d.race!="":_finish()
	_prepare_gate()

func snapshot():
	session.d.ride.parking=game.street.parked_bikes()
	# Resume on foot beside the vehicle, looking at it. A generic landing
	# at the driver's seat can leave the camera caught behind the cab.
	if game.mode not in ["ride","mount","dismount"] or not game.selected or game.selected.kind=="bike":return
	var stop=game.selected
	var axis:=Basis(Vector3.UP,stop.heading())
	var centre:Vector3=stop.pos()
	var side:float=stop.boarding_side
	for offset in [Vector3(side*1.65,0,.34),Vector3(-side*1.65,0,.34),Vector3(0,0,2.22)]:
		var p:Vector3=centre+axis*offset
		p.y=game.town.level(p)
		if game.town.surface(p) not in [1,2,3] or absf(p.y-centre.y)>.27:continue
		if not game.clear_segment(centre,p):continue
		session.d.outside=Vector2(p.x,-p.z)
		session.d.heading=atan2(p.x-centre.x,p.z-centre.z)
		session.d.pitch=-.21
		break

func _reachable(bike)->bool:
	if game.mode!="walk" or not bike or not bike.is_bike:return false
	if bike.kind=="cart":return session.close_to(bike.pos()+bike.visual.basis.z*.72,2.85)
	var at:Vector3=bike.visual.global_transform*Vector3(0,.94,-.641)
	return session.close_to(at,2.65,0.)

func can_load()->bool:
	if session.d.box!="hand" or carrier or not _reachable(game.near):return false
	var id:String=game.near.bike_id
	return game.near.kind=="bike" or session.loads(id)<fleet.capacity(id)

func can_unload()->bool:
	return session.d.box=="bike" and _reachable(carrier)

func load_box():
	carrier=game.near
	session.d.ride.basket=carrier.bike_id

func unload_box():
	session.d.ride.erase("basket")
	carrier=null

func loaded()->bool:
	return carrier!=null and game.selected==carrier

func cargo_transform()->Transform3D:
	if not carrier:return Transform3D.IDENTITY
	if carrier.kind=="cart":return carrier.visual.global_transform.translated_local(Vector3(.263,.66,.8))
	# tools/street/forge.py places the basket floor at (.791,-.641) on
	# the pivoting fork. Express this point in fork space before steering.
	var fork:Node3D=carrier.visual._fork
	return fork.global_transform.translated_local(Vector3(0,.791,-.641)-fork.position)

func cargo_pos()->Vector3:
	return cargo_transform().origin

func cargo_yaw()->float:
	return cargo_transform().basis.get_euler().y

func exposure(subjects:Array,filename:String,origin:Vector3)->String:
	var press:String=session.community.photo(subjects,filename) if session.community else ""
	if press!="" and not STONE in subjects:return press
	# Only called after a real PNG write and the depth/contrast pass. The
	# saved studio entry pose is the drone position, not the free lens.
	var center:Vector3=Sites.PLACES[STONE][3]
	var nearby:bool=game.avatar.position.distance_to(center)<=24. or (
		game.flight.active and origin.distance_to(center)<=24.)
	if not STONE in subjects:
		if nearby and game.cam.position.distance_to(center)<16.:
			return "未看清题名石，靠近一点，让石刻完整入镜"
		return ""
	if not nearby:return "照片已保存  ·  请先走到题名石附近或用无人机靠近"
	session.d.photo=session.d.day
	session.d.ride.shot=filename
	session.changed()
	return "定场照已收录  ·  今天可向小满免押借用音箱"

func _prepare_gate():
	# Only one active painted timing stripe, projected onto the survey.
	# Its matching route is visible in the atlas even before the start.
	_line=MeshInstance3D.new()
	_line.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_line.visibility_range_end=90.
	game.add_child(_line)
	_gate=Label3D.new()
	_gate.font=preload("res://ui/han.ttf")
	_gate.font_size=56
	_gate.pixel_size=.006
	_gate.outline_size=10
	_gate.billboard=BaseMaterial3D.BILLBOARD_ENABLED
	_gate.visibility_range_end=58.
	game.add_child(_gate)
	game.photo.visibility_changed.connect(_gate_visibility)
	game.hud.visibility_changed.connect(_gate_visibility)
	_gate_visibility()
	_show_gate()

func _gate_visibility():
	_line.visible=game.hud.visible and not game.photo.active
	_gate.visible=_line.visible

func _show_gate():
	var goal:Vector2=COURSE[_next]
	var first:=_next==0
	var forward:Vector2=goal.direction_to(COURSE[1]) if first else COURSE[_next-1].direction_to(goal)
	_axis=forward
	var right:=forward.orthogonal()
	var radius:float=RADII[_next]
	var mesh:=ImmediateMesh.new()
	var paint:=StandardMaterial3D.new()
	paint.shading_mode=BaseMaterial3D.SHADING_MODE_UNSHADED
	paint.cull_mode=BaseMaterial3D.CULL_DISABLED
	paint.vertex_color_use_as_albedo=true
	mesh.surface_begin(Mesh.PRIMITIVE_TRIANGLES,paint)
	var colour:=GOLD if first or _next==COURSE.size()-1 else MINT
	var n:=roundi(radius*5.)
	for i in n:
		for row in 2:
			mesh.surface_set_color(colour if (i+row)%2 else Color("26393d"))
			for uv in [Vector2.ZERO,Vector2.RIGHT,Vector2.ONE,Vector2.ZERO,Vector2.ONE,Vector2.DOWN]:
				var point:Vector2=goal+right*radius*(2.*(i+uv.x)/n-1.)+forward*.31*(row+uv.y-1.)
				var p:=Vector3(point.x,0.,-point.y)
				p.y=game.town.level(p)+.025
				mesh.surface_add_vertex(p)
	mesh.surface_end()
	_line.mesh=mesh
	_gate.position=Vector3(goal.x,0.,-goal.y)
	_gate.position.y=game.town.level(_gate.position)+1.74
	_gate.modulate=colour
	_gate.text="清湖骑行   ·   穿线计时" if first else ("终点" if _next==COURSE.size()-1 else "%02d   /   %s"%[_next,NAMES[_next]])
	if first and session.d.ride.has("best"):_gate.text+="\n个人最佳    %.2f 秒"%session.d.ride.best

func draw_course(atlas):
	var colour:=Color(MINT,.84)
	for i in range(COURSE.size()-1):
		atlas.draw_line(atlas.screen(COURSE[i]),atlas.screen(COURSE[i+1]),colour,3.,true)
	for i in COURSE.size():
		atlas.draw_circle(atlas.screen(COURSE[i]),7. if i==_next else 4.,GOLD if i==_next else MINT,true,-1.,true)

func step(dt:float):
	fleet.step(dt)
	var d:Dictionary=session.d
	var ride:Dictionary=d.ride
	var p:Vector3=game.avatar.position
	var pos:=Vector2(p.x,-p.z)
	var target:Vector2=COURSE[_next]
	var delta:=pos-target
	var previous:=_previous
	_previous=pos if game.mode=="ride" else Vector2.INF
	# Test the timing stripe, not the distance to a waypoint. Ride past
	# the end of a stripe and the marker stays up for another attempt.
	var across:bool=previous.is_finite() and (previous-target).dot(_axis)<0. and delta.dot(_axis)>=0. and absf(delta.cross(_axis))<=RADII[_next]
	if _next==0:
		if game.mode!="ride" or game.speed<1. or not across:return
		if game.selected.kind!="bike":return
		_elapsed=0.
		ride.pin=[d.destination,d.target]
		session.say("清湖计时  ·  骑过四道标线，下车结束")
		_next=1
		_show_gate()
	else:
		_elapsed+=dt
		if game.mode!="ride" or _elapsed>180.:
			cancel_race()
			return
		if across:
			_next+=1
			if _next==COURSE.size():
				ride.best=minf(_elapsed,ride.get("best",INF))
				session.post("清湖骑行  ·  %.2f 秒    个人最佳 %.2f 秒"%[_elapsed,ride.best])
				_finish()
				_show_gate()
				return
			_show_gate()
	d.target=COURSE[_next]
	d.destination=NAMES[_next]
	d.race="清湖骑行   %d / %d    %.1f 秒"%[_next,COURSE.size()-1,_elapsed]

func cancel_race():
	if _next==0:return
	_finish()
	_show_gate()
	session.say("计时结束  ·  回到湖畔起点可以再试")

func _finish():
	_next=0
	var d:Dictionary=session.d
	var pin=d.ride.get("pin")
	if pin is Array and pin.size()==2 and pin[0] is String and pin[1] is Vector2:
		d.destination=pin[0]
		d.target=pin[1]
	d.ride.erase("pin")
	d.race=""
	session.changed()
