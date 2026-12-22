extends "res://../tools/visit32.gd"
## Uses the same menu, mouse, key events, phone and save slot as a player.
const OUT="res://../qa/v36/rounds/"

func capture(tag:String):
	for i in 3:await RenderingServer.frame_post_draw
	expect(root.get_texture().get_image().save_jpg(OUT+tag+".jpg",.965)==OK,tag)

func button(index:int,down:bool):
	var event:=InputEventMouseButton.new()
	event.button_index=index
	event.pressed=down
	root.push_input(event,true)

func click(index:int):
	button(index,true)
	button(index,false)

func hold(code:int,down:bool):
	var event:=InputEventKey.new()
	event.physical_keycode=code
	event.keycode=code
	event.pressed=down
	root.push_input(event,true)

func motion(delta:Vector2):
	var e:=InputEventMouseMotion.new()
	e.relative=delta
	e.screen_relative=delta
	root.push_input(e,true)

func aim_at(g,point:Vector3):
	var angle:Vector3=Basis.looking_at(point-g.cam.global_position).get_euler()
	g.yaw=angle.y
	g.pitch=angle.x

func run():
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(OUT))
	app=load("res://arrival.tscn").instantiate()
	root.add_child(app)
	await page("home")
	key(KEY_DOWN)
	key(KEY_ENTER)
	await page("after")
	key(KEY_DOWN)
	key(KEY_DOWN)
	key(KEY_ENTER)
	await wait_until(false)
	var g=app.game
	var s=app.session
	var w=s.weapons
	var d:Dictionary=w.d
	await capture("start")
	hold(KEY_Q,true)
	motion(Vector2(118,0))
	expect(w.wheel and w.cursor==2,"wheel selects AK")
	await capture("wheel")
	hold(KEY_Q,false)
	expect(not w.wheel and w.slot==0 and s.d.cash==50,"locked leaves hands free")
	await action("life_armory")
	expect(s.phone_open() and s.panel.circle.page=="armory","stall")
	key(KEY_DOWN)
	key(KEY_DOWN)
	await capture("store")
	key(KEY_ENTER)
	expect(d.owned[3] and s.d.cash==14 and d.mag[3]==5,"purchase")
	key(KEY_DOWN)
	key(KEY_DOWN)
	key(KEY_ENTER)
	await frames(25)
	print("START JOB ",d," ",s.message)
	expect(d.job==0 and w.slot==1 and not s.phone_open(),"commission starts")
	if d.job<0:
		quit(1)
		return
	await capture("drones")
	button(MOUSE_BUTTON_RIGHT,true)
	await frames(24)
	await capture("aim")
	button(MOUSE_BUTTON_RIGHT,false)
	key(KEY_3)
	button(MOUSE_BUTTON_RIGHT,true)
	await frames(18)
	expect(w.scoped() and w.scope_power()==4,"scope")
	click(MOUSE_BUTTON_WHEEL_UP)
	await frames(4)
	expect(w.scope_power()==8 and g.cam.fov<8.,"magnification")
	click(MOUSE_BUTTON_WHEEL_DOWN)
	for i in 3:
		if d.job<0:break
		for frame in 11:
			aim_at(g,w.mission.center(i))
			await frames(1)
		if i==0:await capture("scope")
		click(MOUSE_BUTTON_LEFT)
		await frames(2)
		print("SHOT ",i," ",d.hp," mag ",d.mag[3]," ",s.message)
		if i==0:await capture("tag")
		await frames(48)
		if i==0 and "--restore-job" in OS.get_cmdline_user_args():
			await title()
			key(KEY_DOWN)
			key(KEY_ENTER)
			await page("after")
			key(KEY_ENTER)
			await wait_until(false)
			g=app.game
			s=app.session
			w=s.weapons
			d=w.d
			expect(d.job==0 and d.hp==[0,100,100] and w.slot==0 and not w.scoped(),"resume active job")
			expect(not w.mission._bots[0].visible and w.mission._bots[1].visible,"restored targets")
			key(KEY_3)
			button(MOUSE_BUTTON_RIGHT,true)
			await frames(18)
	button(MOUSE_BUTTON_RIGHT,false)
	expect(d.job==-1 and d.paid.get(0)==1 and s.d.cash==46 and d.mag[3]==2,"three drone reboot")
	key(KEY_R)
	expect(w.reload_amount>0.,"reload key accepted")
	await frames(30)
	await capture("reload")
	print("RELOAD ",w.reload_amount," ",d.reserve[3]," ",w.slot)
	expect(w.reload_amount>0. and d.reserve[3]==10,"no early ammo")
	key(KEY_4)
	await frames(2)
	expect(w.reload_amount==0. and d.mag[3]==2 and d.reserve[3]==10,"no reload on swap")
	key(KEY_3)
	key(KEY_R)
	await frames(106)
	expect(d.mag[3]==5 and d.reserve[3]==7,"completed reload")
	key(KEY_0)
	await action("life_armory")
	key(KEY_DOWN)
	key(KEY_ENTER)
	key(KEY_TAB)
	await frames(5)
	expect(d.owned[2] and s.d.cash==22,"second purchase")
	hold(KEY_Q,true)
	motion(Vector2(159,-4))
	hold(KEY_Q,false)
	expect(w.slot==2,"wheel equips")
	if "--inspect" in OS.get_cmdline_user_args():
		for i in 4:
			hold(KEY_Q,true)
			key([KEY_UP,KEY_RIGHT,KEY_DOWN,KEY_LEFT][i])
			click(MOUSE_BUTTON_LEFT)
			await frames(10)
			await capture("view"+str(i+1))
			motion(Vector2(60,14))
			click(MOUSE_BUTTON_WHEEL_UP)
			await frames(4)
			await capture("turn"+str(i+1))
			click(MOUSE_BUTTON_RIGHT)
			expect(not w.inspector and w.wheel,"return to wheel")
			hold(KEY_Q,false)
			await frames(2)
	key(KEY_2)
	g.pitch=.285
	await frames(32)
	button(MOUSE_BUTTON_RIGHT,true)
	await frames(23)
	await capture("ak")
	button(MOUSE_BUTTON_LEFT,true)
	await frames(19)
	button(MOUSE_BUTTON_LEFT,false)
	button(MOUSE_BUTTON_RIGHT,false)
	var left:int=d.mag[2]
	expect(left<23 and left>=20,"continuous burst")
	key(KEY_TAB)
	await frames(12)
	expect(not w._trigger and d.mag[2]==left and not w.hud.visible,"no leaked fire under phone")
	key(KEY_TAB)
	key(KEY_4)
	await frames(8)
	click(MOUSE_BUTTON_LEFT)
	for i in 17:await physics_frame
	print("KNIFE phase ",w.swing," stamina ",s.d.community.energy," slot ",w.slot," shots ",d.shots)
	expect(w.swing>=.48 and s.d.community.energy<100.,"swing reaches contact")
	await capture("blade")
	await frames(35)
	expect(w.swing==0.,"end of swing")
	key(KEY_0)
	expect(w.slot==0,"holster")
	await title()
	key(KEY_DOWN)
	key(KEY_ENTER)
	await page("after")
	key(KEY_ENTER)
	await wait_until(false)
	s=app.session
	expect(s.d.armory==d and s.d.cash==22 and s.weapons.slot==0,"persisted gear, safe restore")
	print("RESTORE ",s.d.armory)
	await title()
	app.queue_free()
	await frames(12)
	print("VISIT36 failures ",failures)
	quit(int(failures!=0))
