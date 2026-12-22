extends Node3D
## Local witnesses and a short-lived response. The session saves the report,
## the last sighting, responder poses and unresolved claims independently.
const Units=preload("res://after/patrol_units.gd")
const Doors=preload("res://interiors/doors.gd")
const INCIDENTS={"speaker":"音箱未借用","unauthorized":"车辆未登记","equipment":"录音机未登记",
	"collision":"车辆碰撞","traffic":"未让行","startle":"惊扰路人","tagged":"误碰他人"}
const LEVELS=["","注意","追查","区域响应"]
const SEARCH=[0.,4.,8.,12.]
const RECHECK=.15
var s
var world
var site:=""
var a:Dictionary
var units:=Units.new()
var elapsed:=0.
var _check:=0.
var _visible:=false
var _next_relay:=0.

static func initial()->Dictionary:
	return {"level":0,"phase":"","age":0.,"lost":0.,"quiet":0.,"last":Vector3.ZERO,
		"origin":"","door":"","witness":"","cases":{},"claims":{},"log":[],
		"staff":{},"contact":0.,"stopped":false,"counter":0}

static func _site_id(code)->bool:
	if not code is String:return false
	if code=="":return true
	for row in Doors.SITES.values():
		if code==row[0]:return true
	return false

static func _entry_ok(entry)->bool:
	if not entry is Dictionary or not INCIDENTS.has(entry.get("kind")):return false
	if not Units.valid_point(entry.get("position")) or not _site_id(entry.get("site")):return false
	return entry.get("who") is String and entry.get("when") is float and is_finite(entry.when)

static func valid(data)->bool:
	if not data is Dictionary:return false
	if data.is_empty():return true # 3.2 saves have no prior patrol evidence.
	var sample:=initial()
	for key in sample:
		if typeof(data.get(key))!=typeof(sample[key]):return false
	if data.level<0 or data.level>3 or data.counter<0 or data.log.size()>24:return false
	if data.phase not in ["","warn","cool","door","search","report","chase","stop"]:return false
	if (data.level==0)!=data.cases.is_empty():return false
	if not _site_id(data.door) or not _site_id(data.origin) or not Units.valid_point(data.last):return false
	for key in ["age","lost","quiet","contact"]:
		if not is_finite(data[key]) or data[key]<0.:return false
	for group in [data.cases,data.claims]:
		for kind in group:
			if not kind is String or not _entry_ok(group[kind]) or group[kind].kind!=kind:return false
	for entry in data.log:
		if not _entry_ok(entry):return false
	return Units.valid(data.staff)

func _ready():
	a=s.d.alert
	a.merge(initial())
	if site=="":
		units.setup(self,world,a.staff)
		world.extras.visibility_changed.connect(_people)
		world.photo.visibility_changed.connect(_people)
		_people()
		_draw_officers()

func _people():
	visible=world.extras.visible
	if world.photo.active:units.labels_off()

func level()->int:
	return a.get("level",0)

func status()->String:
	if level()==0:return ""
	var text:String
	match a.phase:
		"door":text="守候楼外"
		"search":text="搜索 %d 秒"%maxi(1,ceili(SEARCH[level()]-a.lost))
		"stop":text="停稳后登记"
		"cool":text="正在撤离"
		"warn":text="请联系小满" if a.cases.size()==1 and a.cases.has("speaker") else "请停下说明"
		"report":text="已通报值勤员"
		_:text="停车登记" if site=="" and world.mode=="ride" else "追赶中"
	return "%d  %s · %s"%[level(),LEVELS[level()],text]

func positions(responders_only:=false)->Array[Vector3]:
	var near:Array[Vector3]=[]
	if site!="" or a.is_empty() or responders_only and level()==0:return near
	var local:=units.around(world.avatar.position,68.)
	for id in local:
		var unit:Dictionary=local[id]
		if responders_only and not unit.assigned and id!=a.witness:continue
		near.append(unit.pos)
	return near

func _community_witness(p:Vector3)->String:
	if site=="" and is_instance_valid(s.community) and s.community.is_node_ready():
		return s.community.witness(p)
	return ""

