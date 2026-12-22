extends RefCounted
## Owned by the title/arrival layer for the lifetime of one playthrough.
## d contains values only. world, panel and stage are short-lived views.
const Slot=preload("res://after/slot.gd")
const Chapter=preload("res://after/qinghu.gd")
const Supply=preload("res://after/supply.gd")
const Community=preload("res://after/community.gd")
const Armory=preload("res://after/armory.gd")
const Doors=preload("res://interiors/doors.gd")
const RATE=.10
var slot=Slot.new()
var agenda=preload("res://after/agenda.gd").new()
var directory:=""
var d:Dictionary
var site:=""
var world
var stage
var panel
var patrol
var traffic
var supply
var community
var weapons
var sound:AudioStreamPlayer
var actions:Array[Dictionary]=[]
var message:=""
var remaining:=0.
var dirty:=false
var since_save:=0.
var drop_at:=Vector3.INF

func _init():
	Chapter.register(agenda)

static func defaults()->Dictionary:
	var home:=Chapter.location("湖畔餐厅")
	var data:={
		"album":"","day":1,"minute":Chapter.START,"rain":false,
		"cash":50,"ride":{},"npc":{},"race":"","cargo":Vector3.ZERO,"history":{},
		"target":home,"destination":"湖畔餐厅","outside":home,
		"heading":deg_to_rad(Doors.SITES["湖畔餐厅"][4]),"inside":"",
		"position":Vector3.ZERO,"yaw":0.,"pitch":0.
	}
	data.merge(Chapter.initial())
	data.merge({"dispatch":Supply.initial(),"traffic":{},"alert":{},"community":Community.initial()})
	data.armory=Armory.initial()
	return data

func start(rain:bool,wheels:=false,life:=false):
	d=defaults()
	d.rain=rain
	d.album=str(int(Time.get_unix_time_from_system()*1000000))
	directory=slot.path+d.album+"/"
	if life:
		d.outside=Community.START
		d.heading=-.116
		d.pitch=-.128
		d.community.focus=true
		d.destination="鼎新楼 · 迟夏"
		d.target=Community.People[0].at
		post("校园圈  ·  迟夏在鼎新楼约稿。打开手机按 C 查看全校委托，或去地图找摊位。")
		return
	if wheels:
		d.outside=Supply.START
		d.heading=-.108
		d.pitch=-.14
		d.dispatch.focus=true
		d.destination="日新 · 接力器材"
		d.target=Supply.RIXIN
		post("体育部  ·  领第一件时开始计时。同一角门收齐两件，180 秒内加 10 币。")
		say("领取接力棒后，右边有双货位器材车    ·    Tab 查看任务")
		return
	changed()
	say("阿沅发来一条消息    ·    Tab 打开手机")

func restore()->bool:
	var example:=defaults()
	for name in ["save.bin","last.bin"]:
		var candidate:Dictionary=slot.read_file(name)
		if candidate.is_empty():continue
		# The v3.2 binary envelope, album and names are unchanged.
		candidate.merge({"dispatch":Supply.initial(),"traffic":{},"alert":{},"community":Community.initial()})
		if not candidate.has("armory"):candidate.armory=Armory.initial()
		var valid:=true
		for key in example:
			if typeof(candidate.get(key))!=typeof(example[key]):
				valid=false
				break
		if not valid or candidate.day<1 or not (candidate.minute>=0. and candidate.minute<1440.):continue
		if not Supply.valid(candidate.dispatch):continue
		if not preload("res://after/patrol.gd").valid(candidate.alert):continue
		if not Community.valid(candidate.community):continue
		if not Armory.valid(candidate.armory,candidate.day):continue
		if int(candidate.box=="hand")+candidate.dispatch.items.count("hand")+int(candidate.community.carrier=="hand")>1:continue
		if candidate.box not in ["owner","hand","bike","ground","screen"]:continue
		if candidate.inside!="" and not Doors.SITES.has(candidate.inside):continue
		if not candidate.position.is_finite() or not candidate.outside.is_finite():continue
		d=candidate
		directory=slot.path+d.album+"/"
		if name=="last.bin":say("已从上一次有效存档恢复")
		return true
	return false

