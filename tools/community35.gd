extends SceneTree
## Walk the last few metres with the player's collider and use the same
## contextual actions and phone rows as the game. Only the shutter result
## is injected. Invoke with -- --check and a 960 x 540 viewport for views.
const OUT="res://../qa/v35/community/"
const Session=preload("res://after/session.gd")
const Book=preload("res://after/contacts.gd")
const People=Book.PEOPLE
const States={"box":"ship","photo":"shoot","tape":"interview","fix":"repair","letter":"meet"}
var g
var s=Session.new()
var c
var d:Dictionary
var bad:=0
var checked:=0
var reached:={}
var headless:=DisplayServer.get_name()=="headless"

func _initialize():
	if not "--check" in OS.get_cmdline_user_args():quit(2)
	else:run.call_deferred()

func check(ok:bool,label:String):
	checked+=1
	if not ok:
		bad+=1
		push_error("FAIL "+label)

func offered(id:String)->bool:
	return s.actions.any(func(row):return row.id==id)

func act(id:String):
	s.context()
	check(offered(id),"offered "+id+" at "+str(c.near)+" while "+d.step)
	s.act(id)

func phone(id:String):
	var p=s.panel
	var rows:Array=p.circle.rows()
	for j in rows.size():
		if rows[j][0]==id:
			p.cursor=j
			p._execute()
			return
	check(false,"missing phone row "+id+" in "+p.circle.page)

func campus():
	g=load("res://campus.tscn").instantiate()
	g.waiting_for_intro=true
	g.session=s
	root.add_child(g)
	while not g.ready_to_play:await physics_frame
	g.set_physics_process(false)
	g.climate.set_process(false)
	g.trip=preload("res://after/ride.gd").new()
	g.trip.setup(g)
	g.travel_to(s.d.outside,s.d.heading)
	s.attach(g,"")
	c=s.community
	d=c.d
	g.climate.apply(0.,true)
	s.panel.show()
	g.waiting_for_intro=false
	await physics_frame

func leave():
	s.panel.close_phone()
	if not headless:
		for kind in ["AudioStreamPlayer","AudioStreamPlayer3D"]:
			for node in g.find_children("*",kind,true,false):node.stop()
		await create_timer(.25).timeout
	s.detach()
	g.free()
	await process_frame

func refresh():
	g.settle=0.
	g.update_near()
	g.update_pose(1./60.)
	g.follow(.3)
	g.hero.reset_physics_interpolation()
	s.tick(1./60.)

func lanes(id:int):
	# Diagnostic only. A passer-by can still yield to the player. Check
	# the original path in the absence of the player and other traffic.
	var stand:Vector3=c.points[id]
	var inverse:=Book.side(id).inverse()
	var conflicts:={}
	for w in g.extras._walkers:
		if w.group==g.extras.CYCLING and w.pin==22:continue
		var delta:Vector3=w.center-stand
		delta.y=0.
		if delta.length()>w.line*.5+w.radius+2.5:continue
		for i in ceili(12.*(w.line+PI*w.radius)):
			var at:Vector3=inverse*(w.sample(i/6.).origin-stand)
			if (absf(at.x+.31)<.78 and absf(at.z)<.49) or Vector2(at.x-.59,at.z+.18).length()<.45:
				conflicts[w.pin]=true
				break
	if not conflicts.is_empty():print("ROUTE ",id," ",Book.tag(id)," ",conflicts.keys())

func visit(id:int):
	s.panel.close_phone()
	var stand:Vector3=c.points[id]
	var axis:Basis=Book.side(id)
	var approach:Vector3=stand+axis.z*3.3
	var offset:float=g.travel_to(Vector2(approach.x,-approach.z),axis.get_euler().y)
	check(offset>=0. and offset<1.1,"landing "+Book.tag(id))
	refresh()
	var start:Vector3=g.avatar.position
	var clear:=true
	for j in 13:
		var p:Vector3=g.avatar.position-axis.z*.14
		p.y=g.town.level(p)
		if absf(p.y-g.avatar.position.y)>.23 or g.town.surface(p) not in [1,2,3]:
			clear=false
			break
		if g.avatar.move_and_collide(p-g.avatar.position):
			clear=false
			break
	refresh()
	var distance:float=g.avatar.position.distance_to(stand)
	check(clear and start.distance_to(g.avatar.position)>1.7 and distance<2.2,"clear approach "+Book.tag(id))
	check(c.near==id and offered("life_talk"),"near "+Book.tag(id))
	if not reached.has(id):
		if "--routes" in OS.get_cmdline_user_args():lanes(id)
		print("VISIT ",id," ",Book.tag(id)," ",g.avatar.position," range ",snappedf(distance,.01))
		reached[id]=true

