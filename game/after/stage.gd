extends Node3D
## A disposable scene projection. Only d.npc holds the pursuit state so
## shutting a door (or quitting the game) doesn't clear a report.
const Qinghu=preload("res://after/qinghu.gd")
const Equipment=preload("res://after/stage_set.gd")
const Cast=preload("res://after/stage_cast.gd")
const Visitor=preload("res://actor/visitor.gd")
const TABLE=Vector3(8.04,.765,7.74)
const WINDOW=Vector3(7.34,0,9.)
const AISLE=Vector3(7.,0,11.92)
const EXIT=Vector3(6.25,0,12.18)
const FRONT=Vector3(-93.15,.684,-894.37)
const TURN=Vector3(-93.3,.127,-897.5)
const BAND=Vector3(Qinghu.BAND.x,.127,-Qinghu.BAND.y)
const LOS_RANGE=15.
const SEARCH=7.
var world
var site:=""
var s
var equipment:=Equipment.new()
var cast:=Cast.new()
var speaker:Node3D
var _body:=PhysicsShapeQueryParameters3D.new()
var _time:=0.
var _last_crowd:=0
var _man:Visitor

func _restore_owner():
	# Legacy saves can have a partial pose. If its coordinates are corrupt
	# the owner rejoins her schedule, while the actual loan remains intact.
	var d:Dictionary=s.d
	var n:Dictionary=d.npc
	if not n.is_empty():
		var usable:bool=n.get("site") is String and n.site in ["","hupan"]
		for key in ["pos","last"]:
			if key=="last" and not n.has("last"):continue
			var p=n.get(key)
			if not p is Vector3 or not p.is_finite() or p.length_squared()>2300.*2300.:usable=false
		if usable:
			n.merge({"last":n.pos,"day":d.day})
			for key in ["time","lost","wait","face"]:
				if not n.get(key) is float or not is_finite(n[key]):n[key]=0.
			if not n.day is int:n.day=d.day
			return
		n.clear()
	if d.chase!="":
		d.chase=""
		s.changed()

func _ready():
	_restore_owner()
	var capsule:=CapsuleShape3D.new()
	capsule.radius=.207
	capsule.height=1.55
	_body.shape=capsule
	_body.collision_mask=3 if site=="" else 1
	cast.setup(self,world,site=="")
	if site=="":
		equipment.lake(self)
		world.hero.visibility_changed.connect(_people)
		world.extras.visibility_changed.connect(_people)
		world.photo.visibility_changed.connect(_people)
	elif site=="jingxin":equipment.lecture(self)
	step(0.)

func _people():
	# The studio can move its own camera while the simulation is paused.
	# Respect its people switch and never render a floating carried case.
	cast.parent.visible=world.extras.visible
	if speaker and s.d.box=="hand":speaker.visible=world.hero.visible
	if speaker and s.d.box=="owner" and _man:speaker.visible=_man.visible and world.extras.visible
	if world.photo.active:
		for id in Cast.ROLES:
			if cast.nodes.has(id):cast.nodes[id].label.hide()

func anchor(id:String)->Vector3:
	match id:
		"box":return TABLE
		"screen":return Equipment.lawn(-1.43,.77)+Vector3.UP*.48
	return Vector3.INF

func _outdoor(p:Vector3)->Vector3:
	if site=="":p.y=world.town.level(p)
	return p

func _route()->Variant:
	var d:Dictionary=s.d
	# At 18:35 go through the closest C-zone door then east along the
	# paved landing. Parametric travel still works in an unloaded scene.
	if d.day!=1 or d.minute<Qinghu.DEPART:return WINDOW if site=="hupan" else null
	var metres:float=(d.minute-Qinghu.DEPART)*13.4
	if metres<WINDOW.distance_to(AISLE):
		return WINDOW.move_toward(AISLE,metres) if site=="hupan" else null
	metres-=WINDOW.distance_to(AISLE)
	if metres<AISLE.distance_to(EXIT):
		return AISLE.move_toward(EXIT,metres) if site=="hupan" else null
	if site!="":return null
	metres-=AISLE.distance_to(EXIT)
	if metres<FRONT.distance_to(TURN):return _outdoor(FRONT.move_toward(TURN,metres))
	return _outdoor(TURN.move_toward(BAND,metres-FRONT.distance_to(TURN)))

func person(id:String)->Variant:
	var d:Dictionary=s.d
	match id:
		"man":
			if not d.npc.is_empty():return d.npc.pos if site==d.npc.site else null
			return _route()
		"yuan":
			var indoors:bool=d.day==1 and d.result in ["room","preview"]
			if indoors:return Vector3(-2.64,0,-7.37) if site=="jingxin" else null
			if site=="":return _outdoor(Equipment.lawn(2.57,.84))
		"cheng":
			if site=="jingxin":return Vector3(2.76,0,-7.33)
	return null

