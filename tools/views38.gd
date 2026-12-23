extends SceneTree
## Reproducible outdoor frames. Positions use the Blender survey, heights
## above local grade. Tests render through the game's material and LOD code.
const SHOTS={
	"west":[-284.,1.66,239.,-308.,3.95,246.,52,1,15.6],
	"westnear":[-296.,1.59,249.,-308.,3.78,246.,59,1,14.2],
	"westlot":[-271.,36.,275.,-310.,.5,244.,58,1,13.55],
	"westfront":[-289.,1.64,246.8,-307.5,4.47,246.7,48,1,15.1],
	"lotwide":[-251.,33.,272.,-290.,.5,248.,56,1,15.15],
	"car":[-275.,1.56,243.6,-282.,1.36,234.,63,1,13.3],
	"sign":[-296.,1.8,243.5,-307.,6.35,248.,50,1,16.4],
	"south":[-343.,1.68,289.,-343.,4.,265.,55,1,11.45],
	"north":[-469.,1.62,670.,-464.3,4.4,692.,53,1,9.1],
	"northnear":[-462.,1.55,680.,-464.1,3.66,692.,62,1,15.55],
	"northfront":[-467.3,1.77,673.7,-464.95,4.29,688.4,51,1,9.45],
	"entry":[-468.7,1.6,683.2,-464.64,1.65,692.,65,1,11.55],
	"east":[-490.,1.72,713.,-472.,3.73,710.,60,1,8.7],
	"hongair":[-491.,29.,672.,-461.,0.,705.,54,2,13.6],
	"evening":[-289.,1.65,250.,-309.,4.,244.,56,1,19.6],
	"nightrain":[-470.,1.68,679.,-463.,3.52,692.,59,1,20.3,1],
	"lotrain":[-285.,1.5,236.,-307.,2.8,248.,56,1,12.3,1],
	"winter":[-474.,1.6,675.,-462.,3.6,694.,54,3,12.28,2],
	"sunrise":[-227.,1.56,1103.,-230.,2.,1056.,57,0,6.35],
	"court":[-250.,1.85,990.,-235.,3.,1064.,63,1,10.25],
	"trees":[-539.,2.,987.,-536.,2.,932.,65,1,13.25],
	"brick":[-230.,1.37,1081.,-224.5,.61,1094.2,57,1,13.15],
	"lane":[-560.,1.9,904.,-535.,2.7,927.,59,2,15.8],
	"dusk":[-222.1,1.59,1133.09,-222.86,1.65,1106.62,53,1,17.8],
	"hall":[170.,2.,224.,98.,11.,224.,59,1,15.7],
	"lake":[94.,1.88,568.,79.,1.,569.,58,1,17.55],
	"gate":[1.,3.,64.,0.,5.,-58.,63,1,9.8],
	"gatepath":[19.,1.76,63.,14.,3.,10.,59,1,9.8],
	"snow":[-228.,1.65,1066.,-225.,1.7,1095.89,57,3,14.2,2],
	"wet":[-520.,2.,925.,-533.,1.,940.,62,1,14.8,1],
	"garden":[-523.,2.8,940.,-519.08,.06,936.38,62,1,10.5],
	"night":[161.,1.9,237.,117.,7.,223.,56,1,19.95],
	"window":[-604.,12.59,673.6,-601.,14.79,681.,62,1,11.6],
	"rooms":[-604.,12.59,673.6,-601.,14.79,681.,62,1,20.6],
	"drain":[23.45,1.45,80.,23.5,.08,73.,60,1,9.65],
	"dingxin":[-133.5,2.6,176.,-133.5,.2,188.,63,1,12.45],
	"jingxin":[128.2,4.4,794.,132.,.1,798.,61,1,13.2],
	"steps":[-327.,1.2,594.,-325.46,.08,598.28,64,1,15.75],
	"bank":[-420.3,1.75,864.,-407.,.26,861.5,59,1,10.],
	"mynorth":[-1106.5,2.75,975.4,-1099.,.095,970.6,59,1,12.],
	"mysouth":[-1121.5,1.58,1132.3,-1114.,.08,1127.4,64,1,14.2],
	"beiyuan":[-390.,3.7,443.,-385.,.07,438.6,59,1,10.],
	"middle":[-503.,6.9,1262.,-498.,.06,1267.,66,1,10.2],
	"stadium":[-142.,5.6,980.,-137.,.05,984.5,62,1,12.65],
	"ring":[201.,4.1,1140.,203.7,.06,1145.5,63,1,13.6],
	"junction":[-1023.,6.,738.,-1019.,.1,744.,64,1,15.5],
	"myturn":[-1339.,6.3,1203.,-1333.77,.1,1198.15,62,1,12.5],
	"oldgap":[-991.,1.37,604.,-989.44,.05,606.62,57,1,15.3],
	"kerb":[-899.94,.50,507.,-899.46,.07,506.,56,1,9.5],
	"wetbank":[-420.3,.96,864.,-407.,.26,861.5,59,1,13.4,1],
	"wetlot":[-275.,.88,243.6,-282.,1.49,234.,65,1,17.6,1],
	"treedawn":[-539.,2.,987.,-536.,2.,932.,65,1,5.8],
}
var game
var out:String
var frames:=8