func view(id:int,name:String,offset:=Vector3(3.7,1.85,4.6)):
	if headless:return
	var p:Vector3=c.points[id]
	var side:Basis=Book.side(id)
	var eye:=p+side*offset
	g.cam.look_at_from_position(eye,p+Vector3.UP*1.13+side.z*.52)
	g.cam.reset_physics_interpolation()
	g.trees.update_view(eye)
	for i in 45:g.extras.update_local(1./30.,g.avatar.position,g.town)
	c.step(0.)
	s.panel.step(0.)
	for i in 5:await RenderingServer.frame_post_draw
	check(root.get_texture().get_image().save_jpg(OUT+name+".jpg",.96)==OK,"capture "+name)

func receipt(action:String,id:int,base:int,before:int,earned:int,completed:int):
	check(d.job==-1 and d.step=="" and d.receipts.get(id)==s.d.day,"receipt "+str(id))
	check(s.d.cash==before+base and d.earned==earned+base and d.completed==completed+1,"cash "+str(id))
	# Key repeat within a single frame and another delivery after a fresh
	# context query must both leave the completed transaction unchanged.
	var paid:Dictionary=d.duplicate(true)
	s.act(action)
	s.context()
	s.act(action)
	check(d==paid and s.d.cash==before+base,"duplicate "+str(id))
	visit(id)
	check(not offered("life_start"),"one per day "+str(id))

func roundtrip(label:String):
	var copy:=Session.new()
	copy.slot.path=s.slot.path
	check(s.save() and copy.restore() and copy.d.community==d and copy.d.cash==s.d.cash,"save "+label)

func photo(id:int,target:int)->int:
	var pos:Vector2=Book.VIEWS[target]
	var subject:Vector3=c.Places.PLACES[target][3]
	var offset:float=g.travel_to(pos,atan2(pos.x-subject.x,-pos.y-subject.z))
	refresh()
	var eye:Vector3=g.avatar.position+Vector3.UP*1.64
	var cover:float=c.Places.PLACES[target][4].length()/(eye.distance_to(subject)*tan(deg_to_rad(45.)*.5))
	print("SPOT ",target," ",c.Places.PLACES[target][1]," ",g.avatar.position," shift ",offset)
	check(offset>=0. and offset<=3.1 and cover>.105 and cover<5.,"photo position "+str(target))
	check(s.close_to(g.avatar.position,.3) and not offered("life_print"),"before shutter")
	check(c.photo([999],"wrong.png")=="" and d.step=="shoot","wrong shutter")
	check(c.photo([target],"mock-"+str(id)+".png")!="" and d.step=="print","matched shutter")
	check(c.photo([target],"again.png")=="" and d.photo=="mock-"+str(id)+".png","single shot")
	if id==0:roundtrip("unpublished")
	if id%2==0:
		s.panel.open_circle("home")
		phone("publish")
		check(d.job==-1 and d.photo=="","publish by phone")
		var paid:int=s.d.cash
		s.panel.circle.execute("publish")
		check(s.d.cash==paid,"single remote reward")
		s.panel.close_phone()
		return 5
	visit(id)
	act("life_print")
	return 0

func load_cycle():
	# Use a real parked cargo cart. Loading releases the hands, and the
	# destination refuses a delivery until the same parcel is unloaded.
	var fleet=g.trip.fleet
	var cart=fleet.all["cart-dingxin"]
	var at:Vector3=cart.onto()
	g.travel_to(Vector2(at.x,-at.z),cart.heading())
	refresh()
	act("life_load")
	check(d.carrier=="cart-dingxin" and s.loads(d.carrier)==1 and not s.carrying(),"loaded")
	roundtrip("loaded")
	visit(People[d.job].to)
	check(not offered("life_finish") and offered("life_locate"),"unload required")
	act("life_locate")
	check(s.d.target.distance_to(Vector2(cart.pos().x,-cart.pos().z))<.05,"find cart")
	g.travel_to(Vector2(at.x,-at.z),cart.heading())
	refresh()
	act("life_unload")
	check(d.carrier=="hand" and s.carrying() and s.loads("cart-dingxin")==0,"unloaded")

