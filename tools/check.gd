extends SceneTree
var g
var visible:=DisplayServer.get_name()!="headless"
var failures:=0
func _initialize(): run.call_deferred()
func frames(n:int):
	for i in n:await physics_frame
func snap(label:String):
	print("CHECK ",label," ",g.mode," ",g.avatar.position," near ",("BIKE" if g.near.is_bike else "SEAT") if g.near else "-", " fps ",Engine.get_frames_per_second()," ",g.message)
	if visible:
		await RenderingServer.frame_post_draw
		root.get_texture().get_image().save_png(ProjectSettings.globalize_path("res://../qa/"+label+".png"))
func wait_mode(mode:String,fraction:=0.,limit:=400):
	for t in limit:
		if g.mode==mode and g.phase>=fraction:return true
		await physics_frame
	push_error("expected "+mode+" got "+str(g.mode)+" at "+str(g.avatar.position))
	failures+=1
	return false
func press(k,down=true):
	var ev=InputEventKey.new()
	ev.physical_keycode=k
	ev.keycode=k
	ev.pressed=down
	Input.parse_input_event(ev)
func run():
	g=load("res://campus.tscn").instantiate()
	root.add_child(g)
	await frames(26)
	if not g.ready_to_play:quit(2);return
	print("Bike ",g.street.intro_bike.pos()," bench ",g.street.intro_seat.pos()," spawn surface ",g.town.surface(g.avatar.position))
	await snap("arrival")
	if "--start" in OS.get_cmdline_user_args():quit();return
	press(KEY_E)
	await frames(3)
	press(KEY_E,false)
	if not await wait_mode("scan",.54,280):await snap("error");quit(1);return
	await snap("unlock")
	await wait_mode("mount",.55)
	await snap("mount")
	await wait_mode("ride")
	await frames(33)
	press(KEY_W)
	await frames(92)
	await snap("pedal")
	press(KEY_A)
	await frames(24)
	press(KEY_A,false)
	press(KEY_W,false)
	await snap("turn")
	g.interact()
	await wait_mode("dismount",.1,190)
	await wait_mode("walk")
	await snap("dropped")
	var s=g.street.intro_seat
	g.avatar.position=g.HOME
	g.avatar.position.y=g.town.level(g.avatar.position)
	g.yaw=g.START
	g.pitch=-.135
	g.heading=g.START
	await frames(38)
	press(KEY_A)
	await frames(27)
	press(KEY_A,false)
	await frames(15)
	await snap("beside")
	g.request=true
	await wait_mode("sit",1.,350)
	await frames(30)
	await snap("relax")
	g.yaw=g.heading+2.12
	g.pitch=-.26
	await frames(18)
	await snap("bench")
	g.interact()
	await wait_mode("walk",0.,120)
	await frames(34)
	await snap("stood")
	print("Tests complete. Failures ",failures)
	quit(failures)
