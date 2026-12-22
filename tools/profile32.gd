extends SceneTree
## Live, uncapped paired run with the real title loader and movement keys.
## godot --path game --resolution 1920x1080 --disable-vsync --audio-driver Dummy \
##   -s "$PWD/tools/profile32.gd" -- --check --menu-test
const SIZE=Vector2i(1920,1080)
const ORIGIN=Vector2(-84.,902.)
const METRES=27.
const WARMUP=90
const MODES=["start","after_sun","after_sun","start"]
var app
var samples:={"start":[],"after_sun":[]}

func _initialize():
	var flags:=OS.get_cmdline_user_args()
	if not "--check" in flags or not "--menu-test" in flags or DisplayServer.get_name()=="headless":
		quit(2)
		return
	run.call_deferred()

func key(code:Key,down:bool):
	var e:=InputEventKey.new()
	e.keycode=code
	e.physical_keycode=code
	e.pressed=down
	Input.parse_input_event(e)
	Input.flush_buffered_events()

func p95(values:Array)->float:
	values.sort()
	return values[ceili(values.size()*.95)-1]

func measure(mode:String)->bool:
	app._activate(mode)
	for frame in 1600:
		await process_frame
		if app.playing and not app.busy:break
	if app.busy or not app.playing or (app.session!=null)!=(mode=="after_sun"):return false
	var g=app.game
	if g.travel_to(ORIGIN,-PI*.5)<0.:return false
	g.climate.season=1
	g.climate.weather=0
	g.climate.rate=.1
	g.climate.hour=18.
	g.climate.apply(0.,true)
	for i in WARMUP:await RenderingServer.frame_post_draw
	if app.session:
		app.session.d.minute=1080.
		app.session.sync_clock()
	else:g.climate.hour=18.
	var start:Vector3=g.avatar.position
	print("Mode ",mode," warmup=",WARMUP," frame=",root.get_texture().get_size(),
			" scale=",root.scaling_3d_scale," from=",start," hour=",g.climate.hour,
			" weather=",g.climate.weather," HUD=",g.hud.visible)
	if Vector2i(root.get_texture().get_size())!=SIZE or root.scaling_3d_scale!=1.:return false
	key(KEY_W,true)
	key(KEY_SHIFT,true)
	var intervals:Array[float]=[]
	var last:=Time.get_ticks_usec()
	var begin:=last
	while g.avatar.position.x-start.x<METRES and last-begin<12000000:
		await RenderingServer.frame_post_draw
		var now:=Time.get_ticks_usec()
		intervals.append((now-last)*.001)
		last=now
	key(KEY_W,false)
	key(KEY_SHIFT,false)
	var finish:Vector3=g.avatar.position
	var n:=intervals.size()
	var distance:=finish.distance_to(start)
	var tail:=p95(intervals)
	print("  to=",finish," distance=%.2f m n=%d time=%.3f s fps=%.2f median=%.3f p95=%.3f max=%.3f ms"%
			[distance,n,(last-begin)*.000001,n*1.e6/(last-begin),intervals[n/2],tail,intervals[-1]])
	if n<100 or distance<METRES or absf(finish.z-start.z)>.5:return false
	samples[mode].append_array(intervals)
	app._title()
	while app.busy:await process_frame
	for i in 12:await process_frame
	return true

func run():
	app=load("res://arrival.tscn").instantiate()
	root.add_child(app)
	for frame in 8:await RenderingServer.frame_post_draw
	print("Platform ",OS.get_name()," ",OS.get_version()," ",OS.get_processor_name(),
			" GPU ",RenderingServer.get_video_adapter_name()," Godot ",Engine.get_version_info().string)
	print("Window=",DisplayServer.window_get_size()," viewport=",root.size," render=",root.get_texture().get_size(),
			" vsync=",DisplayServer.window_get_vsync_mode()," max_fps=",Engine.max_fps,
			" audio=",AudioServer.get_driver_name())
	if root.size!=SIZE or DisplayServer.window_get_size()!=SIZE or DisplayServer.window_get_vsync_mode()!=DisplayServer.VSYNC_DISABLED:
		push_error("Expected 1920x1080 window, 1:1 viewport and vsync disabled.")
		quit(2)
		return
	print("18:00 summer clear, Hupan south road W+Shift, real movement. Intervals between frame_post_draw callbacks, not hardware GPU timings.")
	for mode in MODES:
		if not await measure(mode):
			push_error("Incomplete run: "+mode)
			quit(1)
			return
	var roam:=p95(samples.start)
	var campaign:=p95(samples.after_sun)
	print("ABBA pooled nearest-rank p95: roam %.3f ms (n=%d), after %.3f ms (n=%d), change %+.2f%%"%
			[roam,samples.start.size(),campaign,samples.after_sun.size(),100.*(campaign/roam-1.)])
	print("One route, local ambient traffic, HUD, no active chase or door loads. Subject to compositor and system load.")
	app.queue_free()
	await create_timer(.3).timeout
	quit()