func commission(id:int):
	var row:Dictionary=People[id]
	visit(id)
	act("life_talk")
	var bond:int=c.bond(id)
	act("life_talk")
	check(bond>=1 and c.bond(id)==bond,"chat once "+str(id))
	var before:int=s.d.cash
	var earned:int=d.earned
	var count:int=d.completed
	var pay:int=Book.PAY[row.kind]
	var action:="life_finish"
	act("life_start")
	check(d.job==id and d.step==States[row.kind] and c.valid(d),"job "+str(id))
	if d.job!=id:return
	s.context()
	check(not offered("life_start"),"no parallel jobs")
	s.act("life_finish")
	check(d.job==id,"no early claim")
	c.step(0.)
	if id in [1,7,15,17,22,26,27,30]:await view(id,"%02d-"%id+row.kind)
	match row.kind:
		"box":
			check(d.carrier=="hand" and s.carrying() and c.parcel.visible,"hand parcel")
			if id==1:load_cycle()
			visit(row.to)
			act(action)
			c.step(0.)
			check(not s.carrying() and not c.parcel.visible,"parcel removed")
		"tape":
			var fee:=15 if d.credit<3 and bond<2 else 0
			check(d.held_fee==fee and s.d.cash==before-fee,"deposit "+str(id))
			if id==2:roundtrip("rented")
			visit(row.to)
			act("life_story" if id%2==0 else "life_tip")
			check(d.step=="return" and d.clips[0]==d.bulletin,"broadcast")
			visit(id)
			act(action)
			check(d.held_fee==0,"deposit repaid")
		"letter":
			visit(row.to)
			act("life_clue")
			check(d.step=="confirm" and d.choice in [0,1,2],"clue")
			visit(id)
			act("life_answer"+str((d.choice+1)%3))
			check(d.job==id and s.d.cash==before,"incorrect clue")
			action="life_answer"+str(d.choice)
			act(action)
		"fix":
			visit(row.to)
			act("life_collect")
			check(d.step=="parts" and d.kits==0,"free part only")
			visit(id)
			action="life_parts"
			pay+=5
			act(action)
		"photo":
			action="life_print"
			pay+=photo(id,row.to)
	receipt(action,id,pay,before,earned,count)
	print("PAID ",id," ",row.kind," ",pay," total ",d.earned)

func salvage(label:String,keys:Dictionary):
	var original:Dictionary=s.d.duplicate(true)
	var broken:Dictionary=original.duplicate(true)
	broken.community.merge(keys,true)
	var read:=Session.new()
	read.slot.path=s.slot.path
	check(s.slot.write(original) and s.slot.write(broken) and read.restore() and read.d==original,
		"recover "+label)

func locker():
	visit(0)
	act("life_shop")
	var start:int=s.d.cash
	check(s.panel.opened and s.panel.circle.page=="store" and c.price()==6,"partner prices")
	for i in 6:
		phone("buy")
		phone("store")
	check(d.locker==6 and d.locker_at==0 and d.kits==0 and s.d.cash==start-36,"six stored")
	await view(0,"market",Vector3(-3.4,1.9,4.8))
	phone("buy")
	phone("store")
	check(d.locker==6 and d.kits==1,"full locker")
	s.panel.close_phone()
	roundtrip("locker")
	salvage("negative earnings",{"earned":-4})
	salvage("bad time",{"started":NAN})
	salvage("unknown task",{"job":32})
	salvage("not a market",{"locker_at":1})
	salvage("no locker",{"locker_at":-1})
	salvage("overflow",{"locker":7})
	salvage("unknown contact",{"bonds":{999:2}})
	salvage("missing clue",{"job":4,"step":"confirm","choice":-1})
	salvage("missing photo",{"job":0,"step":"print","photo":""})
	salvage("contradictory loan",{"job":2,"step":"interview","held_fee":15,"taken":true})
	# Real scene unload/reload with the last good ledger as backup.
	var sum:int=d.earned
	await leave()
	check(s.restore() and s.d.community.earned==sum,"recover after leaving")
	await campus()
	visit(4)
	act("life_shop")
	phone("retrieve")
	phone("store")
	check(d.locker==6 and d.locker_at==0 and d.kits==1,"original store only")
	phone("locker")
	check(s.d.target==People[0].at,"locker pin")
	visit(0)
	act("life_shop")
	for i in 3:phone("retrieve")
	check(d.kits==3 and d.locker==4,"bag capacity")
	for i in 4:
		phone("sell")
		phone("retrieve")
	check(d.locker_at==-1 and d.locker==0 and d.kits==3 and s.d.cash==start-42+16,"sell and recover")
	s.panel.close_phone()
	visit(1)
	c.trade("sell")
	check(d.kits==3 and s.d.cash==start-26,"remote sale denied")