func _initialize():
	run.call_deferred()

func shoot(label:String,v:Array):
	var sky=game.climate
	sky.season=v[7]
	sky.weather=v[9] if v.size()>9 else 0
	sky.hour=v[8]
	var at:=Vector3(v[0],0.,-v[2])
	var aim:=Vector3(v[3],0.,-v[5])
	game.cam.position=at+Vector3.UP*(v[1]+game.town.rise(at))
	game.cam.look_at(aim+Vector3.UP*(v[4]+game.town.rise(aim)))
	game.cam.fov=v[6]
	game.cam.reset_physics_interpolation()
	sky.apply(0.,true)
	game.photo._stream()
	for i in 6:await process_frame
	var times:=[]
	var gpu:=[]
	var cpu:=[]
	for i in frames:
		var start:=Time.get_ticks_usec()
		await RenderingServer.frame_post_draw
		if i>0:
			times.append((Time.get_ticks_usec()-start)*.001)
			gpu.append(RenderingServer.viewport_get_measured_render_time_gpu(root.get_viewport_rid()))
			cpu.append(RenderingServer.viewport_get_measured_render_time_cpu(root.get_viewport_rid()))
	times.sort()
	gpu.sort()
	cpu.sort()
	var img:=root.get_texture().get_image()
	if img.save_jpg(out.path_join(label+".jpg"),.97)!=OK:
		quit(1)
		return
	img.resize(416,234,Image.INTERPOLATE_LANCZOS)
	img.save_jpg(out.path_join(label+"-small.jpg"),.93)
	print("FRAME ",label," ms ",snappedf(times[times.size()/2],.01)," draws ",
		RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME),
		" triangles ",RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_PRIMITIVES_IN_FRAME),
		" cpu ",snappedf(cpu[cpu.size()/2],.01)," gpu ",snappedf(gpu[gpu.size()/2],.01))

func run():
	var args:=OS.get_cmdline_user_args()
	if not args.has("--check") or args.size()<2 or DisplayServer.get_name()=="headless":
		quit(2)
		return
	var views:=SHOTS.duplicate()
	var labels:=[]
	for opt in args:
		if opt=="--check":continue
		if opt.begins_with("--frames="):frames=clampi(int(opt.split("=")[1]),4,180)
		elif opt.ends_with(".json"):views.merge(JSON.parse_string(FileAccess.get_file_as_string(opt)),true)
		elif out=="":out=opt
		else:labels.append(opt)
	if labels.is_empty():labels=views.keys()
	if out=="" or DirAccess.make_dir_recursive_absolute(out)!=OK or labels.any(func(x):return not views.has(x)):
		push_error("Check output path and shot names")
		quit(2)
		return
	game=load("res://campus.tscn").instantiate()
	root.add_child(game)
	for i in 240:
		await process_frame
		if game.ready_to_play:break
	if not game.ready_to_play:
		quit(1)
		return
	game.photo.enter()
	game.photo.set_process_input(false)
	game.set_process_unhandled_input(false)
	game.photo.hide()
	game.photo.set_process(false)
	game.climate.rate=0.
	game.photo.optics.dof_blur_near_enabled=false
	game.photo.optics.dof_blur_far_enabled=false
	RenderingServer.viewport_set_measure_render_time(root.get_viewport_rid(),true)
	print("FRAME SIZE ",root.size)
	for label in labels:await shoot(label,views[label])
	game.queue_free()
	await create_timer(.32).timeout
	quit()
