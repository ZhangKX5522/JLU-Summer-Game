extends "res://../tools/community35.gd"
## Shop, campaign migration and collision fixtures. Run --headless -- --check.
const Gear=preload("res://after/armory.gd")
var w

func inventory():
	var data:Dictionary=w.d
	var old:Dictionary=s.d.duplicate(true)
	old.erase("armory")
	var copied:=Session.new()
	copied.slot.path=s.slot.path
	check(s.slot.write(old) and copied.restore() and copied.d.armory==Gear.initial(),"3.5 save")
	for edit in [{"owned":[true]},{"sample":2},{"reserve":[0,85,1,0,0]},{"hp":[100,100,0]},
		{"job":31,"hp":[90,80,0]},{"mag":[0,11,0,0,0]},{"mag":[0,10,5,0,0]},
		{"paid":{0:2}},{"job":0,"hp":[0,0,0]},{"shield":-1}]:
		var f:=data.duplicate(true)
		f.merge(edit,true)
		check(not Gear.valid(f,1),"invalid "+str(edit))
	visit(1)
	Gear.execute(s,"gear2")
	check(s.d.cash==50 and not data.owned[2],"remote shop denied")
	visit(0)
	act("life_armory")
	phone("sample")
	phone("sample")
	check(data.reserve[1]==40 and data.sample==1,"one free pack")
	phone("gear1")
	phone("gear1")
	check(data.reserve[1]==60 and s.d.cash==46,"two clips with capacity limit")
	phone("gear2")
	phone("gear3")
	check(data.owned[2] and not data.owned[3] and s.d.cash==22,"no overdraft")
	phone("gear2")
	check(data.reserve[2]==96 and s.d.cash==16,"charged once")
	s.panel.close_phone()
	w.equip(2)
	d.carrier="hand"
	d.job=1
	d.step="ship"
	w.step(.02)
	check(w.slot==0,"hands full")
	c._reset()
	w.equip(1)
	w._trigger=true
	w._request=true
	g.mode="ride"
	w.step(.02)
	check(w.slot==0 and not w._trigger and data.mag[1]==10,"no shot on mount")
	g.mode="walk"
	w.equip(1)
	w._trigger=true
	w._request=true
	g.headless_test=false
	w._notification(Node.NOTIFICATION_APPLICATION_FOCUS_OUT)
	g.headless_test=true
	check(not w._trigger and not w._request and not w.wheel,"focus lost")
	w.equip(0)

func barrier():
	visit(0)
	var eye:Vector3=g.avatar.position+Vector3.UP*1.35
	var end:=eye+Vector3.BACK*20.
	var fixture:=StaticBody3D.new()
	var wall:=CollisionShape3D.new()
	wall.shape=BoxShape3D.new()
	wall.shape.size=Vector3(2.,2.,.1)
	fixture.add_child(wall)
	g.add_child(fixture)
	fixture.position=eye+Vector3.BACK*.33
	await physics_frame
	var ray:Dictionary=w.cast(eye,end)
	check(ray.solid and ray.paint and absf(ray.point.distance_to(eye)-.28)<.01,"barrel obstruction")
	var ground:Dictionary=w.cast(eye,eye-Vector3.UP*2.)
	check(ground.solid and absf(ground.point.y-g.avatar.position.y)<.01,"survey floor")
	for i in 64:w.fx.splash(ray.point,ray.normal,1)
	check(w.fx._prints.size()==48,"paint budget")
	w.fx.step(15.)
	check(w.fx._prints.is_empty(),"paint expired")
	fixture.queue_free()
	await physics_frame

func assignments():
	var data:Dictionary=w.d
	var base:int=s.d.cash
	for id in Book.STORE:
		visit(id)
		act("life_armory")
		phone("repair_bot")
		check(data.job==id and w.mission._bots.size()==3,"launch "+Book.tag(id))
		if data.job<0:continue
		var origin:Vector3=g.avatar.position+Vector3.UP*1.35
		for i in 3:
			var p:Vector3=w.mission.center(i)
			var head:Dictionary=w._world_ray(origin,p)
			check(not head.solid,"clear to drone "+str(id)+" / "+str(i))
			check(w.mission.intercept(origin,p)==i,"identify drone "+str(id)+" / "+str(i))
		if id==0:
			for pulse in 5:
				w.mission._next=0.
				w.mission._firing=0
				w.mission._lock=g.avatar.position+Vector3.UP*1.26
				w.mission.step(.016)
			check(data.job==-1 and s.d.cash==base and data.shield==100,"shield depleted, retry")
			check(w.start_job(id),"retry")
			w.mission.tag(0,1)
			w.mission.tag(1,3)
			check(data.hp==[64,0,100],"per-weapon marking")
			var copied:=Session.new()
			copied.slot.path=s.slot.path
			check(s.save() and copied.restore() and copied.d.armory==data,"in-progress reload")
			w.mission._stop("测试回收")
			check(w.start_job(id),"restart test")
		for i in 3:w.mission.tag(i,3)
		w.mission.tag(2,3)
		check(data.job==-1 and data.paid.get(id)==s.d.day and not w.start_job(id),"settle once")
		check(Gear.valid(data,s.d.day),"valid balance")
		await physics_frame
	check(data.paid.size()==12 and s.d.cash==base+12*Gear.REWARD,"all workshop receipts")
	print("STORES ",data.paid.size()," payouts ",s.d.cash-base)
	s.advance(1440.)
	check(w.start_job(Book.STORE.back()),"next day")
	visit(1)
	check(data.job==-1 and s.d.cash==base+12*Gear.REWARD,"lost contact with site")

func run():
	s.slot.path=ProjectSettings.globalize_path("res://../qa/v36/check-%d/"%OS.get_process_id())
	s.start(false,false,true)
	await campus()
	w=s.weapons
	inventory()
	await barrier()
	await assignments()
	await leave()
	print("Armory36 checks ",checked," failures ",bad)
	quit(int(bad>0))
