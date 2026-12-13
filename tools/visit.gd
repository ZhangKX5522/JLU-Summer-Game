extends SceneTree
var g
func _initialize(): run.call_deferred()
func run():
	g=load("res://campus.tscn").instantiate()
	root.add_child(g)
	while not g.ready_to_play:await process_frame
	var n=90 if "--bench" in OS.get_cmdline_user_args() else 12
	var tour=[
	[15.8,-86.3,.133,-.071,"hall"],
	[16.2,-75.4,.135,-.071,"gate"],
	[0.,-16.,0.,-.055,"stone"],
	[49.3,-787.6,-2.14,-.139,"pier"],
	[54.24,-785.83,-2.71,-.153,"water"],
	[-5.,-733.,-1.34,-.117,"lake"],
	[105.,-800.,-.41,-.054,"jx"],
	[-1118.,-1048.,1.06,-.093,"plaza"],
	[-1097.,-1043.,.97,-.064,"fountain"],
	[-1396.,-1238.,-2.14,-.079,"east"],
	[-823.,-786.,1.36,-.1,"road"],
	[-296.,-720.,1.6,-.13,"field"],
	[-985.,-1042.,-1.08,-.076,"lib"]]
	for i in tour.size():
		var a=tour[i]
		g.avatar.position=Vector3(a[0],0,a[1])
		g.avatar.position.y=g.town.level(g.avatar.position)
		g.focus=g.avatar.position
		g.heading=a[2]
		g.yaw=a[2]
		g.pitch=a[3]
		for j in 16:await process_frame
		var start=Time.get_ticks_usec()
		for j in n:await process_frame
		var time=(Time.get_ticks_usec()-start)*.000001
		print(a[4]," fps ",snappedf(n/time,.1)," tris ",Performance.get_monitor(Performance.RENDER_TOTAL_PRIMITIVES_IN_FRAME)," calls ",Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME))
		await RenderingServer.frame_post_draw
		root.get_texture().get_image().save_png(ProjectSettings.globalize_path("res://../qa/"+a[4]+".png"))
	g.queue_free()
	await create_timer(.45).timeout
	quit()
