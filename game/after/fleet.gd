extends RefCounted
## Shared assisted bicycles and a low-speed campus cargo cart. Street owns
## parking transforms, the campaign owns loans, wear and charge by rack ID.
const Stops=preload("res://street/stops.gd")
const Parts=preload("res://after/fleet_mesh.gd")
const Cart=preload("res://after/fleet_cart.gd")
const Roads=preload("res://after/roads.gd")
const LOAN_HINT="已登记借用，选驾驶上车"
const Sites=preload("res://after/fleet_sites.gd")
const RACKS=Sites.RACKS
const STATIONS=Sites.STATIONS
const NAMES={"assist":"载物助力车","cart":"低速器材车"}
var game
var s
var all:Dictionary={}
var records:Dictionary={}
var crates:Dictionary={}
var _lights:Dictionary={}
var _chassis:=CollisionShape3D.new()
var _sweep:=PhysicsShapeQueryParameters3D.new()
var _bounce:=0.
var _warning:=0.
var _board_id:=""
var _box_meshes:Array[Mesh]=[]
var _scan:=0.
var _service:=0.
var _flash:=0.

# Street retains a small transform and a real parked collider for every
# vehicle. Wheel meshes, labels, cargo and lamps are local to the viewer.
class Marker extends Node3D:
	func roll(_angle:float,_crank:float,_steer:float,_parked:bool):pass

func setup(world):
	game=world
	s=world.session
	var ride:Dictionary=s.d.ride
	if not ride.get("fleet") is Dictionary:ride.fleet={}
	records=ride.fleet
	var mesh:=Parts.new()
	var holder:=Node3D.new()
	for dye in [Parts.GOLD,Parts.BLUE,Color("864b94")]:
		_box_meshes.append(mesh.crate(holder,Vector3.ZERO,dye).mesh)
	holder.free()
	var shape:=BoxShape3D.new()
	shape.size=Cart.SIZE
	_chassis.shape=shape
	_chassis.position=Cart.CENTRE
	_chassis.disabled=true
	game.avatar.add_child(_chassis)
	_sweep.shape=shape
	for key in RACKS:
		var is_cart:bool=key.begins_with("cart")
		var stop:Stops.Stop=game.street.place(RACKS[key],Sites.YAW[key],true,true,key,Marker.new())
		all[key]=stop
		mesh.bay(game.street,stop.rack,game.town,is_cart)
		stop.kind="cart" if is_cart else "assist"
		if is_cart:
			var body:CollisionShape3D=stop.body.get_child(0)
			body.shape=shape
			body.position=Cart.CENTRE
		if not records.get(key) is Dictionary:records[key]={}
		var record:Dictionary=records[key]
		if record.get("loan") not in ["free","taken","signed"]:record.loan="free"
		for field in ["energy","damage"]:
			var value=record.get(field)
			if not value is float or not is_finite(value):value=100. if field=="energy" else 0.
			record[field]=clampf(value,0.,100.)
		if not record.get("plugged") is float or not is_finite(record.plugged):
			record.plugged=-1.
		if not record.get("metres") is float or not is_finite(record.metres):
			record.metres=0.
		if ride.get("basket")==key:_show(stop)
	_charge()

func _swap(stop:Stops.Stop,model:Node3D):
	var previous:=stop.visual
	model.transform=previous.transform
	previous.get_parent().add_child(model)
	stop.visual=model
	previous.queue_free()

func serial(id:String)->int:
	return RACKS.keys().find(id)+3

func _show(stop:Stops.Stop):
	var id:=stop.bike_id
	if crates.has(id):return
	var cart:=stop.kind=="cart"
	var number:=serial(id)
	if cart:
		var model:=Cart.new(number)
		_swap(stop,model)
		crates[id]=model.boxes
	else:
		var model:=Stops.Cycle.new()
		_swap(stop,model)
		for z in [-.54,.54]:
			var tyre=Stops.Contact.new(.42,.76,.65)
			tyre.position.z=z
			model.add_child(tyre)
		crates[id]=[Parts.new().assist(model,number)]
	_lights[id]=Parts.Lights.new(stop.visual,cart)
	stop.visual.roll(stop.wheel,stop.crank,0.,true)

func _stream():
	for id in all:
		var stop:Stops.Stop=all[id]
		var p:=stop.pos()
		var d:float=minf(game.avatar.position.distance_squared_to(p),game.cam.position.distance_squared_to(p))
		if d<10000. or game.selected==stop or game.near==stop or s.d.ride.get("basket")==id:
			_show(stop)
		elif d>14400. and crates.has(id):
			_swap(stop,Marker.new())
			crates.erase(id)
			_lights.erase(id)

