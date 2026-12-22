extends SceneTree
## An isolated round trip using the real menu, pause, room loader, phone
## and save slot. Warp only between the fixed test cameras, never in play.
const DIR="res://../qa/v32/visits/"
var app
var failures:=0

func _initialize():
	var flags:=OS.get_cmdline_user_args()
	if not "--check" in flags or not "--menu-test" in flags or DisplayServer.get_name()=="headless":
		quit(2)
		return
	run.call_deferred()

func expect(ok:bool,description:String):
	if not ok:
		push_error(description)
		failures+=1

func key(k:Key):
	for down in [true,false]:
		var event:=InputEventKey.new()
		event.physical_keycode=k
		event.keycode=k
		event.pressed=down
		root.push_input(event,true)

func frames(n:=4):
	for i in n:await process_frame

func page(id:String):
	for i in 180:
		await process_frame
		if app.menu.page==id and app.menu.next=="" and app.menu.menu_opacity>=1.:return
	expect(false,"Expected menu "+id+" got "+app.menu.page)

func wait_until(indoor:bool):
	for i in 1200:
		await process_frame
		if app.playing and not app.busy and is_instance_valid(app.room)==indoor:
			await frames(20)
			return
	push_error("timeout "+app.menu.page)
	quit(1)
	await process_frame

func snap(id:String):
	for i in 3:await RenderingServer.frame_post_draw
	var image:=root.get_texture().get_image()
	expect(image.save_jpg(DIR+id+".jpg",.96)==OK,"failed to save "+id)
	var s=app.session
	print(id," ",s.site," ",s.d.minute," ",s.d.box," ",s.d.chase," ",s.d.result," ",s.actions.map(func(a):return a.id))

func position_room(p:Vector3,aim:Vector3):
	var w=app.room
	w.avatar.position=p
	w.cam.look_at_from_position(p+Vector3.UP*1.62,aim)
	w.yaw=w.cam.rotation.y
	w.pitch=w.cam.rotation.x
	await frames()

func action(id:String):
	var s=app.session
	for i in s.actions.size():
		if s.panel.selected==id:
			key(KEY_E)
			await frames()
			return
		key(KEY_F)
	expect(false,"Action missing "+id+" in "+str(s.actions))

func title():
	key(KEY_ESCAPE)
	await page("home")
	expect(paused,"not paused")
	key(KEY_DOWN)
	key(KEY_DOWN)
	key(KEY_ENTER)
	await page("confirm")
	key(KEY_RIGHT)
	key(KEY_ENTER)
	await page("home")
	expect(not paused and not app.session and not app.playing,"did not return to title")

func resume_after():
	key(KEY_DOWN)
	key(KEY_ENTER)
	await page("after")
	expect(app.menu.can_continue,"missing continue")
	key(KEY_ENTER)
	await wait_until(true)

