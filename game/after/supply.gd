extends Node3D
## One physical shipment per source. A shipment can be at its source, in
## one pair of hands, on a numbered vehicle or signed for at one gate.
const START=Vector2(-335.1,862.1)
const RIXIN=Vector2(-334.1,864.3)
const SHENZI=Vector2(-234.95,843.25)
const Roads=preload("res://after/roads.gd")
const GATES=[Vector2(-253.,790.),Vector2(-358.6,809.2),Vector2(-390.,642.2),Vector2(-284.4,623.)]
const NAMES=["西南门","东南门","东北门","西北门"]
const ITEMS=["接力棒","饮水箱"]
const DEPOTS=[RIXIN,SHENZI]
const LABELS=["日新 · 接力器材","莘子园 · 补给"]
const CAST=preload("res://after/stage_cast.gd")
var world
var site:=""
var s
var order:Dictionary
var points:Array[Vector3]=[]
var stands=[]
var parcel:Node3D
var parcel_kind:=-1
var suggested:=Vector2.INF
var clock:=0.

static func initial()->Dictionary:
	return {"focus":false,"items":["source","source"],"gate":0,"runs":0,
		"started":-1.,"best":{},"finished":false,"last":0.,"reward":0}

static func valid(data:Dictionary)->bool:
	var model:=initial()
	for key in model:
		if typeof(data.get(key))!=typeof(model[key]):return false
	if data.items.size()!=2 or data.items.count("hand")>1:return false
	if not is_finite(data.started) or not is_finite(data.last) or data.runs<0 or data.last<0.:return false
	if data.items.count("source")==2 and data.started!=-1.:return false
	if data.items.count("source")<2 and data.started<0.:return false
	for key in data.best:
		if key not in NAMES or not data.best[key] is float or not is_finite(data.best[key]) or data.best[key]<0.:return false
	for item in data.items:
		if not item is String or item.is_empty():return false
	return data.gate>=0 and data.gate<GATES.size() and data.finished==(data.items.count("done")==2)

func _ready():
	order=s.d.dispatch
	if site!="":return
	world.extras.visibility_changed.connect(_people)
	world.hero.visibility_changed.connect(_people)
	for p in DEPOTS+GATES:
		var pos:=Vector3(p.x,0.,-p.y)
		pos.y=world.town.level(pos)
		points.append(pos)
		stands.append(null)
	# Removing a vehicle in a later map revision must not orphan its cargo.
	if world.trip and world.trip.fleet:
		for i in 2:
			var id:String=order.items[i]
			if id not in ["source","hand","done"] and not world.trip.fleet.position_of(id).is_finite():
				order.items[i]="source"
				if order.items.count("source")==2:order.started=-1.
				s.post("调度  ·  原车位已撤，物资退回领取点。")
	step(0.)

func _people():
	if parcel and order.items.has("hand"):parcel.visible=world.hero.visible
	for stand in stands:
		if stand:stand.staff.parent.visible=world.extras.visible

func step(dt:float):
	clock+=dt
	if site=="":
		if suggested.is_finite():
			var p:Vector3=world.avatar.position
			if not order.items.has("hand") or s.d.target!=suggested:suggested=Vector2.INF
			elif Vector2(p.x,-p.z).distance_to(suggested)>18.:
				_pin(order.gate+2)
		for i in points.size():
			var distance:=points[i].distance_squared_to(world.avatar.position)
			if distance>10000.:
				if stands[i]:stands[i].hide()
				continue
			if not stands[i]:
				var stand=load("res://after/booth.gd").new()
				stand.position=points[i]
				stand.index=i
				stand.world=world
				stand.order=order
				add_child(stand)
				stands[i]=stand
				stand.staff.parent.visible=world.extras.visible
			stands[i].show()
			stands[i].step(dt,clock,s.wet())
	var carrying:int=order.items.find("hand")
	if carrying<0:
		if parcel:parcel.hide()
		return
	if carrying!=parcel_kind:
		if parcel:parcel.queue_free()
		parcel_kind=carrying
		parcel=load("res://after/booth.gd").case_mesh(carrying)
		add_child(parcel)
	parcel.visible=site!="" or world.hero.visible
	if site=="":
		if parcel.visible:parcel.transform=CAST.carry(world.hero)
	else:parcel.transform=world.cam.transform*Transform3D(Basis(Vector3.UP,.4),Vector3(.26,-.52,-.53))

func place_name(i:int)->String:
	return LABELS[i] if i<2 else "运动场 · "+NAMES[i-2]