func attach(scene,code:String):
	world=scene
	site=code
	actions.clear()
	stage=load("res://after/stage.gd").new()
	panel=load("res://after/panel.gd").new()
	patrol=load("res://after/patrol.gd").new()
	supply=Supply.new()
	community=Community.new()
	if site=="":
		traffic=load("res://after/traffic.gd").new()
		traffic.world=world
		traffic.s=self
		world.add_child(traffic)
	for part in [stage,patrol,supply,community,panel]:
		part.world=world
		part.s=self
		part.site=site
		world.add_child(part)
	if site=="" and world.get("stride"):
		weapons=load("res://after/weapons.gd").new()
		weapons.world=world
		weapons.s=self
		world.add_child(weapons)
	sound=AudioStreamPlayer.new()
	sound.stream=preload("res://sound/chime.wav")
	sound.volume_db=-16.
	world.add_child(sound)
	panel.hide()
	sync_clock()

func detach():
	if is_instance_valid(weapons):weapons.queue_free()
	actions.clear()
	world=null
	panel=null
	stage=null
	patrol=null
	traffic=null
	supply=null
	community=null
	weapons=null
	sound=null
	site=""

func capture():
	if not is_instance_valid(world):return
	d.inside="" if site=="" else world.visit.title
	d.position=world.avatar.position
	d.yaw=world.yaw
	d.pitch=world.pitch
	if site=="":
		d.outside=Vector2(d.position.x,-d.position.z)
		d.heading=world.yaw
		world.trip.snapshot()

func save()->bool:
	capture()
	since_save=0.
	dirty=false
	if slot.write(d):return true
	say("存档失败，请检查可用空间后重试")
	return false

func changed():
	dirty=true

func phone_open()->bool:
	return is_instance_valid(panel) and panel.opened

func carrying()->bool:
	return d.box=="hand" or d.dispatch.items.has("hand") or d.community.carrier=="hand"

func loads(id:String)->int:
	return d.dispatch.items.count(id)+int(d.community.carrier==id) if id!="" else 0

func incident(kind:String,pos:Vector3,severity:int=1):
	if patrol:patrol.incident(kind,pos,severity)

func resolve(kind:String):
	if patrol:patrol.resolve(kind)

func alert_level()->int:
	return patrol.level() if patrol else 0

func depart(destination:String):
	stage.depart(destination)
	patrol.depart(destination)

func say(text:String):
	message=text
	remaining=4.

func post(text:String):
	say(text)
	d.messages.append("%02d:%02d  "%[int(d.minute/60),int(d.minute)%60]+text)
	if d.messages.size()>32:d.messages.pop_front()
	if is_instance_valid(sound) and DisplayServer.get_name()!="headless":sound.play()
	changed()

func absolute_time()->float:
	return (d.day-1)*1440.+d.minute

func wet()->bool:
	return d.rain and d.day==1 and d.minute>=Chapter.DEPART and d.minute<1200.

func advance(minutes:float):
	agenda.advance(self,minutes)

func sync_clock():
	var clock=world.climate if site=="" else world.visit
	clock.hour=d.minute/60.
	clock.auto_season=false
	clock.rate=RATE
	clock.weather=int(wet())
	if site=="" and d.box=="bike":d.cargo=world.trip.cargo_pos()

func tick(dt:float):
	remaining=maxf(0.,remaining-dt)
	if site=="" and d.community.energy<100.:
		if world.mode=="sit":rest(15.*dt)
		elif world.mode=="walk" and phone_open():rest(8.*dt)
	advance(dt*RATE)
	sync_clock()
	if site=="":world.trip.step(dt)
	if traffic:traffic.step(dt)
	stage.step(dt)
	patrol.step(dt)
	supply.step(dt)
	community.step(dt)
	if weapons:weapons.step(dt)
	context()
	panel.step(dt)
	since_save+=dt
	if dirty or since_save>=12.:save()