func _witness(p:Vector3)->String:
	if site!="":return ""
	var speaker:=_community_witness(p)
	if speaker!="":return speaker
	var local:=units.around(p,35.)
	for id in local:
		if units.sees(local[id],p,s.wet()):return id
	if s.traffic and s.traffic.witness(p):return "rider"
	# Consult physically present walkers, not route definitions or all
	# students with an itinerary that passes the same building.
	for w in world.extras._walkers:
		if not w.student or not w.student.visible or w.weight<.52:continue
		var at:Vector3=w.student.position
		if p.distance_squared_to(at)>100.:continue
		var front:Vector3=-w.student.basis.z.normalized()
		if front.dot(at.direction_to(p))>-.05 and units.visible_from(at,p):
			return "passer_%d"%w.index
	return ""

func _record(kind:String,p:Vector3,who:String):
	var entry:={"kind":kind,"site":site,"position":p,"who":who,"when":s.absolute_time()}
	a.log.append(entry)
	if a.log.size()>24:a.log.pop_front()
	return entry

func _door()->Vector3:
	var xy:=Doors.threshold(Doors.SITES[world.visit.title])
	return Vector3(xy.x,0.,-xy.y)

func incident(kind:String,pos:Vector3,severity:int=1):
	if kind not in INCIDENTS or not Units.valid_point(pos):return
	# A body pressing the same obstacle for several physics frames is one
	# incident, even if both wheels reported it.
	if a.cases.has(kind) and s.absolute_time()-a.cases[kind].when<.2:return
	var who:String="man" if kind=="speaker" and s.d.seen else _witness(pos)
	_report(kind,pos,who,severity)

func report_impact(who:String,direct:bool,duty:bool):
	# The witness has already been checked against the truncated shot.
	# A single burst is one report. An actual hit following a near miss
	# and contact with duty staff always take priority.
	if site!="" or who=="":return
	var kind:="tagged" if direct else "startle"
	if not direct and a.cases.has("tagged"):return
	if a.cases.has(kind) and (not duty or level()>=3):
		if s.absolute_time()-a.cases[kind].when<(.09 if direct else .24):return
	_report(kind,world.avatar.position,who,3 if duty else 2 if direct else 1)

func _report(kind:String,pos:Vector3,who:String,severity:int):
	if who=="":return
	# A new call during stand-down gets its own response clock. Claims
	# survive, but the expired search budget no longer applies.
	if a.phase=="cool":_finish("")
	var entry:Dictionary=_record(kind,pos,who)
	a.cases[kind]=entry
	if kind!="startle":a.claims[kind]=entry
	a.last=pos if site=="" else _door()
	a.origin=site
	a.witness=who
	a.door=""
	a.lost=0.
	a.quiet=0.
	a.contact=0.
	a.stopped=false
	_visible=site==""
	_check=0.
	var next:=clampi(maxi(severity,level()+1),1,3)
	if kind=="speaker" and level()==0:next=1
	if level()==0:a.age=0.
	if next==1:
		a.level=1
		a.phase="warn"
		if kind=="equipment":s.post("值勤组  ·  录音机未登记，请回校台归还设备。")
		elif kind=="startle":s.post("值勤组  ·  附近有人，请收好器材。")
		elif kind!="speaker":s.post("值勤组  ·  "+INCIDENTS[kind]+"，请靠边停车说明情况。")
	else:
		_escalate(next)
	s.changed()

func _escalate(next:int):
	a.level=next
	a.phase="report"
	a.quiet=0.
	_dispatch()
	if a.cases.has("tagged"):
		s.post("值勤组  ·  有人被误碰，请停下道歉并登记。" if next==2 else "值勤组  ·  附近巡查员已接报，请停下处理。")
	elif next==2:s.post("值勤组  ·  收到目击通报，请停下说明情况。")
	else:s.post("值勤组  ·  区域响应，附近各岗协同查找。请停下登记。")
	s.changed()

