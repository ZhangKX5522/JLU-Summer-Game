extends SceneTree
## Exercise the real loading cover, pause and both directions. Always start
## with -- --check --menu-test so no player settings or progress are written.
const Doors=preload("res://interiors/doors.gd")
var app
var failures:=0
var folder:=ProjectSettings.globalize_path("res://../qa/v30/visits/")
var peak:=0.
var vram:=0.

func _initialize():
	run.call_deferred()

func expect(ok:bool,reason:String):
	if ok:return
	failures+=1
	push_error(reason)

func sample():
	peak=maxf(peak,OS.get_static_memory_usage()/1048576.)
	vram=maxf(vram,RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_VIDEO_MEM_USED)/1048576.)

func ready_for(indoor:bool):
	for tick in 1800:
		await process_frame
		sample()
		if app.playing and not app.busy and is_instance_valid(app.room)==indoor:return
	push_error("Timeout at "+app.menu.page)
	quit(1)

func press(k:Key,shift:=false):
	var input:=InputEventKey.new()
	input.shift_pressed=shift
	input.physical_keycode=k
	input.pressed=true
	root.push_input(input,true)
	input.pressed=false
	root.push_input(input,true)

func snap(name:String):
	for i in 3:await RenderingServer.frame_post_draw
	var img:=root.get_texture().get_image()
	expect(img.save_jpg(folder+name+".jpg",.95)==OK,"Cannot save "+name)

func run():
	var args:=OS.get_cmdline_user_args()
	if not args.has("--check") or not args.has("--menu-test"):
		quit(2)
		return
	DirAccess.make_dir_recursive_absolute(folder)
	app=load("res://arrival.tscn").instantiate()
	root.add_child(app)
	app._activate("start")
	await ready_for(false)
	var start_buses:=AudioServer.bus_count
	var step:=0
	var ids:=args.slice(2)
	if ids.is_empty():
		for site in Doors.SITES.values():ids.append(site[0])
	for id in ids:
		var title:=""
		for key in Doors.SITES:
			if Doors.SITES[key][0]==id:title=key
		if title.is_empty():
			push_error("Unknown room "+id)
			quit(2)
			return
		var g=app.game
		if step==0:
			g.street.intro_bike.visual.position.x+=.12
			g.street.intro_bike.active(true)
			g.photo.timeline.add(g.photo.snapshot())
			g.photo.timeline.add(g.photo.snapshot())
		var bike:Transform3D=g.street.intro_bike.visual.transform
		var atlas=g.atlas
		press(KEY_M)
		press(KEY_TAB,true)
		expect(atlas.visible and atlas.places.size()==10,"Door list")
		for item in atlas.places:
			press(KEY_DOWN)
			if atlas.NAMES[item][0]==title:break
		expect(atlas.pick>=0 and atlas.NAMES[atlas.pick][0]==title,"Door selection")
		if step==0:await snap("atlas")
		press(KEY_ENTER)
		var climate=g.climate
		climate.rate=0.
		climate.hour=9.25+step
		climate.season=3 if step%2==0 else 1
		climate.weather=2 if step%2==0 else 1
		climate.apply(0.,true)
		for tick in 20:await physics_frame
		await snap(id+"-door")
		expect(g.doorway==title,"No prompt "+title)
		var pos:Vector3=g.avatar.position
		var yaw:float=g.yaw
		var climate_state=[climate.season,climate.weather,climate.hour]
		var before:WeakRef=weakref(g)
		var started:=Time.get_ticks_msec()
		press(KEY_F if step%2 else KEY_E)
		await ready_for(true)
		print(id," enter ",Time.get_ticks_msec()-started," ms, static MiB=",OS.get_static_memory_usage()>>20,
				" video MiB=",RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_VIDEO_MEM_USED)>>20,
				" nodes=",get_node_count()," buses=",AudioServer.bus_count)
		expect(not before.get_ref() and not app.game,"Campus still alive")
		expect(app.room.at_door(),"Exit missing")
		expect([app.visit.season,app.visit.weather,app.visit.hour]==climate_state,"Interior weather mismatch")
		await snap(id+"-room")
		if step==0:
			press(KEY_H)
			expect(not app.room.hud.visible,"Hide room title")
			press(KEY_B)
			expect(app.room.score.stream_paused,"Mute score")
			press(KEY_ESCAPE)
			expect(paused,"Pause failed")
			press(KEY_ESCAPE)
			await ready_for(true)
		var last:WeakRef=weakref(app.room)
		started=Time.get_ticks_msec()
		press(KEY_M if step%2 else KEY_F)
		await ready_for(false)
		var returned=app.game
		expect(not last.get_ref() and not app.room,"Room still alive")
		expect(returned.street.intro_bike.body.transform.is_equal_approx(bike),"Parked bike moved")
		expect(returned.photo.timeline.keys.size()==2,"Lost timeline")
		if step==0:
			expect(not returned.hud.visible,"Lost HUD setting")
			expect(not returned.audio.music_enabled and returned.audio.strings.volume_db< -70.,"Unexpected music")
			press(KEY_B)
			press(KEY_H)
		expect(returned.avatar.position.distance_to(pos)<.05 and absf(returned.yaw-yaw)<.001,"Bad return")
		expect([returned.climate.season,returned.climate.weather,returned.climate.hour]==climate_state,"Outdoor weather mismatch")
		expect(AudioServer.bus_count==start_buses,"Leaked audio bus")
		print(id," return ",Time.get_ticks_msec()-started," ms, static MiB=",OS.get_static_memory_usage()>>20,
				" video MiB=",RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_VIDEO_MEM_USED)>>20,
				" nodes=",get_node_count()," buses=",AudioServer.bus_count," state ",climate_state)
		step+=1
	print("Visits ",step," peak static MiB ",peak," peak video MiB ",vram," failures ",failures)
	app.queue_free()
	for i in 8:await process_frame
	quit(int(failures!=0))
