extends SceneTree
# Selected visual checks, without interacting with or moving through the game.
func _initialize():run.call_deferred()
func run():
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path("res://../qa/detail"))
	var g=load("res://campus.tscn").instantiate()
	root.add_child(g)
	for i in 20:await process_frame
	if not g.ready_to_play:quit(1);return
	g.set_physics_process(false)
	var camera=g.cam
	g.hud.visible=false
	var shots=[
	["play",camera.position,camera.position-camera.basis.z,54.],
	["student",Vector3(17.04,1.5,-88.05),Vector3(15.8,1.45,-86.3),32.],
	["north",Vector3(-2.3,1.82,-21.5),Vector3(.1,1.53,-32.),43.],
	["east",Vector3(-1398.,2.,-1239.),Vector3(-1378.82,1.91,-1227.8),32.],
	["green",Vector3(56.5,1.35,-47.),Vector3(106.,1.09,-66.),58.],
	["facade",Vector3(69.,2.05,-139.),Vector3(88.,7.1,-159.),54.],
	["jingxin",Vector3(110,2.1,-805.),Vector3(116.5,5.85,-823.5),48.],
	["avenue",Vector3(22.1,1.28,-41.),Vector3(19.5,.81,-70.),56.],
	["lawn",Vector3(35.,1.13,-400.),Vector3(6.,2.,-350.),56.],
	["glazing",Vector3(94.,2.2,-150.),Vector3(88.,3.9,-158.),57.],
	["sign",Vector3(112.6,4.72,-811.4),Vector3(116.53,6.41,-823.6),18.],
	["campus",Vector3(70,1.42,-67.9),Vector3(113,2.5,-134.),52.],
	["quad",Vector3(-26.,1.47,-366.),Vector3(53.,3.8,-339.),53.],
	["brook",Vector3(-11.3,1.65,-67.9),Vector3(-21.,3.19,-80.),51.],
	["portico",Vector3(1.,1.84,-159.),Vector3(.0,6.5,-187.),45.],
	["steps",Vector3(-5.9,1.77,-169.),Vector3(1.,4.,-181.),54.],
	["lobby",Vector3(-2.6,4.9,-183.4),Vector3(.6,5.85,-191),54.],
	["rixin",Vector3(-321.12,1.85,-969.78),Vector3(-323.71,3.35,-953.48),45.],
	["library", Vector3(5.1,1.8,-257.),Vector3(0.,4.95,-239.1),53.],
	["verge",Vector3(21.92,1.17,-57.),Vector3(23.46,.32,-60.),53.],
	["bank",Vector3(15.,1.86,-754.),Vector3(93.,3.,-702.),49.],
	["rush",Vector3(24.,1.73,-772.),Vector3(91.,5.,-727.),52.],
	["cloud",Vector3(34.,1.72,-781.),Vector3(99.,5.,-728.),54.],
	["hill",Vector3(55.,1.74,-62.),Vector3(95.,2.,-49.),56.],
	["grove",Vector3(30.,2.22,-55.),Vector3(64.,2.,-30.),52.],
	["haze",Vector3(19.44,1.44,-762.),Vector3(85.,3.,-719.),49.],
	["reeds",Vector3(40.,1.56,-781.1),Vector3(109.,5.,-735.),57.],
	["sunlit",Vector3(-9.,1.83,-54.5),Vector3(52.,4.,-22.),54.],
	["alley",Vector3(30.76,2.12,-73.65),Vector3(64.,3.26,-56.),58.],
	["backlit",Vector3(-30.,1.36,-84.15),Vector3(8.,3.,-52.),56.],
	["window",Vector3(75.1,1.61,-149.),Vector3(96.,4.,-159.),61.],
	["central",Vector3(-964.97,1.85,-1091.42),Vector3(-951.35,3.35,-1082.09),45.],
	["yifu",Vector3(-907.88,1.85,-740.15),Vector3(-905.29,3.35,-756.44),45.],
	["sun",Vector3(56.5,1.92,-782.85),Vector3(132.,6.,-725.),49.],
	["dusk",Vector3(-44,1.78,-148.),Vector3(0.,5.,-116.),47.],
	["mall",Vector3(7.3,1.64,-139.),Vector3(13.,4.,-89.),51.],
	["rose",Vector3(-6.3,1.38,-62.),Vector3(-3.,12.5,-161.),41.],
	["pier",Vector3(49.,1.53,-786.),Vector3(94.,3.,-753.),49.],
	["shore",Vector3(49.,2.1,-788.),Vector3(90.,1.,-741.),54.]]
	var requested=OS.get_cmdline_user_args()
	var bench="--measure" in requested
	print("Viewport ",root.size," warmup=18, samples=",80 if bench else 8," vsync=",DisplayServer.window_get_vsync_mode())
	for a in shots:
		if requested.size()>1 and not requested.has(a[0]):continue
		g.hero.visible=a[0] in ["play","student"]
		g.hud.visible=a[0]=="play"
		camera.position=a[1]
		camera.look_at(a[2])
		camera.fov=a[3]
		g.trees.update_view(camera.position)
		g.town.meadow.follow(camera.position)
		g.extras.update_local(.04,camera.position,g.town)
		for i in 18:await process_frame
		var samples=PackedInt64Array()
		var t=Time.get_ticks_usec()
		var last=t
		var frames=80 if bench else 8
		for i in frames:
			if bench:
				g._physics_process(1./60.) if a[0]=="play" else g.extras.update_local(1./60.,camera.position,g.town)
				if a[0]!="play":
					camera.position.x+=.018
					g.trees.update_view(camera.position)
					g.town.meadow.follow(camera.position)
			await process_frame
			var now=Time.get_ticks_usec()
			samples.append(now-last)
			last=now
		samples.sort()
		var p95=snappedf(samples[ceili(.95*frames)-1]/1000.,.01)
		print(a[0]," ",snappedf(frames*1000000./(last-t),.1)," FPS, p95 ",p95," ms, ",Performance.get_monitor(Performance.RENDER_TOTAL_PRIMITIVES_IN_FRAME)," prim")
		await RenderingServer.frame_post_draw
		root.get_texture().get_image().save_png(ProjectSettings.globalize_path("res://../qa/detail/"+a[0]+".png"))
	g.queue_free()
	await create_timer(.4).timeout
	quit()
