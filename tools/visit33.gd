extends "res://../tools/visit32.gd"
## Menu -> Rixin -> delivery loan -> title -> resume, with normal keyboard input.
const ROUNDS="res://../qa/v33/rounds/"

func view(id:String):
	for i in 4:await RenderingServer.frame_post_draw
	expect(root.get_texture().get_image().save_jpg(ROUNDS+id+".jpg",.95)==OK,id)

func run():
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(ROUNDS))
	app=load("res://arrival.tscn").instantiate()
	root.add_child(app)
	await page("home")
	key(KEY_DOWN)
	key(KEY_ENTER)
	await page("after")
	key(KEY_UP)
	await frames(22)
	await view("01-menu")
	key(KEY_ENTER)
	await wait_until(false)
	var s=app.session
	expect(s!=null and s.d.dispatch.focus,"new campaign")
	await view("01-start")
	key(KEY_TAB)
	key(KEY_Q)
	expect(s.phone_open() and not s.panel.dispatch,"Q switches to screening")
	key(KEY_Q)
	expect(s.panel.dispatch,"Q returns to deliveries")
	await view("01-orders")
	key(KEY_TAB)
	var g=app.game
	var depot:Vector2=s.Supply.RIXIN
	expect(g.travel_to(depot-Vector2(0,1.78),0.)>=0.,"landing")
	await frames(28)
	await action("supply_take0")
	var car=g.trip.fleet.all["cart-rixin"]
	var p:Vector3=car.onto()
	g.travel_to(Vector2(p.x,-p.z),car.heading())
	await frames(28)
	await action("supply_load")
	await action("fleet_sign")
	await action("fleet_board")
	for i in 360:
		if g.mode=="ride":break
		await process_frame
	expect(g.mode=="ride","mounted")
	await frames(35)
	await view("02-drive")
	await title()
	key(KEY_DOWN)
	key(KEY_ENTER)
	await page("after")
	expect(app.menu.can_continue,"saved loan")
	key(KEY_ENTER)
	await wait_until(false)
	s=app.session
	expect(s.loads("cart-rixin")==1 and app.game.mode=="walk" and s.d.dispatch.focus,"cargo after title")
	await view("09-resume")
	g=app.game
	expect(g.cam.position.distance_to(g.avatar.position)>2.4 and g.trip.fleet.nearby()=="cart-rixin","clear camera beside cart")
	var site=s.Doors.SITES["莘子园餐厅"]
	var angle:=deg_to_rad(site[4])
	var door:Vector2=s.Doors.threshold(site)
	g.travel_to(s.Supply.SHENZI-Vector2(0,1.7),angle)
	await frames(32)
	await action("supply_take1")
	var start:=Vector3(door.x,0,-door.y)+Basis(Vector3.UP,angle).z*5.
	start.y=g.town.level(start)
	var end:=Vector3(door.x,0,-door.y)
	end.y=g.town.level(end)
	expect(g.clear_segment(start,end),"central approach clear")
	g.travel_to(door,angle)
	await frames(32)
	expect(g.doorway=="莘子园餐厅","canteen approach")
	key(KEY_E)
	await wait_until(true)
	expect(s.site=="shenzi" and s.carrying() and s.loads("cart-rixin")==1,"room retains both items")
	await view("09-shenzi")
	key(KEY_M)
	await wait_until(false)
	expect(s.site=="" and s.carrying() and s.loads("cart-rixin")==1,"exit retains both items")
	await view("09-door")
	await title()
	app.queue_free()
	await frames(12)
	print("VISIT33 failures ",failures)
	quit(int(failures!=0))
