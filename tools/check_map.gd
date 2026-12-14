extends SceneTree
## Exercise the chart with actual viewport events. Run with -- --check
## so the temporary test window never captures the desktop pointer.
var failures:=0
func _initialize():
	run.call_deferred()

func check(ok:bool,reason:String):
	if not ok:
		failures+=1
		push_error(reason)

func press(k:Key):
	for down in [true,false]:
		var e=InputEventKey.new()
		e.pressed=down
		e.keycode=k
		e.physical_keycode=k
		root.push_input(e,true)

func click(pos:Vector2):
	for down in [true,false]:
		var e=InputEventMouseButton.new()
		e.button_index=MOUSE_BUTTON_LEFT
		e.position=pos
		e.pressed=down
		root.push_input(e,true)

func capture(name:String):
	if DisplayServer.get_name()=="headless" or "--snapshot" not in OS.get_cmdline_user_args():return
	for j in 4:await process_frame
	await RenderingServer.frame_post_draw
	var out=ProjectSettings.globalize_path("res://../qa/atlas")
	DirAccess.make_dir_recursive_absolute(out)
	check(root.get_texture().get_image().save_png(out+"/"+name+".png")==OK,"Map screenshot")

func run():
	var g=load("res://campus.tscn").instantiate()
	root.add_child(g)
	for i in 10:await process_frame
	var a=g.atlas
	press(KEY_M)
	check(a.visible,"M did not open chart")
	await capture("overview")
	if g.audio:check(g.audio.music_enabled,"M muted music")
	press(KEY_M)
	check(not a.visible,"M did not close chart")
	if g.audio:
		press(KEY_B)
		check(not g.audio.music_enabled,"B did not mute music")
		press(KEY_B)
	press(KEY_M)
	press(KEY_DOWN)
	check(a.chosen and a.pick==0,"Keyboard selection failed")
	press(KEY_TAB)
	check(a.group==1 and not a.chosen,"Tab failed to reset selection")
	click((a.group_tab(2).get_center()-a.FRAME.size*.5)*a.factor()+a.size*.5)
	check(a.group==2 and a.places.size()==23,"Apartment filter or count")
	press(KEY_DOWN)
	press(KEY_PAGEDOWN)
	check(a.pick==a.places[a.ROWS],"Page down failed within filtered list")
	press(KEY_UP)
	check(a.pick==a.places[a.ROWS-1],"Up left the category")
	await capture("dorms")
	var filtered={}
	for k in range(1,a.GROUPS.size()):
		a.filter_places(k)
		check(not a.places.is_empty(),"Empty category")
		for i in a.places:
			check(not filtered.has(i),"Duplicate category")
			filtered[i]=true
	check(filtered.size()==a.NAMES.size(),"Missing destination")
	if DisplayServer.get_name()!="headless":
		a.filter_places(5)
		for j in 3:await process_frame
		check(not a.texts.is_empty(),"Missing scenery labels")
		for i in a.texts:
			check(a.hit(a.texts[i].get_center())==i,"Label hit "+a.NAMES[i][0])
		var yan=a.NAMES.find_custom(func(item):return item[0]=="晏湖")
		check(yan>=0,"Missing Yan Lake")
		if yan>=0:
			click((a.screen(a.label(yan))-a.FRAME.size*.5)*a.factor()+a.size*.5)
			check(a.pick==yan,"Yan Lake marker did not select the lake")
			await capture("yan")
		a.filter_places(0)
		a.overview()
		for i in 2:await process_frame
		for title in ["晏湖","唐敖庆楼"]:
			var id=a.NAMES.find_custom(func(item):return item[0]==title)
			check(id>=0 and a.hit(a.screen(a.label(id)))==id,"Overview marker "+title)
	press(KEY_ESCAPE)
	check(not a.visible,"Cancel did not close chart")
	press(KEY_M)
	var origin=a.player()
	a.chosen=true
	a.spot=Vector2(-1394.,155.)
	press(KEY_ENTER)
	check(a.visible and a.player()==origin and not a.warning.is_empty(),"Invalid target accepted")
	a.choose(4)
	await capture("map")
	press(KEY_ENTER)
	check(a.player().distance_to(a.label(4))<1.,"Missed Qing Lake bridge")
	press(KEY_M)
	# Place a free pin away from any labels. Screen transforms need to
	# invert at the pointer even on a non-native or resized viewport.
	var point=Vector2(-144.,399.)
	a.center=point
	a.clamp_view()
	a.zoom_map(a.ORIGIN,7.4)
	await process_frame
	await process_frame
	click((a.screen(point)-a.FRAME.size*.5)*a.factor()+a.size*.5)
	check(a.pick<0 and a.chosen and a.spot.distance_to(point)<.01,"Free selection failed")
	click((a.GO.get_center()-a.FRAME.size*.5)*a.factor()+a.size*.5)
	check(not a.visible and a.player().distance_to(point)<3.,"Free travel failed")
	for ride in [false,true]:
		var seat=g.street.intro_seat
		var bike=g.street.intro_bike
		g.selected=bike if ride else seat
		g.selected.active(false)
		g.begin("ride" if ride else "sit")
		g.phase=1.
		g.set_wheels(ride)
		for i in a.NAMES.size():
			press(KEY_M)
			a.choose(i)
			press(KEY_ENTER)
			var dist=a.player().distance_to(a.spot)
			var p=g.avatar.position
			check(not a.visible and dist<6. and absf(p.y-g.town.level(p))<.01 and g.town.surface(p) in [1,2,3],"Landing "+str(i))
			if ride:
				check(g.mode=="ride" and bike.pos().distance_to(p)<.02 and not g.front_wheel.disabled,"Bike transfer")
			else:
				check(g.mode=="walk" and not g.selected and seat.body.collision_layer==2,"Seat release")
			print("ride" if ride else "walk"," ",i," ",a.NAMES[i][0]," ",p," offset ",snappedf(dist,.1))
			await physics_frame
	print("Map checks complete. Failures ",failures)
	g.queue_free()
	await create_timer(.25).timeout
	quit(1 if failures else 0)