func tomorrow():
	visit(0)
	var cash:int=s.d.cash
	var now:float=s.absolute_time()
	act("life_shift")
	s.context()
	s.act("life_shift")
	check(not offered("life_shift") and s.d.cash==cash+8 and absf(s.absolute_time()-now-5.)<.01,"daily shift")
	s.advance(1172.-s.d.minute)
	s.act("sleep")
	refresh()
	check(s.d.day==2 and offered("life_start") and offered("life_shift"),"daily reset")
	act("life_shift")
	check(s.d.cash==cash+16,"second shift")
	visit(3)
	act("life_start")
	act("life_fix")
	check(d.kits==2 and s.d.cash==cash+34 and d.receipts.get(3)==2,"own repair kit")
	visit(1)
	act("life_start")
	s.panel.open_circle("home")
	phone("quit")
	check(d.job==1,"first quit asks")
	phone("quit")
	s.panel.close_phone()
	check(d.job==-1 and d.carrier=="" and not s.carrying(),"cancel releases hands")
	visit(2)
	act("life_start")
	var bond:int=c.bond(2)
	check(bond>=2 and d.held_fee==0,"friend loan")
	s.advance(1440.)
	refresh()
	check(d.job==2 and d.step=="interview","active across midnight")
	act("life_giveback")
	check(d.job==-1 and d.held_fee==0 and s.d.cash==cash+34,"return without pay")

func partners():
	s.panel.open_circle("board")
	var pins:={}
	for page in 6:
		for row in s.panel.circle.rows():
			if row[0].begins_with("pin"):pins[row[0]]=true
		phone("page")
	check(pins.size()==People.size(),"phone board covers every commission")
	s.panel.open_circle("members")
	phone("call0")
	check(d.kits==3 and d.calls.get(0)==s.d.day and s.d.target==People[0].at,"friend gift")
	visit(3)
	act("life_start")
	var before:int=s.d.cash
	act("life_friend")
	check(d.kits==3 and d.job==-1 and s.d.cash==before+18,"friend repair")
	visit(9)
	act("life_start")
	act("life_buyfix")
	check(d.kits==3 and d.job==-1 and s.d.cash==before+27,"buy repair at desk")
	visit(0)
	act("life_shop")
	phone("sell")
	check(d.kits==2,"make room for another kit")
	s.panel.open_circle("members")
	phone("call0")
	check(d.kits==2,"one gift per day")
	s.panel.close_phone()

func clubs():
	s.panel.open_circle("radio")
	phone("join_photo")
	phone("join_tape")
	check(d.club=="photo" and d.signed==s.d.day,"one editor change per day")
	if not headless:
		for i in 4:await RenderingServer.frame_post_draw
		check(root.get_texture().get_image().save_jpg(OUT+"radio.jpg",.96)==OK,"editor panel")
	visit(0)
	act("life_start")
	var before:int=s.d.cash
	photo(0,3)
	check(s.d.cash==before+Book.PAY.photo+11,"editor fee once")
	s.advance(1440.)
	s.panel.open_circle("radio")
	phone("join_tape")
	check(d.club=="tape" and d.signed==s.d.day,"change editor tomorrow")
	s.panel.close_phone()
	roundtrip("editor")

func ask():
	var e=g.extras
	g.travel_to(Vector2(0,106),0.)
	e.update_local(2.,g.avatar.position,g.town)
	for w in e._walkers:
		if not w.student or w.role!=e.Visitor.WALK or w.weight<.7:continue
		var p:Vector3=w.student.position
		if p.distance_to(g.avatar.position)>70.:continue
		var at:=p+Vector3.BACK*1.8
		g.travel_to(Vector2(at.x,-at.z),0.)
		e.update_local(0.,g.avatar.position,g.town)
		refresh()
		if not offered("life_hint"):continue
		act("life_hint")
		check(s.d.target==People[c.nearby("",true)].at,"local hint")
		act("life_market")
		check(s.d.target==People[c.nearby("shop")].at,"store directions")
		print("ASK ",g.avatar.position," distance ",g.avatar.position.distance_to(e.nearest[e.Visitor.WALK]))
		e.hide()
		s.context()
		check(not offered("life_hint"),"no invisible guide")
		e.show()
		return
	check(false,"nearby student")

func run():
	s.slot.path=ProjectSettings.globalize_path(OUT+"saves/")
	DirAccess.make_dir_recursive_absolute(s.slot.path)
	s.start(false,false,true)
	await campus()
	c.join("tape")
	check(d.club=="","editor locked")
	s.act("nav_lake")
	check(not d.focus and not s.d.dispatch.focus,"film navigation takes focus")
	c.track()
	check(d.focus and not s.d.dispatch.focus,"commission navigation takes focus")
	s.act("dispatch_focus")
	check(not d.focus and s.d.dispatch.focus,"dispatch navigation takes focus")
	c.track()
	ask()
	for i in People.size():
		await commission(i)
		await process_frame
	check(reached.size()==32 and d.completed==32 and d.receipts.size()==32,"all contacts")
	check(d.earned==977 and s.d.cash==1027,"full first-day ledger")
	print("TOTAL ",reached.size()," jobs ",d.completed," earned ",d.earned," cash ",s.d.cash)
	await locker()
	tomorrow()
	partners()
	roundtrip("day three")
	await clubs()
	await leave()
	print("Community35 checks ",checked," failures ",bad)
	quit(int(bad>0))