func _render_cargo():
	for id in crates:
		# Relay and drinking water occupy slots in that order. A mutual-aid
		# parcel follows either one, so removing the first case packs forward.
		var amount:int=s.loads(id)
		var items:Array=s.d.dispatch.items
		for index in crates[id].size():
			var case:MeshInstance3D=crates[id][index]
			case.visible=index<amount
			if not case.visible:continue
			var item:=2
			if index==0 and items[0]==id:item=0
			elif items[1]==id and index==int(items[0]==id):item=1
			if case.mesh!=_box_meshes[item]:case.mesh=_box_meshes[item]

func _charge():
	# The timestamp follows the campaign clock, including indoor visits.
	var now:float=s.absolute_time()
	for id in all:
		var record:Dictionary=records[id]
		if record.plugged<0.:continue
		if record.loan!="free" or record.energy>=100.:
			record.plugged=-1.
			continue
		record.energy=minf(100.,record.energy+maxf(0.,now-record.plugged)*.85)
		record.plugged=now

func step(dt:float):
	_board_id=""
	_bounce=maxf(0.,_bounce-dt)
	_warning=maxf(0.,_warning-dt)
	_scan-=dt
	_service-=dt
	if _scan<=0. or game.near and game.near.kind!="bike" and not crates.has(game.near.bike_id):
		_scan=.2
		_stream()
	if _service<=0.:
		_service=2.
		_charge()
	_render_cargo()

func nearby()->String:
	var stop=game.near
	if game.mode!="walk" or not stop or stop.kind=="bike":return ""
	if not s.close_to(stop.pos(),3.05):return ""
	return stop.bike_id

func capacity(id:String)->int:
	if not all.has(id):return 0
	return (2 if all[id].kind=="cart" else 1)-int(s.d.box=="bike" and s.d.ride.get("basket")==id)

func position_of(id:String)->Vector3:
	return all[id].pos() if all.has(id) else Vector3.INF

func station(id:String)->String:
	return STATIONS.get(id.get_slice("-",1),"")

func nearest(kind:="")->String:
	var best:=INF
	var choice:=""
	for id in all:
		if kind!="" and all[id].kind!=kind:continue
		var dist:float=game.avatar.position.distance_squared_to(position_of(id))
		if dist<best:
			choice=id
			best=dist
	return choice

func context():
	var id:=nearby()
	if id=="":return
	var r:Dictionary=records[id]
	var vehicle:String=NAMES[all[id].kind]
	if r.loan!="signed":
		var charge:="  ·  %d%%"%ceili(r.energy)
		s.option("fleet_sign",("登记借用" if r.loan=="free" else "补办借用")+vehicle+charge)
	if not s.carrying():
		var trip:="  ·  %.1f km"%(r.metres/1000.) if r.metres>=100. else ""
		s.option("fleet_board",("未经登记开走" if r.loan=="free" else "驾驶")+vehicle+trip)
	if r.loan!="free" and not _loaded(id):
		s.option("fleet_return","还车并接电" if _dock(id)!="" else "归还"+vehicle)
	if r.loan=="signed" and (r.damage>=30. or r.energy<10.):
		s.option("fleet_tow","车辆救援 · 送往空闲泊位")
	if r.damage>0. or r.energy<97.:
		var price:=_cost(r)
		s.option("fleet_restore","维修换电 · %d"%price if s.d.cash>=price else "申请免费应急补给")

func _loaded(id:String)->int:
	return s.loads(id)+int(s.d.box=="bike" and s.d.ride.get("basket")==id)

func _cost(r:Dictionary)->int:
	return ceili(.11*r.damage+.025*(100.-r.energy))

func can_board(stop:Stops.Stop)->bool:
	var requested:=_board_id==stop.bike_id
	_board_id=""
	if nearby()!=stop.bike_id:return false
	if requested or records[stop.bike_id].loan!="free":return true
	s.say("请先选择借用方式")
	return false

func _dock(id:String)->String:
	var p:=position_of(id)
	if _road(p)!="plaza":return ""
	for key in all:
		if p.distance_squared_to(all[key].rack.origin)<16.:return key
	return ""

