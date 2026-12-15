extends SceneTree
## GPU checks for the drone, old follow camera and return wind only.
## Run with --disable-render-loop --fixed-fps 60 --script ... -- --check 1
var g
var f
var vp:=SubViewport.new()
var folder:String
var dt:=1./60.

func _initialize():
	run.call_deferred()

func frame():
	await process_frame
	RenderingServer.force_draw(false,dt)

func shoot(label:String):
	g.photo._stream()
	for i in 5:await frame()
	var img:=vp.get_texture().get_image()
	var err:=img.save_jpg(folder+label+".jpg",.964)
	if err!=OK:
		push_error("capture "+label)
		quit(1)
	print(label,"  speed=",snappedf(f.ground_speed,.1),"  ",g.cam.position,"  tilt=",snappedf(rad_to_deg(g.cam.rotation.x),.1),"  clearance=",snappedf(g.cam.position.y-g.clearance.floor_y(g,g.cam.position),.01))

func air(p:Vector3,azimuth:float,tilt:float,lens:=48.):
	if not f.active:f.toggle(g)
	f.stop()
	f.roll=0.
	f.yaw=deg_to_rad(azimuth)
	f.pitch=deg_to_rad(tilt)
	f.fov=lens
	f.to_yaw=f.yaw
	f.to_pitch=f.pitch
	f.to_fov=lens
	f._turn_speed=0.
	f.help_time=0.
	g.cam.position=p
	f.step(g,dt,Vector3.ZERO,false,false)

func weather(season:int,hour:float,sky:=0):
	g.climate.season=season
	g.climate.weather=sky
	g.climate.hour=hour
	g.climate.rate=0.
	g.climate.apply(0.,true)

func travel(stick:Vector3,ticks:int,fast:=false,brake:=false):
	for i in ticks:
		f.step(g,dt,stick,fast,brake)
		if g.cam.position.y<g.clearance.floor_y(g,g.cam.position)+.339:
			push_error("below ground")
			quit(1)
			return

