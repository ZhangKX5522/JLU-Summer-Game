extends SceneTree
## Render a repeatable inspection set through the actual game camera and streamer.
const SHOTS=[
	["planting",149.,1.96,625.,146.36,.9,623.1,59.,1,9.5],
	["detail",141.,1.56,719.,144.2,.3,717.,61.,1,10.1],
	["gallery",148.,2.35,729.,159.,4.,676.,67.,1,16.45],
	["lakepath",138.,2.,666.,150.,2.7,584.,62.,2,14.4],
	["cuiwalk",-728.,1.68,738.,-747.,.9,743.,59.,1,13.2],
	["eastwing",-1182.,1.7,944.,-1200.,6.,959.,60.,1,13.],
	["pitrain",145.,1.55,636.,142.,.6,649.,56.,1,16.2],
	["caferain",-92.,1.44,912.,-98.,3.1,884.,64.,1,17.3],
	["qirain",15.,1.84,592.,15.,3.,680.,51.,1,15.2],

	["parking",-651.,1.84,1175.,-593.,2.,1148.,61.,1,10.2],
	["parking2",-610.,2.,1139.,-650.,3.,1165.,60.,1,9.7],
	["laneNorth",-645.,1.9,1242.,-678.,4.,1058.,58.,1,11.1],
	["roadtop",-678.,106.,1307.,-662.,0.,1150.,60.,1,11.35],
	["patioLow",-289.,1.7,1030.,-313.,2.,1007.,62.,1,10.],
	["sixpath",139.,1.8,999.,153.33,4.,1021.58,62.,1,11.],
	["ninepath",20.,2.,959.,22.66,4.,979.89,61.,1,11.],
	["brick",-125.,1.1,899.,-124.,0.,895.,59.,1,10.],
	["d8axis",-72.,2.,1004.,-69.86,3.,1013.61,62.,1,11.],

	["west", 153, 2.4, 601, 143, 5.2, 661, 64, 1, 9.5],
	["pits", 157, 2.9, 611, 147, 1.2, 620, 57, 1, 10.6],
	["bed",150.4,1.76,623.2,146.25,.4,623.11,50.,1,9.8],
	["shore", 143, 2.0, 717, 150, 5.0, 658, 66, 1, 15.5],
	["gate", 158, 2.0, 560, 154, 3.0, 613, 62, 1, 9.7],
	["song", 128, 2.9, 777, 187, 10, 708, 54, 2, 9.75],
	["songair", 94, 86, 790, 176, 0, 682, 58, 1, 9.7],
	["qi", 15, 2.2, 589, 14, 5.0, 665, 63, 1, 10.6],
	["ming", 119, 2.0, 562, -121, 5.0, 559, 58, 1, 10.1],
	["tq", -238, 2.1, 677, -224, 6, 737, 63, 1, 8.6],
	["stand", -334, 2.1, 711, -267, 7, 700, 43, 1, 10.5],
	["east", -397.7, 2.1, 744, -417, 5, 628, 67, 2, 15.2],
	["east2", -338, 2.0, 739, -399, 6.0, 720, 50, 1, 10.3],
	["cafe", -89, 2.0, 917, -94, 6.0, 891, 64, 1, 9.2],
	["cafew", -11, 2.45, 836, -92, 6.0, 866, 50, 1, 9.7],
	["cafeair", -53, 72, 948, -103, 0, 857, 60, 1, 11.75],
	["school", -832, 3.2, 760, -892, 8, 802, 54, 1, 11.3],
	["cui", -738, 2.2, 719, -766, 9, 760, 61, 1, 11.4],
	["lang", -851, 2.2, 732, -806, 9, 696, 59, 2, 11.35],
	["lab", -853, 2.45, 728, -897, 8, 700, 54, 1, 9.3],
	["labside", -945, 3.0, 656, -914, 9, 685, 63, 1, 11.7],
	["tang", -1124, 2.3, 929, -1162, 15, 875, 55, 1, 10.35],
	["tangair", -1081, 95, 991, -1162, 0, 886, 64, 1, 11.25],
	["tang2", -1180, 2.0, 948, -1203, 10, 965, 59, 2, 12.5],
	["kuang", -657, 2.3, 1160, -570, 7.0, 1151, 48, 1, 10.9],
	["wang", -721, 2.1, 1137, -702, 9, 1170, 63, 1, 9.8],
	["lane", -675.5, 2.2, 1069, -646, 5, 1223, 58, 1, 11.65],
	["south", -167, 125, 889, -185, 0, 1077, 59, 1, 9.7],
	["seven", -63.15, 2.1, 1010.1, -68.54, 6.0, 994.78, 64, 1, 10.35],
	["patio", -292, 20.0, 1054, -301, 0, 992, 60, 1, 11.6],
	["autumn", -222.0, 2.1, 738, -241, 6, 662, 57, 2, 15.4],
	["snow", 150, 2.1, 644, 139, 4, 723, 61, 3, 15.8],
	["rain", -1107, 2.2, 925, -1161, 10, 875, 52, 1, 16.55],
	["eve", -88, 2.1, 914, -88, 5.8, 888, 64, 1, 18.85],
	["northpark", -373.0, 2.0, 1125, -336.0, 6.0, 1074.0, 65, 1, 11.7],
	["d1", -313.85, 1.84, 968.07, -312.69, 2.7, 974.87, 67, 1, 11.4],
	["d2", -205.01, 1.84, 946.49, -203.94, 2.7, 954.42, 67, 1, 11.4],
	["d3", -298.39, 1.84, 1063.41, -296.82, 2.7, 1071.25, 67, 1, 11.4],
	["d4", -172.84, 1.84, 1043.01, -171.39, 2.7, 1050.87, 67, 1, 11.4],
	["d5", -272.45, 1.84, 1156.78, -271.59, 2.7, 1161.7, 67, 1, 11.4],
	["d6", 149.21, 1.84, 1014.72, 153.33, 2.7, 1021.58, 67, 1, 11.4],
	["d7", -65.78, 1.84, 1002.29, -68.54, 2.7, 994.78, 67, 1, 11.4],
	["d8", -70.66, 1.84, 1009.95, -69.86, 2.7, 1013.61, 67, 1, 11.4],
	["d9", 20.82, 1.84, 972.11, 22.66, 2.7, 979.89, 67, 1, 11.4]
]
func _initialize():
	run.call_deferred()