func rest(amount:=100.):
	var body:Dictionary=d.community
	body.energy=minf(100.,body.energy+amount)
	if body.energy>=22.:body.tired=false

func caught():
	d.chase=""
	d.caught=true
	if site=="":
		if world.flight.active:world.flight.toggle(world)
		if world.mode=="ride":world.stopping=true
	post("小满追上了你  ·  归还、解释或补办借用")
	changed()

func option(id:String,label:String):
	actions.append({"id":id,"label":label})

func close_to(point,limit:=2.8,height:=1.0)->bool:
	if point==null or world.avatar.position.distance_squared_to(point)>limit*limit:return false
	var a:Vector3=world.avatar.position+Vector3.UP*1.42
	var ray:=PhysicsRayQueryParameters3D.create(a,point+Vector3.UP*height,1)
	return world.get_world_3d().direct_space_state.intersect_ray(ray).is_empty()

func floor_spot()->Vector3:
	# Check both the supporting surface and clearance around a portable box.
	var start:Vector3=world.avatar.position
	var point:=start-Vector3(sin(world.yaw),0,cos(world.yaw))*.83
	var space=world.get_world_3d().direct_space_state
	if site=="":
		point.y=world.town.level(point)
		if world.town.surface(point)==6:return Vector3.INF
	else:
		var ray:=PhysicsRayQueryParameters3D.create(point+Vector3.UP*.4,point-Vector3.UP*.4,1)
		var hit=space.intersect_ray(ray)
		if hit.is_empty() or hit.normal.y<.92:return Vector3.INF
		point=hit.position
	if absf(point.y-start.y)>.22 or not close_to(point,1.,.22):return Vector3.INF
	var test:=PhysicsShapeQueryParameters3D.new()
	test.shape=BoxShape3D.new()
	test.shape.size=Vector3(.53,.45,.53)
	test.transform.origin=point+Vector3.UP*.25
	test.collision_mask=1 if site!="" else 3
	if not space.intersect_shape(test,1).is_empty():return Vector3.INF
	return point

func context():
	actions.clear()
	if site=="" and (world.mode!="walk" or world.flight.active):return
	if site=="" and world.get("stride") and world.stride.airborne:return
	if patrol:patrol.context()
	var fleet=world.trip.fleet if site=="" and world.trip else null
	var departing:bool=fleet and ((supply and supply.departing()) or (community and community.departing()))
	if departing:fleet.context()
	if community:community.context()
	if supply:supply.context()
	if fleet and not departing:fleet.context()
	var hand:bool=d.box=="hand"
	var free_hands:bool=not carrying()
	var owner:=close_to(stage.person("man"),3.)
	var at_box:bool=d.box=="owner" and close_to(stage.box_location(),2.6,.24)
	if owner and hand:
		option("return","归还音箱" if d.loan!="taken" else "解释并归还音箱")
	if owner and ((d.box=="owner" and free_hands) or (hand and d.loan=="taken")):
		if d.photo==d.day:option("photo","出示定场照 · 免押借用")
		option("borrow","押金 30 · "+("借音箱" if not hand else "补办借用"))
		if d.photo!=d.day:option("photo","询问摄影换借")
	if at_box and free_hands:option("take","直接拿走音箱")
	if free_hands and d.box=="ground" and site==d.box_site and close_to(d.box_pos,2.4,.25):
		option("pick","拾起音箱")
	if site=="":
		if close_to(stage.anchor("screen"),4.,.5):
			if hand and d.result=="":option("connect","接上放映音箱")
			if d.box=="screen" and free_hands:option("collect","取回音箱")
		if close_to(stage.person("yuan"),3.):
			option("yuan","与阿沅交谈")
			if d.result=="" and d.chase=="" and alert_level()==0:option("wait","等到 19:00 首映")
		if hand and world.trip.can_load():option("load","将音箱装入车筐")
		if free_hands and d.box=="bike" and world.trip.can_unload():option("unload","从车筐取出音箱")
	elif site=="jingxin" and close_to(stage.person("cheng"),3.2):
		if not d.room and d.result=="" and d.minute<Chapter.RESERVE:option("reserve","向程川借放映教室")
		else:option("cheng","与程川交谈")
		if d.room and d.result=="" and d.chase=="" and alert_level()==0:option("wait","等到 19:00 首映")
	if site=="" and actions.is_empty() and not world.near and world.doorway=="" and not world.greet_ready and community and community.passerby():
		option("life_hint","问同学 · 附近谁需要帮忙")
		option("life_market","问同学 · 市集怎么走")
	# Keep the underlying door, seat and bike reachable with the same keys.
	if not actions.is_empty() or not free_hands:
		if site!="":
			if world.at_door():option("exit","离开"+world.visit.title)
		elif world.doorway!="":option("interact","进入"+world.doorway)
		elif world.near and free_hands and world.near.kind=="bike":
			option("interact","骑车" if world.near.is_bike else "坐下")
		if hand:
			drop_at=floor_spot()
			option("drop","在脚边放下音箱")

