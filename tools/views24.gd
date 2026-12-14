extends SceneTree
## Render a repeatable inspection set through the actual game camera and streamer.
const SHOTS=[
	["facade", -359.,2.2,857., -336.,9.5,867.,62,1,16.25],
	["avenue", -216.,3.2,829., -370.,4.,861.,53,1,8.75],
	["bridge", -430.,65.,851., -320.,6.,886.,66,2,9.8],
	["terrace", -299.,1.7,741., -266.,5.,704.,53,1,10.15],
	["badge", -364.,1.7,723., -383.,4.4,727.,55,1,11.75],
	["sunset", -338.,2.3,844., -333.,11.,868.,68,2,16.3],
	["approach", -675.,1.7,856., -632.,15.,860.,57,1,9.75],
	["rixin", -336.41,1.77,848.32, -333.13,11.,868.41,75,1,9.8],
	["across", -385.,13.,854., -287.,12.,888.,61,2,8.15],
	["dining", -239.,2.,830., -235.,8.,849.,74,1,12.25],
	["axis", -343.,48.,849., -594.,4.,900.,62,1,10.15],
	["gym", -462.,2.1,881., -445.,14.,947.,59,0,9.75],
	["law", -676.,2.4,916., -578.,10.,900.,74,2,15.25],
	["lv", -675.102,1.72,864.401, -637.332,18.,859.772,66,1,8.75],
	["bank", -415.8,1.8,813.2, -408.7,3.8,822.4,58,1,10.],
	["dorm", -472.,5.,809., -496.,6.,686.,62,1,10.25],
	["pitch", -328.,120.,693., -325.,0.,716.,84,1,14.],
	["gate", -269.,1.8,612., -308.,1.,680.,60,1,9.5],
	["shield", -344.,1.9,724., -389.,4.,731.,58,1,14.15],
	["steps", -331.,1.8,754., -264.,7.,716.,58,2,16.],
	["winter", -359.,2.8,844., -328.,12.,870.,67,3,15.25],
	["hupan", -89.,2.,917., -94.,6.,891.,73,1,9.5],
	["junction", -435.,278.,877., -434.,0.,848.,64,1,10.],
]
func _initialize():
	run.call_deferred()

func run():
	var args=OS.get_cmdline_user_args()
	var out=args[0]
	DirAccess.make_dir_recursive_absolute(out)
	var game=load("res://campus.tscn").instantiate()
	root.add_child(game)
	for i in 120:
		await process_frame
		if game.ready_to_play:break
	game.photo.enter()
	game.photo.hide()
	game.photo.set_process(false)
	game.climate.rate=0.
	for shot in SHOTS:
		if args.size()>1 and not args.has(shot[0]):continue
		game.climate.season=shot[8]
		game.climate.weather=0
		game.climate.hour=shot[9]
		game.climate.settle_shutter()
		game.cam.position=Vector3(shot[1],shot[2],-shot[3])
		game.cam.look_at(Vector3(shot[4],shot[5],-shot[6]))
		game.cam.fov=shot[7]
		game.photo._stream()
		for i in 9:await process_frame
		await RenderingServer.frame_post_draw
		var result=root.get_texture().get_image().save_jpg(out+"/"+shot[0]+".jpg",.96)
		if result!=OK:
			quit(1)
			return
		print("Saved ",shot[0])
	game.queue_free()
	await create_timer(.32).timeout
	quit()