func _table(p:Vector3)->bool:
	return site=="hupan" and p==WINDOW and not s.d.returned

func box_location()->Variant:
	var d:Dictionary=s.d
	match d.box:
		"owner":
			var p=person("man")
			if p==null:return null
			if _table(p):return TABLE
			if _man and _man.visible:return _man.transform*Vector3(0,1.,-.38)
			return p+Vector3.UP
		"ground":return d.box_pos if d.box_site==site else null
		"screen":return anchor("screen") if site=="" else null
		"bike":return world.trip.cargo_pos() if site=="" and world.trip else null
		"hand":return world.avatar.position+Vector3.UP
	return null

func _visible_line(p:Vector3,target:Vector3)->bool:
	var ray:=PhysicsRayQueryParameters3D.create(p+Vector3.UP*1.47,target+Vector3.UP*1.27,_body.collision_mask)
	return get_world_3d().direct_space_state.intersect_ray(ray).is_empty()

func witness()->bool:
	var p=person("man")
	if p==null:return false
	var at:Vector3=world.avatar.position
	if at.distance_squared_to(p)>LOS_RANGE*LOS_RANGE:return false
	# The window alcove is accessible from behind her as well as head on.
	if _man and at.distance_squared_to(p)>.56:
		var facing:Vector3=-_man.basis.z.normalized()
		if facing.dot(p.direction_to(at))<-.26:return false
	return _visible_line(p,at)

func start_chase():
	var p=person("man")
	if p==null:return
	s.d.npc={"site":site,"pos":p,"last":world.avatar.position,"time":0.,"lost":0.,
		"face":_man.rotation.y if _man else 0.,"day":s.d.day,"wait":0.}
	s.d.chase="call"
	s.changed()

func depart(destination:String):
	var n:Dictionary=s.d.npc
	if n.is_empty() or s.d.chase=="" or n.site!=site:return
	if destination=="" and site=="hupan":
		# A real exit has a short following delay. Using the room shortcut
		# deep inside the building leaves the search at the last sighting.
		if world.at_door() and n.lost<1.:
			n.wait=maxf(1.6,n.pos.distance_to(world.avatar.position)/3.25+.74)
			s.d.chase="door"
	elif site=="":
		s.d.chase="guard"
		n.lost=0.
	s.changed()

func _clear(p:Vector3)->bool:
	if site=="" and world.town.surface(p)==6:return false
	_body.transform=Transform3D(Basis.IDENTITY,p+Vector3.UP*.96)
	return get_world_3d().direct_space_state.intersect_shape(_body,1).is_empty()

func _follow(n:Dictionary,dt:float):
	var diff:Vector3=n.last-n.pos
	diff.y=0
	if diff.length()<.18:return
	var motion:=diff.limit_length(dt*3.3)
	# Test a swept series of short steps. Do not blindly project the
	# character through a wall when the player ducks around a corner.
	for angle in [0.,.62,-.62,1.22,-1.22]:
		var trial:=_outdoor(n.pos+motion.rotated(Vector3.UP,angle))
		if absf(trial.y-n.pos.y)>.235 or not _clear(trial):continue
		n.face=atan2(n.pos.x-trial.x,n.pos.z-trial.z)
		n.pos=trial
		return

func _pursuit(dt:float):
	var d:Dictionary=s.d
	var n:Dictionary=d.npc
	# The campus is briefly rebuilt as a loading step even for a restored
	# indoor save. Never advance or discard a pursuit in that temporary scene.
	if n.is_empty() or dt<=0.:return
	if d.chase=="":
		# Keep a caught runner or a witness at the place where the
		# conversation ended. Rejoin the schedule when out of sight.
		if n.day!=d.day or n.site!=site or n.pos.distance_to(world.avatar.position)>24.:
			d.caught=false
			n.clear()
		elif n.site=="hupan" and d.day==1 and d.minute>=Qinghu.DEPART:
			if n.pos.distance_to(world.avatar.position)<2.8:return
			n.last=AISLE if n.pos.z<11.73 else EXIT
			_follow(n,dt*.45)
			if n.pos.distance_to(EXIT)<.45:
				d.caught=false
				n.clear()
		return
	n.time+=dt
	if d.chase=="door":
		n.wait-=dt
		if n.wait>0.:return
		n.pos=FRONT
		n.site=""
		n.last=FRONT
		n.lost=0.
		d.chase="guard"
	if n.site==site:
		var at:Vector3=world.avatar.position
		var distance:float=n.pos.distance_to(at)
		if distance<LOS_RANGE and _visible_line(n.pos,at):
			n.lost=0.
			n.last=at
			if n.time<1.35:return
			if distance<1.01:
				d.chase=""
				s.caught()
				return
			d.chase="run"
		else:
			n.lost+=dt
			d.chase="search"
		var remaining:=dt
		while remaining>.0001:
			_follow(n,minf(.04,remaining))
			remaining-=.04
	else:
		n.lost+=dt
	if n.lost>SEARCH or n.time>38.:
		d.chase=""
		s.say("小满停下了脚步  ·  音箱还得归还")
		s.changed()