func _mark(title:String,p:Vector2):
	if s.d.race!="":
		s.say("骑行计时中，请先结束计时")
		return
	suggested=Vector2.INF
	s.d.destination=title
	s.d.target=p
	s.changed()

func _pin(i:int):
	_mark(place_name(i),DEPOTS[i] if i<2 else GATES[i-2])

func _point_to_load(id:String):
	if site!="":
		s.say("回到校园后可查车辆位置")
		return
	var p:Vector3=world.trip.fleet.position_of(id)
	if not p.is_finite():
		s.say("没有可用车位")
		return
	_mark("器材车" if id.begins_with("cart") else "电助力车",Vector2(p.x,-p.z))

func guide():
	if order.finished:return
	if order.items.has("hand"):
		_pin(order.gate+2)
		return
	var next:int=order.items.find("source")
	if next>=0:
		_pin(next)
		return
	if order.items.has("done"):
		for piece in order.items:
			if piece!="done":
				_point_to_load(piece)
				return
	_pin(order.gate+2)

func routing()->Vector2:
	# A driver aims for a legal pull-in. The saved destination remains the
	# desk so a dismount, return to title or phone marker always works.
	if site=="" and world.mode=="ride" and world.selected.kind=="cart" and s.d.target==GATES[order.gate]:
		return Roads.DROP[order.gate]
	return s.d.target

func elapsed()->float:
	if order.finished:return order.last
	if order.started<0.:return 0.
	return maxf(0.,(s.absolute_time()-order.started)/s.RATE)

func goal()->String:
	if s.alert_level()==3:return "先向值勤员说明情况，再交接物资"
	if order.finished:return "已送达  ·  +%d 币    Tab 查看成绩"%order.reward
	if routing()!=s.d.target:return "靠边卸货，步行到"+NAMES[order.gate]+"签收"
	var i:int=order.items.find("hand")
	if i>=0:return "手持"+ITEMS[i]+"  ·  装车或送"+NAMES[order.gate]
	if order.items.count("source")==2:return "日新领接力棒，莘子园取饮水箱"
	var at:int=order.items.find("source")
	if at>=0:return ("到日新取棒" if at==0 else "到莘子园取水")+"  ·  送往"+NAMES[order.gate]
	if order.items.has("done"):return "回车旁卸货  ·  最后一件送"+NAMES[order.gate]
	return "中心运动场"+NAMES[order.gate]+"  ·  取下物资交接"

func describe(i:int)->String:
	var state:String=order.items[i]
	if state=="source":return "日新待取" if i==0 else "莘子园待取"
	if state=="hand":return "手持"
	if state=="done":return "已签收"
	return "器材车上" if state.begins_with("cart") else "助力车上"

func phone(id:String):
	if s.d.race!="" and id!="dispatch_cancel":
		s.say("计时中，请先完成骑行或在地图上结束计时")
		return
	if id in ["dispatch_film","dispatch_focus"]:s.d.community.focus=false
	match id:
		"dispatch_focus":
			order.focus=true
			if order.finished:
				s.say("本趟已送达，选择再送一趟可继续")
				s.changed()
				return
			guide()
			s.say("赛前补给  ·  同一角门签收两件，180 秒内加 10 币")
		"dispatch_film":
			order.focus=false
			if s.d.room and s.d.result=="":
				_mark("敬信楼",s.Chapter.location("敬信楼"))
			elif s.d.box in ["bike","ground"] or s.d.loan!="" and s.d.result!="":
				s.Chapter.phone(s,"call_man")
			elif s.d.box=="owner" and s.d.minute<s.Chapter.DEPART and s.d.result=="":
				_mark("湖畔餐厅",s.Chapter.location("湖畔餐厅"))
			else:_mark("清湖放映点",s.Chapter.LAKE)
		"dispatch_gate":
			if order.finished or order.items.has("done"):
				s.say("已有签收记录，本趟不能改门")
				return
			order.gate=(order.gate+1)%GATES.size()
			_pin(order.gate+2)
			s.say("收件改到"+NAMES[order.gate])
		"dispatch_finish":_pin(order.gate+2)
		"dispatch_vehicle","dispatch_cart":
			if site!="":
				s.say("请先回到校园")
				return
			_point_to_load("cart-rixin" if id=="dispatch_cart" else world.trip.fleet.nearest())
		"dispatch_next":
			if not order.finished:
				s.say("本趟尚未送齐")
				return
			_restart()
		"dispatch_cancel":
			if order.started<0. or order.finished:return
			_restart(false)
			s.post("体育部  ·  本趟已取消，物资退回原站，没有结算。")
		"dispatch_0","dispatch_1":
			var i:=int(id.right(1))
			var state:String=order.items[i]
			if state=="source":_pin(i)
			elif state in ["hand","done"]:_pin(order.gate+2)
			else:_point_to_load(state)
	s.changed()