func act(id:String):
	if id.begins_with("dispatch_"):
		if supply:supply.phone(id)
		return
	if id.begins_with("nav_") or id.begins_with("call_") or id=="notice":
		Chapter.phone(self,id)
		return
	if id=="sleep":
		if d.result=="" or d.day==1 and d.minute<Chapter.RETURN:
			say("19:30 后可以休息到明天")
		elif d.chase!="" or alert_level()>0 or (site=="" and world and world.mode!="walk"):
			say("请先结束追逐并下车站稳")
		else:
			advance(1440.-d.minute+480.)
			rest()
			say("早上好  ·  第 %d 天，查看手机新消息"%d.day)
			changed()
		return
	# The physics tick offers a single-use list. Double taps and asynchronous
	# key repeats cannot debit or refund a second time.
	if not actions.any(func(a):return a.id==id):return
	actions.clear()
	if id.begins_with("life_"):
		community.act(id)
		return
	if id.begins_with("supply_"):
		supply.act(id)
		return
	if id.begins_with("patrol_"):
		patrol.act(id)
		return
	if id.begins_with("fleet_"):
		world.trip.fleet.act(id)
		return
	match id:
		"borrow","photo":Chapter.borrow(self,id=="photo")
		"return":Chapter.give_back(self)
		"take":
			d.loan="taken"
			d.box="hand"
			if not d.room and d.result=="":Chapter.target(self,"清湖放映点",Chapter.LAKE)
			d.returned=false
			d.seen=stage.witness()
			if d.seen:
				d.evidence={"who":"man","when":absolute_time(),"site":site,"position":world.avatar.position}
				d.reported=true
				stage.start_chase()
				incident("speaker",world.avatar.position)
				post("小满  ·  等一下！音箱还没办借用。")
			else:say("带走了乐队的音箱  ·  暂时无人发现")
		"reserve":
			d.room=true
			Chapter.target(self,"敬信楼",Chapter.location("敬信楼"))
			post("程川  ·  第四阶梯教室借好了。请用手机通知观众。")
		"cheng","yuan":Chapter.phone(self,"call_"+id)
		"connect":
			d.box="screen"
			post("阿沅  ·  音箱接好了，放映结束记得带走。")
		"pick","collect":
			d.box="hand"
			say("已拿起音箱")
		"drop":
			if not drop_at.is_finite():
				say("这里放不稳，面向空地再试")
				return
			d.box="ground"
			d.box_site=site
			d.box_pos=drop_at
			say("已放下音箱  ·  联系小满可查位置")
		"load":
			world.trip.load_box()
			d.box="bike"
			d.cargo=world.trip.cargo_pos()
			say("音箱已固定  ·  按 "+preload("res://ui/bindings.gd").label("alternate")+" 切换到骑车")
		"unload":
			world.trip.unload_box()
			d.box="hand"
			say("已从车筐取出音箱")
		"wait":
			if d.result=="" and d.day==1:advance(Chapter.PREMIERE-d.minute)
		"exit":world.leaving.emit()
		"interact":world.request=true
	changed()