func _dispatch():
	if a.level<2 or site!="":return
	# Relay to a nearer post only when it has a substantial lead. A blocked
	# rider gives way to a pedestrian by the stairs or garden path. Everyone
	# starts from their actual location, including officers returning home.
	var chosen:={}
	var local:=units.around(a.last,125.)
	var needed:=2 if level()==3 else 1
	var riding:bool=world.mode=="ride"
	for index in needed:
		var best:=""
		var cost:=INF
		for id in local:
			if chosen.has(id):continue
			var unit:Dictionary=local[id]
			var score:float=unit.pos.distance_to(a.last)
			if unit.bike!=(riding if index==0 else not riding):score+=23.
			if unit.assigned:score-=24.
			if unit.blocked>1.8:score+=45.
			if score<cost:
				cost=score
				best=id
		if best=="":break
		chosen[best]=local[best]
	var relay:=false
	for id in units.moving:
		var unit:Dictionary=units.moving[id]
		if unit.assigned and not chosen.has(id):
			unit.assigned=false
			relay=true
	for id in chosen:
		var unit:Dictionary=chosen[id]
		if unit.assigned:continue
		unit.assigned=true
		unit.blocked=0.
		units.moving[id]=unit
		if relay and elapsed>=_next_relay and _visible:
			s.say("邻近值勤员已接报  ·  请停下说明情况")
			_next_relay=elapsed+6.
		s.changed()

func _stand_down():
	# Break off the farther unit first. Continue the local search for the
	# remainder of the original twelve-second window.
	var nearest:Dictionary={}
	for unit in a.staff.values():
		if not unit.assigned:continue
		unit.assigned=false
		if nearest.is_empty() or unit.pos.distance_to(a.last)<nearest.pos.distance_to(a.last):
			nearest=unit
	if not nearest.is_empty():nearest.assigned=true
	a.level=2
	a.lost-=SEARCH[3]-SEARCH[2]
	a.quiet=0.
	s.changed()

func _finish(message:String):
	for unit in a.staff.values():unit.assigned=false
	a.cases.clear()
	a.level=0
	a.phase=""
	a.lost=0.
	a.age=0.
	a.contact=0.
	a.stopped=false
	a.door=""
	if not message.is_empty():s.say(message)
	s.changed()

func resolve(kind:String):
	a.claims.erase(kind)
	a.cases.erase(kind)
	if level()>0 and a.cases.is_empty():_finish("")
	s.changed()

func _practice()->bool:
	return a.claims.has("tagged") or a.cases.has("startle")

func _register():
	var practice:=_practice()
	a.counter+=1
	for kind in ["collision","traffic","tagged"]:a.claims.erase(kind)
	_finish("")
	var due:=PackedStringArray()
	if a.claims.has("equipment"):due.append("录音机")
	if a.claims.has("unauthorized"):due.append("车辆")
	if a.claims.has("speaker"):due.append("音箱")
	var after:="行车记录已处理。" if due.is_empty() else "仍须补办借用或归还"+ "、".join(due)+"。"
	if practice and due.is_empty():after="已向在场同学致歉，请注意周围行人。"
	s.post("值勤组  ·  已登记，"+after)

func context():
	if level()>0 and _practice():
		s.option("patrol_register","停下道歉并登记")
		return
	if level()>0:
		# Xiaoman remains the first point of contact for a private loan.
		if a.cases.size()==1 and a.cases.has("speaker") and level()==1:return
		s.option("patrol_register","停车登记并说明情况" if site=="" and world.mode=="ride" else "向值勤组说明情况")
	elif site=="" and (_practice() or a.claims.has("collision") or a.claims.has("traffic")):
		for unit in units.around(world.avatar.position,3.).values():
			if s.close_to(unit.pos,3.):
				s.option("patrol_register","道歉并补登记" if _practice() else "补办行车登记")
				break

func act(id:String):
	if id=="patrol_register" and (level()>0 or _practice() or a.claims.has("collision") or a.claims.has("traffic")):
		if _practice() and site=="" and (world.mode!="walk" or absf(world.speed)>.3):
			s.say("请先停稳再说明情况")
			return
		_register()

func depart(destination:String):
	if level()==0:return
	if site=="" and destination!="":
		# A door only becomes evidence when somebody actually saw the entry.
		if _seen():
			a.last=world.avatar.position
			a.door=destination
			a.phase="door"
			a.lost=0.
		else:a.phase="search"
	elif a.origin==site and a.cases.has("speaker"):
		a.last=_door()
		a.door=site
	s.changed()