func _restart(next_gate:=true):
	order.items=["source","source"]
	order.started=-1.
	order.finished=false
	order.focus=true
	if next_gate:order.gate=(order.gate+1)%GATES.size()
	guide()
	s.changed()

func departing()->bool:
	if not world.near or s.carrying() or not order.items.has(world.near.bike_id):return false
	var p:Vector3=world.avatar.position
	var q:=Vector2(p.x,-p.z)
	return q.distance_to(GATES[order.gate])>28. and q.distance_to(Roads.DROP[order.gate])>14.

func context():
	if site!="" or not world.trip:return
	if order.finished:
		if s.close_to(points[order.gate+2],3.):s.option("supply_next","下一趟 · 换角门")
		return
	var held:int=order.items.find("hand")
	var fleet=world.trip.fleet
	var id:String=fleet.nearby()
	if held>=0:
		for gate in GATES.size():
			if s.alert_level()==3 or not s.close_to(points[gate+2],3.1):continue
			if order.gate==gate:s.option("supply_deliver","交给"+NAMES[gate]+" · "+ITEMS[held])
			elif not order.items.has("done"):s.option("supply_gate"+str(gate),"改在"+NAMES[gate]+"交接")
		if id!="" and fleet.capacity(id)>s.loads(id):
			s.option("supply_load","装车 · "+ITEMS[held])
		if s.close_to(points[held],2.85):s.option("supply_back","退回"+ITEMS[held])
	elif not s.carrying():
		for i in 2:
			if order.items[i]=="source" and s.close_to(points[i],2.85):
				s.option("supply_take"+str(i),"领取"+ITEMS[i])
			if id!="" and order.items[i]==id:
				s.option("supply_get"+str(i),"卸下"+ITEMS[i])

func act(id:String):
	var held:int=order.items.find("hand")
	var fleet=world.trip.fleet
	var i:=int(id.right(1))
	if id=="supply_next":
		_restart()
		return
	if id.begins_with("supply_gate"):
		order.gate=i
		s.say("已改到"+NAMES[i]+"，按交互键交接")
	elif id.begins_with("supply_take") and not s.carrying() and order.items[i]=="source":
		if order.started<0.:order.started=s.absolute_time()
		order.items[i]="hand"
		s.say("领到"+ITEMS[i]+"  ·  靠近车尾可装车")
	elif id.begins_with("supply_get") and not s.carrying() and order.items[i]==fleet.nearby():
		order.items[i]="hand"
		s.say("卸下"+ITEMS[i]+"  ·  送到"+NAMES[order.gate])
	elif held>=0:
		match id:
			"supply_load":
				var carrier:String=fleet.nearby()
				if carrier=="" or s.loads(carrier)>=fleet.capacity(carrier):return
				order.items[held]=carrier
				s.say("装车完成  ·  可驾驶出发" if fleet.records[carrier].loan=="signed" else "装车完成  ·  登记后可出发")
			"supply_back":
				order.items[held]="source"
				if order.items.count("source")==2:order.started=-1.
				s.say("已退回领取点")
			"supply_deliver":
				order.items[held]="done"
				if order.items.count("done")==2:
					order.last=elapsed()
					order.finished=true
					order.runs+=1
					var key:String=NAMES[order.gate]
					order.best[key]=minf(order.last,order.best.get(key,INF))
					order.reward=(35 if order.gate>=2 else 25)+(10 if order.last<=180. else 0)
					s.d.cash+=order.reward
					s.post("体育部  ·  %s签收，用时 %.1f 秒，报酬 %d 币。"%[key,order.last,order.reward])
				else:
					s.say("已签收一箱，还差另一箱")
	order.focus=true
	guide()
	s.d.community.focus=false
	if id.begins_with("supply_take"):
		# Only recommend a nearby rack with a spare cargo slot. On foot the
		# runner can still select the receiving desk in the phone.
		var priority:=["cart-rixin",fleet.nearest()]
		for carrier in priority:
			if carrier=="" or fleet.capacity(carrier)<=s.loads(carrier):continue
			if world.avatar.position.distance_to(fleet.position_of(carrier))>16.:continue
			_point_to_load(carrier)
			if s.d.race=="":suggested=s.d.target
			break
	s.changed()