func run():
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(DIR))
	app=load("res://arrival.tscn").instantiate()
	root.add_child(app)
	await page("home")
	if "--loop" in OS.get_cmdline_user_args():
		await repeat_doors()
		return
	key(KEY_DOWN)
	key(KEY_ENTER)
	await page("after")
	key(KEY_DOWN)
	key(KEY_ENTER)
	await wait_until(false)
	var s=app.session
	expect(s!=null and s.d.rain and app.game.doorway=="湖畔餐厅","start position")
	await snap("01-hupan")
	key(KEY_TAB)
	await frames()
	expect(s.phone_open(),"phone")
	await snap("02-phone")
	key(KEY_ESCAPE)
	key(KEY_M)
	var t:float=s.d.minute
	await frames()
	expect(app.game.atlas.visible and s.d.minute==t,"map pause")
	key(KEY_ESCAPE)
	key(KEY_E)
	await wait_until(true)
	await snap("03-hall")
	await position_room(Vector3(7.,0,7.55),Vector3(7.7,1.08,8.9))
	await snap("04-owner")
	await action("take")
	expect(s.d.seen and s.d.loan=="taken","witness")
	await snap("05-take")
	var p:Vector3=app.room.avatar.position
	var chase:String=s.d.chase
	await title()
	await resume_after()
	s=app.session
	expect(s.d.loan=="taken" and s.d.box=="hand" and s.d.chase==chase,"pursuit not saved")
	expect(app.room.avatar.position.distance_to(p)<.1,"room resume")
	await frames(120)
	await snap("06-caught")
	expect(s.d.caught and s.d.chase=="","failed to catch")
	await action("borrow")
	expect(s.d.cash==20 and s.d.loan=="paid","borrow")
	await position_room(Vector3(6.25,0,11.74),Vector3(6.25,1.5,13.))
	await action("exit")
	await wait_until(false)
	expect(s.d.box=="hand" and s.d.loan=="paid","hand ownership through door")
	var g=app.game
	g.travel_to(Vector2(-89.45,901.55),0.)
	await frames(25)
	await snap("07-carrier")
	await action("load")
	expect(s.d.box=="bike" and g.trip.carrier!=null,"load")
	var basket:Vector3=g.trip.cargo_pos()
	await snap("08-loaded")
	g.travel_to(Vector2(114.97,822.02),deg_to_rad(-35.3))
	await frames(24)
	expect(g.doorway=="敬信楼","jingxin")
	key(KEY_E)
	await wait_until(true)
	s.advance(1114.99-s.d.minute)
	await frames(18)
	expect(s.wet() and app.room.visit.weather==1 and app.room.light.weather_fx.visible,"indoor rain")
	await snap("09-rain")
	await position_room(Vector3(1.03,0,-7.312),Vector3(2.76,1.32,-7.33))
	await snap("10-cheng")
	await action("reserve")
	key(KEY_TAB)
	key(KEY_ENTER)
	await frames()
	expect(s.d.room and s.d.notice,"phone notice")
	await snap("11-notice")
	key(KEY_TAB)
	await action("wait")
	expect(s.d.result=="room" and s.d.box=="bike" and s.d.deposit==30,"independent outcomes")
	app.room.place_camera(0)
	await frames()
	await snap("12-room")
	await title()
	key(KEY_ENTER)
	await wait_until(false)
	expect(not app.session and not app.game.trip and app.game.climate.rate==1.,"leaked into roam")
	expect(app.game.memories.book_path.find("/AfterClass/")==-1 and app.game.memories.book_path.find("/qa/v32/")==-1,"album isolation")
	await title()
	await resume_after()
	s=app.session
	expect(s.d.result=="room" and s.d.box=="bike" and s.d.cash==20 and s.wet(),"resume in auditorium")
	key(KEY_M)
	await wait_until(false)
	g=app.game
	expect(g.trip.cargo_pos().distance_to(basket)<.03,"basket continuity")
	g.travel_to(Vector2(-89.45,901.55),0.)
	await frames(20)
	await action("unload")
	await action("drop")
	expect(s.d.box=="ground","drop")
	await action("pick")
	expect(s.d.box=="hand","pick")
	s.advance(1170.-s.d.minute)
	key(KEY_TAB)
	for i in 6:key(KEY_DOWN)
	key(KEY_ENTER)
	await frames()
	key(KEY_TAB)
	await frames()
	expect(s.d.day==2 and not s.wet(),"next morning")
	await snap("13-next")
	g.travel_to(Vector2(-93.15,894.37),deg_to_rad(169.7))
	await frames(22)
	await action("interact")
	await wait_until(true)
	await position_room(Vector3(7.,0,7.55),Vector3(7.7,1.08,8.9))
	await action("return")
	await snap("14-return")
	expect(s.d.cash==50 and s.d.loan=="" and s.d.box=="owner","return and refund")
	await title()
	print("VISIT32 failures ",failures)
	app.queue_free()
	await frames(10)
	quit(int(failures!=0))

func repeat_doors():
	app._activate("after_sun")
	await wait_until(false)
	var s=app.session
	var buses:=AudioServer.bus_count
	var memory:=[]
	for i in 10:
		var title:="湖畔餐厅" if i%2==0 else "敬信楼"
		var data=app.Doors.SITES[title]
		var g=app.game
		g.travel_to(app.Doors.threshold(data),deg_to_rad(data[4]))
		await frames(20)
		var before:WeakRef=weakref(g)
		var start:=Time.get_ticks_msec()
		key(KEY_E)
		await wait_until(true)
		var entered:=Time.get_ticks_msec()
		expect(not before.get_ref() and app.room.visit.title==title,"old campus released")
		var interior:WeakRef=weakref(app.room)
		if i==0:
			await position_room(Vector3(7.,0,7.55),Vector3(7.7,1.1,8.9))
			await action("borrow")
		await snap("loop%02d"%i)
		var leaving:=Time.get_ticks_msec()
		key(KEY_M)
		await wait_until(false)
		expect(not interior.get_ref() and app.game.session==s,"old room released")
		expect(s.d.box=="hand" and s.d.cash==20 and s.d.deposit==30,"cargo and cash")
		expect(AudioServer.bus_count==buses,"audio buses")
		var mb:=OS.get_static_memory_usage()/1048576.
		memory.append(mb)
		print("ROUND ",i+1," entry ",entered-start," return ",Time.get_ticks_msec()-leaving,
				" nodes ",get_node_count()," static %.1f MiB"%mb," video ",
				RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_VIDEO_MEM_USED)>>20)
	expect(memory.back()-memory[1]<32.,"resident resource growth")
	var g=app.game
	var base:=Vector3(76,.025,-774.7)
	var rot:=Basis(Vector3.UP,1.075)
	var stand:=base+rot*Vector3(-1.42,0,2.35)
	g.travel_to(Vector2(stand.x,-stand.z),1.075)
	await frames(20)
	await action("connect")
	var friend:Vector3=s.stage.person("yuan")
	g.travel_to(Vector2(friend.x+1.,-friend.z),1.075)
	await frames(22)
	await action("wait")
	expect(s.d.result=="lake" and s.d.box=="screen","sunny outdoor premiere")
	await snap("15-lake")
	await title()
	print("LOOP32 failures ",failures)
	app.queue_free()
	await frames(10)
	quit(int(failures!=0))