func run():
	var args=OS.get_cmdline_user_args()
	if args.is_empty():
		push_error("Pass an output directory, optionally followed by shot names.")
		quit(1)
		return
	var out=args[0]
	var requested=args.slice(1)
	for shot in SHOTS:
		if requested.has(shot[0]):requested.remove_at(requested.find(shot[0]))
	if not requested.is_empty():
		push_error("Unknown or duplicate shot names %s"%[requested])
		quit(1)
		return
	DirAccess.make_dir_recursive_absolute(out)
	var game=load("res://campus.tscn").instantiate()
	root.add_child(game)
	for i in 120:
		await process_frame
		if game.ready_to_play:break
	game.photo.enter()
	# A stray mouse click while rendering must not refocus subsequent shots.
	game.photo.set_process_input(false)
	game.set_process_unhandled_input(false)
	game.photo.hide()
	game.photo.set_process(false)
	game.climate.rate=0.
	for shot in SHOTS:
		if args.size()>1 and not args.has(shot[0]):continue
		game.climate.season=shot[8]
		game.climate.weather=2 if shot[0]=="snow" else (1 if shot[0] in ["rain","qirain","pitrain","caferain"] else 0)
		game.climate.hour=shot[9]
		game.photo.optics.dof_blur_near_enabled=false
		game.photo.optics.dof_blur_far_enabled=false
		game.climate.settle_shutter()
		game.cam.position=Vector3(shot[1],shot[2],-shot[3])
		game.cam.look_at(Vector3(shot[4],shot[5],-shot[6]))
		game.cam.fov=shot[7]
		game.photo._stream()
		for i in 16:await process_frame
		await RenderingServer.frame_post_draw
		var result=root.get_texture().get_image().save_jpg(out+"/"+shot[0]+".jpg",.96)
		if result!=OK:
			quit(1)
			return
		print("Saved ",shot[0])
	game.queue_free()
	await create_timer(.32).timeout
	quit()
