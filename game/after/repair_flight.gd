extends Node3D
## A repeatable, voluntary field job. Drones fly within surveyed clearances
## near the workshop. Mark all three to reboot them before the shield trips.
const Catalog=preload("res://after/armory.gd")
const Book=Catalog.Book
const Kit=preload("res://after/stage_set.gd")
const COLOR="ffd562"
const DARK="183440"
const RED=Color("ff6652")
const RADIUS=.54
var w
var _kit:=Kit.new()
var _bots:Array[Node3D]=[]
var _homes:Array[Vector3]=[]
var _fans:Array[Node3D]=[]
var _bars:Array[Node3D]=[]
var _time:=0.
var _next:=0.
var _turn:=0
var _lock:=Vector3.ZERO
var _firing:=-1

func _ready():
	if w.d.job>=0 and not _spawn(w.d.job):
		_stop("巡检机已回收，可以重新接单")

func _model(at:Vector3):
	var bot:=Node3D.new()
	add_child(bot)
	bot.position=at
	_bots.append(bot)
	_kit._box(bot,Vector3(.55,.23,.42),Vector3.ZERO,DARK)
	_kit._box(bot,Vector3(.48,.32,.36),Vector3(0,.03,0),COLOR)
	_kit._box(bot,Vector3(.38,.17,.12),Vector3(0,-.007,.195),DARK)
	_kit._disk(bot,Vector3(0,.006,.26),.069,"ff7051")
	_kit._box(bot,Vector3(.125,.03,.03),Vector3(0,.006,.265),"ff4928",true)
	for sign_x in [-1.,1.]:
		_kit._box(bot,Vector3(.025,.117,.29),Vector3(.179*sign_x,-.166,0),DARK)
		_kit._box(bot,Vector3(.25,.047,.064),Vector3(.306*sign_x,.026,0),DARK)
		for sign_z in [-1.,1.]:
			var p:=Vector3(sign_x*.39,.07,sign_z*.28)
			_kit._box(bot,Vector3(.071,.05,.37),Vector3(.39*sign_x,.026,sign_z*.164),DARK)
			_kit._box(bot,Vector3(.12,.111,.12),p,"e3e8da")
			var blade:=_kit._box(bot,Vector3(.424,.018,.057),p+Vector3.UP*.077,DARK)
			_fans.append(blade)
			_kit._box(bot,Vector3(.05,.046,.05),p+Vector3.UP*.089,COLOR)
	_kit._box(bot,Vector3(.84,.056,.035),Vector3(0,.382,0),DARK)
	_bars.append(_kit._box(bot,Vector3(.816,.038,.039),Vector3(0,.382,0),"ff6542",true))
	_kit._text(bot,Vector3(0,.47,0),"巡检  0%d"%_bots.size(),.124,"fff4c8")

func _spawn(id:int)->bool:
	var desk:Vector3=w.s.community.points[id]
	var basis:=Book.side(id)
	var eye:=desk+basis.z*1.48+Vector3.UP*1.35
	var space:=get_world_3d().direct_space_state
	var test:=PhysicsShapeQueryParameters3D.new()
	test.shape=SphereShape3D.new()
	test.shape.radius=1.12
	test.collision_mask=1
	for i in 3:
		var home:=Vector3.INF
		for j in 72:
			var turn:float=[-.45,.12,.62][i]+(j%24)*TAU/24.
			var span:float=[9.,16.,12.][i]-floorf(j/24.)*2.
			var p:=eye+basis.z.rotated(Vector3.UP,turn)*span
			p.y=maxf(eye.y,w.world.town.level(p)+1.9)+.44*i
			# Gate plazas straddle the nominal outline but remain walkable.
			if w.world.boundary.distance_out(p)>w.world.boundary.BEGIN:continue
			if _homes.any(func(q):return q.distance_squared_to(p)<15. or eye.direction_to(p).dot(eye.direction_to(q))>.96):continue
			test.transform.origin=p
			if not space.intersect_shape(test,1).is_empty():continue
			if w._world_ray(eye,p).solid:continue
			if w.s.community.near==id and w._world_ray(w.world.avatar.position+Vector3.UP*1.35,p).solid:continue
			home=p
			break
		if not home.is_finite():
			_homes.clear()
			return false
		_homes.append(home)
	for p in _homes:_model(p)
	if w.d.job==id:
		for i in _bots.size():
			_bots[i].visible=w.d.hp[i]>0
			_bars[i].scale.x=maxf(.01,w.d.hp[i]*.01)
	_next=4.5
	_turn=0
	_time=0.
	_firing=-1
	return true

