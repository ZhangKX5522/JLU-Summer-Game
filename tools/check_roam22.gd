extends SceneTree
## Measure a real moving camera with HUD, sound and campus traffic.
## Run with --disable-vsync, without --fixed-fps. Screenshots are taken outside
## timed intervals. Results vary with background load, hardware and settings.
func _initialize():run.call_deferred()

func key(code:Key,pressed:bool):
	var event:=InputEventKey.new()
	event.keycode=code
	event.physical_keycode=code
	event.pressed=pressed
	Input.parse_input_event(event)
	Input.flush_buffered_events()

func run():
	if not OS.get_cmdline_user_args().has("--check") or DisplayServer.get_name()=="headless":quit(2);return
	var revision:="v23" if "--v23" in OS.get_cmdline_user_args() else "v22"
	var output:=ProjectSettings.globalize_path("res://../qa/"+revision+"/roam/")
	DirAccess.make_dir_recursive_absolute(output)
	var game=load("res://campus.tscn").instantiate()
	root.add_child(game)
	for i in 24:await process_frame
	if not game.ready_to_play:quit(2);return
	for sample in [["autumn",2,9.77,0],["rain",1,15.24,1],["winter",3,10.17,2]]:
		if game.travel_to(Vector2(123.,796.),1.49)<0.:quit(2);return
		game.climate.season=sample[1]
		game.climate.hour=sample[2]
		game.climate.weather=sample[3]
		game.climate.apply(0.,true)
		for i in 46:await process_frame
		key(KEY_W,true)
		key(KEY_SHIFT,true)
		for i in 14:await process_frame
		var start:Vector3=game.avatar.position
		var times:Array[float]=[]
		var last:=Time.get_ticks_usec()
		var initial:=last
		for i in 240:
			await process_frame
			var now:=Time.get_ticks_usec()
			times.append((now-last)*.001)
			last=now
		key(KEY_W,false)
		key(KEY_SHIFT,false)
		times.sort()
		var travel:float=game.avatar.position.distance_to(start)
		print(sample[0]," ",root.size," m ",snappedf(travel,.1)," FPS ",snappedf(times.size()*1.e6/(last-initial),.1)," median / P95 / max ms ",times[120]," / ",times[228]," / ",times[-1])
		if travel<2.:quit(1);return
		await RenderingServer.frame_post_draw
		root.get_texture().get_image().save_png(output+sample[0]+".png")
	game.climate.set_process(false)
	game.set_physics_process(false)
	for kind in ["AudioStreamPlayer","AudioStreamPlayer3D"]:
		for player in game.find_children("*",kind,true,false):player.stop()
	await create_timer(.32).timeout
	game.queue_free()
	await create_timer(.32).timeout
	quit()