func _actors(dt:float):
	var d:Dictionary=s.d
	var eye:Vector3=world.cam.position
	var player:Vector3=world.avatar.position
	var labels:bool=world.hud.visible and (site!="" or (not world.photo.active and not world.flight.active))
	_man=null
	var rain:bool=site=="" and s.wet()
	for id in Cast.ROLES:
		var p=person(id)
		if p==null:
			cast.hide(id)
			continue
		var angle:=0.
		match id:
			"man":
				if not d.npc.is_empty():angle=d.npc.face
				elif site=="hupan":angle=.18 if p==WINDOW else (3.02 if p.z<AISLE.z else 1.9)
				elif p.x>=BAND.x:angle=2.45
				elif p.z<=TURN.z:angle=-PI*.5
			"yuan":angle=-2.54 if site=="" else -.56
			"cheng":angle=-2.89
		if id!="man" or (site=="" and d.chase=="") or d.caught or (d.returned and p==WINDOW):
			if p.distance_to(player)<3.:
				angle=atan2(p.x-player.x,p.z-player.z)
		var actor:=cast.place(id,p,angle,player,eye,dt,_time,rain and not (id=="man" and d.box=="owner"),
			labels,{"man":0,"yuan":1,"cheng":2}[id])
		if id=="man":_man=actor
	var count:=0
	if d.day==1 and d.minute<Qinghu.RETURN:
		if site=="" and not rain and not (d.room and d.notice):
			count=clampi(int((d.minute-1117.)*.25),0,5)
		elif site=="jingxin" and d.room:
			count=clampi(int((d.minute-Qinghu.RESERVE)*1.25),0,12 if d.notice else 2)
	for i in range(count,_last_crowd):cast.hide(str(i))
	_last_crowd=count
	for i in count:
		var p:Vector3
		var orientation:=0.
		if site=="":
			p=_outdoor(Equipment.lawn([-1.34,.46,1.32,-.56,1.84][i],3.42+.84*(i%3)))
			orientation=atan2(p.x-Equipment.CANVAS.x,p.z-Equipment.CANVAS.z)
		else:
			var seat:Array=Equipment.SEATS[i]
			p=Vector3(seat[0],seat[1]*.129+.02,-5.87+seat[1]*.925+.72)
		cast.place(str(i),p,orientation,player,eye,dt,_time,false,false,3+i,site!="")
	if count>0 and dt>0.:
		var voices:=Equipment.lawn(.3,4.1)+Vector3.UP*1.5 if site=="" else Vector3(.3,1.82,-2.3)
		if voices.distance_to(eye)<19.:
			equipment.chatter(self,voices,_time,d.result=="silent")

func _box():
	var d:Dictionary=s.d
	var p=box_location()
	if p==null or p.distance_to(world.cam.position)>70.:
		if speaker:speaker.hide()
		return
	if not speaker:speaker=equipment.loudspeaker(self)
	speaker.show()
	match d.box:
		"owner":
			if p==TABLE:speaker.transform=Transform3D(Basis(Vector3.UP,-1.77),p)
			elif _man:speaker.transform=Cast.carry(_man)
			else:speaker.hide()
		"hand":
			if site=="":
				speaker.transform=Cast.carry(world.hero)
				speaker.visible=world.hero.visible
			else:
				speaker.transform=world.cam.transform*Transform3D(Basis(Vector3.UP,.36),Vector3(.289,-.52,-.521))
		"bike":speaker.transform=world.trip.cargo_transform()*Transform3D(Basis(Vector3.UP,PI),Vector3.ZERO)
		"screen":speaker.transform=Transform3D(Basis(Vector3.UP,Equipment.AXIS),p)
		_:speaker.transform=Transform3D(Basis.IDENTITY,p)

func step(dt:float):
	_time+=dt
	_pursuit(dt)
	_actors(dt)
	_box()
	equipment.update(s.d,s.wet())