func start(id:int)->bool:
	if w.d.job>=0 or id not in Book.STORE or w.d.paid.get(id)==w.s.d.day:return false
	if not _spawn(id):
		w.s.say("周围净空不足，换个摊位试试")
		return false
	w.d.job=id
	w.d.hp=[100,100,100]
	w.d.shield=100
	w.equip(1)
	w.world.yaw=atan2(w.world.avatar.position.x-_homes[0].x,w.world.avatar.position.z-_homes[0].z)
	w.world.heading=w.world.yaw
	w.world.pitch=.022
	w.s.post("装备工坊  ·  用彩弹标记三架故障巡检机。看到红线后横移，避开脉冲。")
	return true

func center(i:int)->Vector3:return _bots[i].global_position

func intercept(a:Vector3,b:Vector3)->int:
	if w.d.job<0:return -1
	var best:=INF
	var found:=-1
	for i in _bots.size():
		if w.d.hp[i]<=0:continue
		var closest:=Geometry3D.get_closest_point_to_segment(center(i),a,b)
		if closest.distance_squared_to(center(i))>RADIUS*RADIUS:continue
		var d:=a.distance_squared_to(closest)
		if d<best:
			best=d
			found=i
	return found

func title()->String:
	if w.d.job<0:return ""
	return "巡检机  %d / 3   ·   护盾 %d"%[w.d.hp.count(0),w.d.shield]

func _stop(text:String):
	for bot in _bots:bot.queue_free()
	_bots.clear()
	_homes.clear()
	_bars.clear()
	_fans.clear()
	w.d.job=-1
	w.d.hp=[]
	w.d.shield=100
	w.s.post("装备工坊  ·  "+text)

func tag(i:int,slot:int):
	if w.d.job<0 or i<0 or i>=_bots.size() or w.d.hp[i]<=0:return
	var hp:=maxi(0,w.d.hp[i]-[0,36,24,100,56][slot])
	w.d.hp[i]=hp
	w.s.changed()
	if hp>0:return
	w.fx.flash(center(i),Color("68fdd2"),.84)
	w.fx.cue(6)
	_bots[i].hide()
	if _firing==i:_firing=-1
	if w.d.hp.count(0)==3:
		w.d.paid[w.d.job]=w.s.d.day
		w.s.d.cash+=Catalog.REWARD
		_stop("三架巡检机已重启  ·  +%d 币"%Catalog.REWARD)

func _pulse(eye:Vector3):
	if _firing>=0:
		var a:=center(_firing)
		if _time>=_next:
			var path:Dictionary=w._world_ray(a,_lock)
			w.fx.line(a,path.point,RED,.055,.19)
			if not path.solid and _lock.distance_squared_to(eye)<.96:
				w.d.shield-=20
				w.fx.cue(7)
				w.s.changed()
				if w.d.shield<=0:_stop("护盾耗尽，巡检机已回收，可回摊位重试")
			_firing=-1
			_next=_time+2.9
		elif Engine.get_physics_frames()%4==0:
			w.fx.line(a,_lock,RED,.015,.15)
	elif _time>=_next-.86:
		var i:=_turn%3
		_turn+=1
		if w.d.hp[i]<=0:return
		if center(i).distance_to(eye)>27. or w._world_ray(center(i),eye).solid:
			_next=_time+1.2
			return
		_lock=eye
		_firing=i

func step(dt:float):
	if w.d.job<0:return
	if w.wheel or w.s.phone_open() or w.world.flight.active:return
	var p:Vector3=w.world.avatar.position
	if p.distance_to(w.s.community.points[w.d.job])>48.:
		_stop("离开检修区，任务已撤回，可重新接单")
		return
	_time+=dt
	for i in _bots.size():
		if w.d.hp[i]<=0:continue
		var bot:=_bots[i]
		var phase:=_time*1.24+TAU*i/3.
		bot.position=_homes[i]+Vector3(.38*sin(phase),.24*cos(phase*2.),.32*cos(phase))
		var toward:=p-bot.position
		bot.rotation.y=atan2(toward.x,toward.z)
		_bars[i].scale.x=w.d.hp[i]*.01
	for blade in _fans:blade.rotation.y=_time*34.
	_pulse(p+Vector3.UP*1.26)