func run():
	var args=OS.get_cmdline_user_args()
	var round_id=int(args[1])
	folder=ProjectSettings.globalize_path("res://../qa/v28/%02d/"%round_id)
	DirAccess.make_dir_recursive_absolute(folder)
	vp.size=Vector2i(1920,1080)
	vp.render_target_update_mode=SubViewport.UPDATE_ALWAYS
	vp.own_world_3d=true
	vp.msaa_3d=1
	vp.screen_space_aa=1
	root.add_child(vp)
	g=load("res://campus.tscn").instantiate()
	vp.add_child(g)
	for startup in 180:
		if g.get("ready_to_play"):break
		await frame()
	if not g.get("ready_to_play"):
		quit(1)
		return
	g.set_physics_process(false)
	f=g.flight
	g.clock=25.
	weather(1,17.5)
	g.hud.show()
	match round_id:
		1:
			await shoot("walk")
			f.toggle(g)
			await shoot("launch")
			travel(Vector3.UP,108)
			await shoot("lift")
		2:
			g.pitch=.36
			g.zoom=1.60
			for i in 75:g.follow(dt)
			await shoot("low")
			g.yaw=PI
			for i in 35:g.follow(dt)
			await shoot("reverse")
			g.travel_to(Vector2(61,643),-.3)
			g.pitch=.36
			for i in 40:g.follow(dt)
			await shoot("bridge")
		3:
			weather(0,6.4)
			air(Vector3(20.,29.,-87.),11.,1.,46.)
			f._target(g)
			print("POI ",f.anchor)
			await shoot("lock")
			travel(Vector3.RIGHT,228)
			await shoot("orbit")
			travel(Vector3.RIGHT,182)
			await shoot("arc")
		4:
			weather(2,15.87)
			air(Vector3(-365.,7.,-708.),-10.4,1.5,51.)
			travel(Vector3.DOWN,46)
			f.cruising=true
			f._cruise_speed=16.
			travel(Vector3.ZERO,140)
			await shoot("track")
			f.aim(Vector2(315,118),1.)
			travel(Vector3.ZERO,32)
			await shoot("pan")
			travel(Vector3.ZERO,40,false,true)
			await shoot("hover")
		5:
			weather(1,17.95)
			g.zoom=1.60
			g.travel_to(Vector2(61,643),-.3)
			g.pitch=.36
			for i in 50:g.follow(dt)
			await shoot("bridgefix")
			air(Vector3(74,3,-700),324,3,46.)
			travel(Vector3.DOWN,100)
			await shoot("glide")
			weather(3,15.37,2)
			await shoot("frozen")
			air(Vector3(59.55,2,-636.93),-15,0.,52.)
			travel(Vector3.DOWN,100)
			await shoot("icefall")
		6:
			air(Vector3(15.,35.,10.),180.,-12.,49.)
			travel(Vector3.FORWARD,80,true)
			await shoot("wind")
			travel(Vector3.FORWARD,150,true)
			await shoot("guide")
			f.aim(Vector2(1240,0.),1.)
			travel(Vector3.ZERO,100)
			await shoot("return")
			travel(Vector3.FORWARD,156,true)
			await shoot("clear")
		7:
			air(Vector3(15,35,10),180.,-12.,49.)
			travel(Vector3.FORWARD,240,true)
			await shoot("out")
			f.aim(Vector2(1240.,0.),1.)
			travel(Vector3.ZERO,100)
			await shoot("back")
			g.atlas.show_chart()
			g.atlas.choose(5)
			await shoot("pin")
			g.atlas.spot=Vector2(73.,709.)
			g.atlas.confirm()
			await shoot("lakemap")
			g.travel_to(Vector2(0,200),0.)
			await shoot("roof")
		8:
			weather(2,15.57)
			air(Vector3(-98.,90.,-355.),-27.,-21.,49.)
			await shoot("high")
			travel(Vector3.UP,215,true)
			await shoot("limit")
			g.hud.hide()
			await shoot("open")
			g.photo.enter()
			await shoot("studio")
			g.photo.leave()
			f.toggle(g)
			await shoot("pilot")
		9:
			weather(2,15.57)
			air(Vector3(-98.,119.94,-355.),-27.,-21.,49.)
			await shoot("rim")
			weather(1,14.15)
			air(Vector3(5.,62.,-332.),179.,-18.,40.)
			await shoot("sky")
			weather(3,16.59,2)
			air(Vector3(-1120.,37.,-1050.),257.,-11.,41.)
			await shoot("winter")
			var menu=load("res://ui/foyer.gd").new()
			menu.prefs=load("res://ui/preferences.gd").new()
			var layer:=CanvasLayer.new()
			layer.layer=95
			vp.add_child(layer)
			layer.add_child(menu)
			menu.intro=1.
			menu.menu_opacity=1.
			menu.page="keys"
			menu.focus=14
			await shoot("bindings")
		10:
			weather(2,15.87)
			air(Vector3(-365.,7.,-708.),-10.4,1.5,51.)
			travel(Vector3.DOWN,46)
			var button:=InputEventMouseButton.new()
			button.pressed=true
			button.button_index=MOUSE_BUTTON_MIDDLE
			g._unhandled_input(button)
			travel(Vector3.ZERO,183)
			await shoot("flight")
			button.button_index=MOUSE_BUTTON_WHEEL_UP
			for step in 3:g._unhandled_input(button)
			travel(Vector3.ZERO,29)
			await shoot("zoom")
			f.toggle(g)
			g.zoom=1.6
			g.pitch=.36
			for i in 80:g.follow(dt)
			await shoot("tilt")
			g.travel_to(Vector2(61,643),-.3)
			g.pitch=.36
			for i in 50:g.follow(dt)
			await shoot("deck")
			weather(0,6.4)
			air(Vector3(-45.,19.,-89.),-23.61,5.8,49.)
			button.button_index=MOUSE_BUTTON_RIGHT
			g._unhandled_input(button)
			f.poll(g,dt)
			print("POI ",f.anchor)
			await shoot("cinema")
			var record:=args.has("--record")
			if record:DirAccess.make_dir_recursive_absolute(folder+"reel")
			var start:=Time.get_ticks_msec()
			for i in 600:
				var lift:=smoothstep(24.,80.,i)*(1.-smoothstep(130.,220.,i))
				var stick:=Vector3(1.,lift,0.) if i<553 else Vector3.ZERO
				f.step(g,dt,stick,false,i>=553)
				if record:
					g.photo._stream()
					g.extras.update_local(dt,g.cam.position,g.town)
					await frame()
					vp.get_texture().get_image().save_jpg(folder+"reel/%04d.jpg"%i,.956)
				elif i in [135,285,417]:await shoot("pass%d"%i)
			print("Track duration ",Time.get_ticks_msec()-start," ms")
			await shoot("orbitend")
	# The fixed frame clock runs faster than the audio server on shutdown.
	g.climate.set_process(false)
	for kind in ["AudioStreamPlayer","AudioStreamPlayer3D"]:
		for voice in g.find_children("*",kind,true,false):voice.stop()
	OS.delay_msec(230)
	vp.queue_free()
	for i in 4:await frame()
	quit()