# Send a damaged vehicle or one blocking a lane to the closest empty
# matching bay. Preserve the actual cargo and its ownership throughout.
func _tow(stop:Stops.Stop)->bool:
	var query:=PhysicsShapeQueryParameters3D.new()
	var body:CollisionShape3D=stop.body.get_child(0)
	query.shape=body.shape
	query.collision_mask=1|2|4|8|16
	query.exclude=[stop.body.get_rid()]
	var best:=INF
	var dest:=""
	for id in all:
		var peer:Stops.Stop=all[id]
		if peer.kind!=stop.kind:continue
		var d:=peer.rack.origin.distance_squared_to(stop.pos())
		if d<9. or d>=best:continue
		query.transform=peer.rack*body.transform
		if not game.get_world_3d().direct_space_state.intersect_shape(query,1).is_empty():continue
		best=d
		dest=id
	if dest=="":
		s.say("暂无空位，请先在路边维修或还车")
		return false
	stop.visual.transform=all[dest].rack
	stop.visual.roll(stop.wheel,stop.crank,0.,true)
	stop.active(true)
	game.near=null
	_scan=0.
	return true

func act(action:String):
	var id:=nearby()
	if id=="":return
	var r:Dictionary=records[id]
	match action:
		"fleet_sign","fleet_return":
			if action=="fleet_return" and _loaded(id)>0:
				s.say("请先卸下全部货物")
				return
			if action=="fleet_return" and _road(position_of(id))=="road" and not _tow(all[id]):return
			var recover:bool=r.loan=="taken"
			r.loan="signed" if action=="fleet_sign" else "free"
			if recover and not records.values().any(func(row):return row.loan=="taken"):
				s.resolve("unauthorized")
			var dock:=_dock(id)
			r.plugged=s.absolute_time() if dock!="" and r.loan=="free" else -1.
			if r.loan=="signed":s.say(LOAN_HINT)
			elif dock!="":s.say("已还车 · "+station(dock)+"站充电中")
			else:s.say("已还车，车辆留在原处")
		"fleet_tow":
			if r.loan!="signed" or r.damage<30. and r.energy>=10.:return
			if not _tow(all[id]):return
			var p:=position_of(id)
			s.d.target=Vector2(p.x,-p.z)
			s.d.destination=station(_dock(id))+"泊位"
			s.say("救援已送车到"+s.d.destination+"，到站后可维修换电")
		"fleet_board":
			if not s.carrying():
				_board_id=id
				game.request=true
		"fleet_restore":
			var price:=_cost(r)
			if s.d.cash>=price:
				s.d.cash-=price
				r.energy=100.
				r.damage=0.
				s.say("已换电并修复，花费 %d"%price)
			else:
				r.energy=maxf(r.energy,32.)
				r.damage=minf(r.damage,42.)
				s.say("应急维修完成，可低速行驶")
	s.changed()

func boarded(stop:Stops.Stop):
	_show(stop)
	var r:Dictionary=records[stop.bike_id]
	r.plugged=-1.
	if r.loan=="free":
		r.loan="taken"
		s.incident("unauthorized",stop.pos())
		s.say("未登记用车，请停车补办或卸货归还")
	elif r.loan=="signed" and s.message==LOAN_HINT:
		s.remaining=0.
	s.changed()

func status()->String:
	var stop=game.selected
	if not stop or stop.kind=="bike" or game.mode!="ride":return ""
	var r:Dictionary=records[stop.bike_id]
	return "%s   电量 %d%%   损伤 %d%%   载货 %d/%d"%[
		"器材车" if stop.kind=="cart" else "助力车",
		ceili(r.energy),roundi(r.damage),_loaded(stop.bike_id),crates[stop.bike_id].size()]

func vehicle_collision(on:bool):
	if not on:
		for lamps in _lights.values():lamps.toggle(false,false)
	_sweep.collision_mask=game.avatar.collision_mask
	_chassis.disabled=not on

func _road(p:Vector3)->String:
	return s.traffic.road(p) if s.traffic else Roads.kind(game.town,p)

func _permitted(p:Vector3,axis:Basis,cart:bool)->bool:
	# Only the contact patches count. A stem over a kerb does not stall
	# the vehicle. Check the whole tread rectangle against stairs and water.
	for z in ([-.81,.81] if cart else [-.54,.54]):
		for x in ([-.553,.553] if cart else [0.]):
			var wheel:=p+axis*Vector3(x,0,z)
			var kind:=_road(wheel)
			if kind=="blocked" or cart and kind=="walk":return false
			if absf(game.town.level(wheel)-p.y)>.21:return false
	return true

