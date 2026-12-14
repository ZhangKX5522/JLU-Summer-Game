extends SceneTree
## Inspection camera only. Map X increases west, map Y south.
## Launch with -- --check /absolute/output/folder width [shot ...]
const SHOTS=[
	["campus",-571.,675.,1580.],
	["qiushi",-777.,905.,294.],
	["beiyuan",-232.,401.,232.],
	["plaza",-188.,237.,505.],
	["yifu",-721.,664.,242.],
]
func _initialize():
	run.call_deferred()

func run():
	var args=OS.get_cmdline_user_args()
	if args.size()<3 or args[0]!="--check":
		quit(2)
		return
	var width=int(args[2])
	var viewport=SubViewport.new()
	viewport.size=Vector2i(width,width*3/4)
	viewport.render_target_update_mode=SubViewport.UPDATE_ALWAYS
	viewport.own_world_3d=true
	viewport.screen_space_aa=Viewport.SCREEN_SPACE_AA_FXAA
	root.add_child(viewport)
	var game=load("res://campus.tscn").instantiate()
	viewport.add_child(game)
	for i in 120:
		await process_frame
		if game.ready_to_play:break
	if not game.ready_to_play:
		quit(1)
		return
	game.photo.enter()
	game.photo.hide()
	game.photo.set_process(false)
	game.climate.rate=0.
	game.climate.hour=10.15
	game.climate.season=1
	game.climate.weather=0
	game.climate.settle_shutter()
	game.climate.set_process(false)
	game.town.env.fog_enabled=false
	game.town.env.volumetric_fog_enabled=false
	game.town.sun.directional_shadow_max_distance=375.
	game.town.sun.directional_shadow_mode=DirectionalLight3D.SHADOW_ORTHOGONAL
	# On a plan view every location is the same scale. Use the game's solid
	# crowns instead of distant crossed planes (invisible from directly above).
	for sector in game.trees._sectors.values():
		for item in sector.trees:item.lod_mask=2
		game.trees._rebuild(sector)
	game.trees._material.set_shader_parameter("bands",Vector4(-2.,-1.,3200.,3500.))
	game.trees._material.set_shader_parameter("wind_strength",0.)
	for child in game.town.get_children():
		if child is GeometryInstance3D:child.visibility_range_end=0.
	var camera:Camera3D=game.cam
	for shot in SHOTS:
		if args.size()>3 and not args.has(shot[0]):continue
		camera.position=Vector3(shot[1],276.,-shot[2])
		camera.look_at(Vector3(shot[1],0.,-shot[2]),Vector3.BACK)
		camera.set_orthogonal(shot[3],4.,570.)
		game.trees._material.set_shader_parameter("lod_eye",camera.position)
		for i in 4:await process_frame
		await RenderingServer.frame_post_draw
		var img=viewport.get_texture().get_image()
		var path=args[1]+"/"+shot[0]+".jpg"
		if img.save_jpg(path,.974)!=OK:
			quit(1)
			return
		print("Saved ",path)
	viewport.queue_free()
	await process_frame
	quit()