func _seen()->bool:
	if site!="":return false
	var pos:Vector3=world.avatar.position
	# Broadcast locally. An unrelated duty station across campus cannot
	# recognise the player while the nearby officers are searching.
	var radius:=minf(142.,40.+a.lost*11.)
	if pos.distance_squared_to(a.last)>radius*radius:return false
	for unit in units.around(pos,35.).values():
		if units.sees(unit,pos,s.wet(),level()>=2):return true
	if _community_witness(pos)!="":return true
	if s.traffic and (level()>=2 or a.witness=="rider"):return s.traffic.witness(pos)
	return false

func _respond(dt:float):
	var private_loan:bool=a.cases.size()==1 and a.cases.has("speaker")
	a.age+=dt
	a.quiet+=dt
	if private_loan and (s.d.caught or s.d.loan!="taken"):
		_finish("")
		return
	if a.phase=="cool":
		if a.quiet>=2.5:
			var owes:bool=a.claims.has("unauthorized") or a.claims.has("speaker") or a.claims.has("equipment")
			if _practice():_finish("警戒解除  ·  在值勤员身边可补登记" if a.claims.has("tagged") else "警戒解除")
			else:_finish("警戒解除  ·  未归还的物品仍须归还" if owes else "警戒解除  ·  可找值勤员补办登记")
		return
	_check-=dt
	if _check<=0.:
		_check=RECHECK
		_visible=_seen()
		if _visible:
			a.last=world.avatar.position
			a.door=""
		if level()>=2:_dispatch()
	# No one follows the player through opaque walls. Reports and last
	# sightings stay available, but the search continues on its own clock.
	if _visible:a.lost=0.
	else:a.lost+=dt
	if level()==1:
		if private_loan:
			if a.age>=5. and s.d.chase!="":_escalate(2)
			elif s.d.chase=="":_finish("")
		elif a.age>=3.6 and (a.cases.has("unauthorized") or a.cases.has("collision") or a.cases.has("equipment")):
			_escalate(2)
		elif a.age>=5.5:_finish("提醒结束  ·  请留意周围行人" if _practice() else "提醒结束  ·  下次请减速让行")
		return
	if level()==3 and a.lost>=6.:_stand_down()
	if a.lost>SEARCH[level()] or a.age>=120.:
		a.phase="cool"
		a.level=1
		a.quiet=0.
		for unit in a.staff.values():unit.assigned=false
		s.changed()
		return
	if not _visible:
		a.phase="door" if site!="" and a.door!="" else "search"
		a.contact=0.
		return
	if a.phase in ["door","search"]:
		s.say("巡查员重新发现了你")
		s.changed()
	a.phase="chase"
	if level()==2 and a.quiet>10. and not private_loan and world.mode=="ride":
		_escalate(3)
	if level()==2 and a.quiet>4. and units.moving.values().any(func(u):return u.assigned and u.blocked>2.):
		_escalate(3)
	var contact:=false
	for unit in units.moving.values():
		if not unit.assigned:continue
		var reach:=units.halt_distance(unit)+.32
		if unit.pos.distance_squared_to(world.avatar.position)>reach*reach:continue
		if units.visible_from(unit.pos,world.avatar.position):
			contact=true
			break
	if not contact:
		a.contact=0.
		a.stopped=false
		return
	a.phase="stop"
	a.contact+=dt
	if not a.stopped:
		if world.flight.active:world.flight.toggle(world)
		if world.mode=="ride":world.stopping=true
		s.say("巡查员示意停车  ·  下车登记后可继续" if world.mode=="ride" else "巡查员示意停步  ·  请登记说明情况")
		a.stopped=true
		s.changed()
	if a.contact>=5. and world.mode=="walk" and absf(world.speed)<.18:_register()

func _draw_officers():
	var local:=units.around(world.cam.position,68.)
	units.cull(local)
	for id in local:
		var unit:Dictionary=local[id]
		var name_tag:="骑行巡查" if unit.bike else "值勤员"
		if unit.assigned:
			name_tag="请停车" if world.mode=="ride" else "请停步"
			if a.phase in ["door","search"]:name_tag="搜索中"
		elif id==a.witness and level()==1:name_tag="请注意"
		units.show_unit(id,unit,elapsed,name_tag,unit.assigned or (id==a.witness and level()>0))

func step(dt:float):
	elapsed+=dt
	if dt>0. and level()>0:_respond(dt)
	if site!="":return
	units.advance(a.last,dt)
	_draw_officers()