func _hit(r:Dictionary,impact:float):
	if impact<2.15 or _bounce>0.:return
	_bounce=1.5
	r.damage=minf(100.,r.damage+impact*2.9)
	s.incident("collision",game.avatar.position,2 if impact>=6. else 1)
	s.say("车辆受损 %d%%  ·  下车可维修"%roundi(r.damage))
	s.changed()

func drive(input:Vector2,dt:float,brake:bool):
	var stop:Stops.Stop=game.selected
	var cart:=stop.kind=="cart"
	var r:Dictionary=records[stop.bike_id]
	var load_count:=_loaded(stop.bike_id)
	var wetness:float=game.climate.wetness
	var cap:float=(6.7-load_count*.6 if cart else 8.4-load_count*.8)*(1.-wetness*.17)
	if _road(game.avatar.position)!="road":cap=minf(cap,3.1 if cart else 4.15)
	cap*=1.-r.damage*.005
	if r.energy<=0. or r.damage>=95.:cap=minf(cap,1.2 if cart else 2.65)
	var v:float=game.speed
	var accel:float=(2.25 if cart else 3.7)/(1.+load_count*.22)
	var decel:float=(5.6 if cart else 6.3)*(1.-wetness*.28)/(1.+load_count*.09)
	if brake:v=move_toward(v,0.,dt*decel)
	elif input.y<0.:v=move_toward(v,cap,dt*accel)
	elif input.y>0.:v=move_toward(v,-minf(1.92,cap),dt*(decel if v>.0 else 1.5))
	else:v=move_toward(v,0.,dt*(.81 if cart else .47))
	var turn:=lerpf(.625,.22,smoothstep(1.9,8.,absf(v)))
	game.steer=lerpf(game.steer,0. if brake else -turn*input.x,1.-exp(-dt*7.6))
	var rate:float=v*tan(game.steer)/(1.62 if cart else 1.08)
	var heading:float=game.heading+rate*dt
	var axis:=Basis(Vector3.UP,heading)
	var old:Vector3=game.avatar.position
	var offset:Vector3=-axis.z*v*dt
	# Rear axle stays on its tangent while the front end swings around.
	if cart:offset+=(game.avatar.basis.z-axis.z)*.81
	var candidate:=old+offset
	candidate.y=game.town.level(candidate)
	var distance:=0.
	var allowed:bool=_permitted(candidate,axis,cart) and game.boundary.distance_out(candidate)<=game.boundary.BEGIN
	if not allowed:
		if _warning<=0. and absf(v)>.01:
			s.say("前方不可通行，请倒车绕行")
			_warning=3.
		v=0.
	elif absf(v)>.0001:
		var overlap:=false
		if cart:
			_sweep.transform=Transform3D(axis,candidate+Cart.CENTRE)
			overlap=not game.get_world_3d().direct_space_state.intersect_shape(_sweep,1).is_empty()
		if overlap or game.avatar.test_move(Transform3D(axis,old),offset):
			_hit(r,absf(v))
			v=0.
		else:
			game.avatar.position=candidate
			game.avatar.basis=axis
			game.heading=heading
			distance=v*dt
	var dusk:bool=game.climate.sun_dir.y<.08 or wetness>.38
	# Mechanical steering is positive to the left. Illuminate the matching
	# amber lens while the handlebar or steering wheel is turned.
	if absf(game.steer)<.125:_flash=0.
	else:_flash=fposmod(_flash+dt,.76)
	var indicator:int=-signi(roundi(game.steer*4.)) if _flash<.38 else 0
	_lights[stop.bike_id].toggle(dusk and r.energy>0.,brake or (input.y>0. and game.speed>0.),v<-.05,indicator)
	game.speed=v
	game.avatar.velocity=Vector3.ZERO
	if not cart:game.lean=lerpf(game.lean,clampf(atan(rate*v/9.81)*.42,-.31,.31),1.-exp(-dt*7.))
	stop.wheel=fposmod(stop.wheel+distance/(.252 if cart else .34),TAU)
	if input.y!=0.:stop.crank=fposmod(stop.crank+distance/.825,TAU)
	stop.visual.position=game.avatar.position
	stop.visual.rotation=Vector3(0,game.heading,game.lean)
	stop.visual.roll(stop.wheel,stop.crank,game.steer,false)
	if distance!=0.:
		var power:float=(.019 if cart else .023)*(1.+load_count*.19+wetness*.06)
		r.energy=maxf(0.,r.energy-absf(distance)*power)
		r.metres+=absf(distance)
