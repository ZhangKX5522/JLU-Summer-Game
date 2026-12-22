extends Control
## The live camera leaves the player in place. A clean frame uses the same
## sky, optics and streaming cells in an independent 3D viewport.
const Keys = preload("res://ui/bindings.gd")
const CN = preload("res://ui/han.ttf")
const INK = Color("102228")
const PAPER = Color("fff7e7")
const GOLD = Color("ffcf85")
const SOFT = Color("c0d2ce")
const FAINT = Color("b6d8d627")
const GLASS = Color("0a1b21ef")
const TINT = [Color("ffb7b1"),Color("96e0c1"),GOLD,Color("bde6ff")]
const PANEL = Vector2(436,970)
const BUTTONS = {
	"folder":Rect2(205,17,78,47), "memories":Rect2(293,17,115,47),
	"auto":Rect2(264,152,144,42), "seasons":Rect2(28,593,380,57),
	"preview":Rect2(28,625,380,54),
	"grid":Rect2(28,759,112,52), "people":Rect2(150,759,112,52),
	"reset":Rect2(272,759,136,52), "shot":Rect2(28,829,380,62),
	"bookmark":Rect2(28,904,174,48), "exit":Rect2(214,904,194,48)
}
const TRACKS = [370.,456.,212.,292.,452.,612.,692.,372.,532.,690.]
const PAGE_TRACKS = [[0,1],[2,3,4,5,6,7,8],[9],[]]
const LABELS = ["时间","漫游时速","等效焦距","对焦距离","虚化强度","曝光补偿","镜头倾斜","光圈","快门速度","白平衡"]
const DAYLIGHT = ["清晨","正午","黄昏","夜晚"]
const KEY_ACTIONS = ["加入机位","替换","删除"]
const SEASONS = ["春","夏","秋","冬"]
const WEATHER = ["晴天","雨天","雪天"]
const NEAR = .3
const FAR = 650.
const WIDE = 12.
const TELE = 180.
var game
var active := false
var clean := false
var grid := false
var use_qe := false
var saving := false
var looking := false
var drag := -1
var cursor := Vector2.ZERO
var focus_at := Vector2.INF
var focus_stamp := 0.
var notice := ""
var duration := 0.
var folder := ""
var last_photo := ""
var yaw := 0.
var pitch := 0.
var roll := 0.
var focal := 20.
var depth := 12.
var blur := 0.
var optics := CameraAttributesPractical.new()
var saved := {}
var shape := StyleBoxFlat.new()

signal album_requested
signal memories_requested
signal bookmark_requested
signal media_saved(path:String,state:Dictionary)
const Stocks=preload("res://ui/studio_film.gd")
const Path=preload("res://ui/studio_path.gd")
const Sensor=preload("res://ui/studio_sensor.gd")
const Reel=preload("res://ui/studio_reel.gd")
const SHUTTERS:=[.001,.004,.008,1./60.,1./30.,.125,.25,.5,1.,2.]
const SHUTTER_LABELS:=["1/1000","1/250","1/125","1/60","1/30","1/8","1/4","1/2","1","2"]
const TABS:=["环境","镜头","胶片","延时"]
const CAMPAIGN_TABS:=["摄影委托","镜头","胶片"]
var tabs:=TABS
const QUALITY:=["原画幅","超采样","4K"]
var stocks:=Stocks.new()
var timeline:=Path.new()
var tab:=0
var quality:=0
var film:=0
var kelvin:=5600
var aperture:=5.6
var shutter:=.008
var suspended:=false:
	set(value):
		suspended=value
		if value:
			drag=-1
			looking=false
			hide()
		elif active:show()
var _cancelled:=false
var _preview:=false
var _clock:=0.
var _start:Dictionary={}
var _prior_process:=true
var _status:=""
var _progress:=0.
var last_samples:=0

func snapshot()->Dictionary:
	var p:Vector3=game.cam.position
	var c=game.climate
	return {"x":p.x,"y":p.y,"z":p.z,"yaw":yaw,"pitch":pitch,"roll":roll,
		"focal":focal,"depth":depth,"blur":blur,"aperture":aperture,"shutter":shutter,
		"ev":c.ev,"film":film,"kelvin":kelvin,"season":c.season,"weather":c.weather,"hour":c.hour,
		"people":game.hero.visible,"wetness":c.wetness,"clearing":c._clearing}

func _set_stock(index:int):
	film=clampi(index,0,Stocks.NAMES.size()-1)
	game.town.env.adjustment_color_correction=stocks.get_stock(film,kelvin) if film or kelvin!=5600 else saved.get("lut")
	queue_redraw()

func _pose(state:Dictionary):
	var p:=Vector3(state.x,state.y,state.z).clamp(Vector3(-1640,-8,-1790),Vector3(1030,260,88))
	if state.has("blend") and timeline.mode==Path.Mode.KEYS:p.y=maxf(p.y,game.town.level(p)+.14)
	game.cam.position=p
	yaw=state.yaw
	pitch=clampf(state.pitch,-1.569,1.569)
	roll=clampf(state.get("roll",0.),-30.,30.)
	focal=clampf(state.focal,WIDE,TELE)
	depth=clampf(state.depth,NEAR,FAR)
	blur=clampf(state.blur,0.,1.)
	aperture=clampf(state.get("aperture",5.6),1.2,22.)
	shutter=clampf(state.get("shutter",.008),.001,2.)
	var env=game.climate
	env.ev=clampf(state.ev,-2.,2.)
	# An old photograph can restore the camera, never a campaign's weather.
	if not game.session:
		env.season=int(state.season)
		env.weather=int(state.weather)
		env.hour=state.hour
	if state.has("blend"):
		env.weights=state.blend
		env._fall=state.rain_snow
	else:
		kelvin=clampi(state.get("kelvin",5600),3000,8500)
		_set_stock(int(state.get("film",0)))
		game.hero.visible=bool(state.get("people",false))
		game.extras.visible=game.hero.visible
		if not game.session:env.apply(0.,true)
	if not game.session:
		env.wetness=clampf(state.get("wetness",float(env.weather==1)),0.,1.)
		env._clearing=clampf(state.get("clearing",float(env.weather==1)),0.,1.)
	env.apply(0.,false)
	_lens()
	_stream()

func recall(state:Dictionary):
	if saving or _preview:return
	if not active:enter()
	if not active:return
	_pose(state)
	focus_at=Vector2.INF
	queue_redraw()

func cancel_export():
	_cancelled=true
	if _preview:_end_session()

func _ready():
	if game.session:tabs=CAMPAIGN_TABS
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter=Control.MOUSE_FILTER_IGNORE
	hide()

func enter():
	if active or game.atlas.visible or game.waiting_for_intro:return
	if game.flight.active:game.flight.hover()
	active=true
	tab=0
	suspended=false
	use_qe=true
	for action in Keys.ACTIONS:
		if action not in ["interact","alternate","brake","descend"] and Keys.code(action) in [KEY_E,KEY_Q]:
			use_qe=false
	saved={
		"pose":game.cam.transform, "angle":game.cam.fov, "lens":game.cam.attributes,
		"hud":game.hud.visible, "hero":game.hero.visible, "extras":game.extras.visible,
		"mouse":Input.mouse_mode, "ev":game.climate.ev, "lut":game.town.env.adjustment_color_correction
	}
	game.hud.hide()
	game.hero.hide()
	game.extras.hide()
	game.request=false
	if game.audio:game.audio.pause_motion(true)
	game.cam.attributes=optics
	Input.mouse_mode=Input.MOUSE_MODE_VISIBLE
	drag=-1
	clean=false
	focus_at=Vector2.INF
	duration=0.
	focus_stamp=0.
	_reset()
	show()

func leave():
	if not active or suspended or saving:return
	if _preview:_end_session()
	active=false
	hide()
	looking=false
	drag=-1
	game.town.env.adjustment_color_correction=saved.lut
	game.cam.attributes=saved.lens
	game.cam.transform=saved.pose
	game.cam.fov=saved.angle
	game.climate.ev=saved.ev
	game.hud.visible=saved.hud
	game.hero.visible=saved.hero
	game.extras.visible=saved.extras
	game.request=false
	if game.audio:game.audio.pause_motion(false)
	_stream()
	if get_window().has_focus():Input.mouse_mode=saved.mouse

func _stream():
	game.trees.update_view(game.cam.position)
	game.town.meadow.follow(game.cam.position)

func _reset():
	game.cam.transform=saved.pose
	yaw=game.cam.rotation.y
	pitch=game.cam.rotation.x
	roll=rad_to_deg(game.cam.rotation.z) if game.flight.active else 0.
	# A 36 mm horizontal gate. Camera3D uses vertical FOV (KEEP_HEIGHT).
	focal=clampf(_half_height()/tan(deg_to_rad(saved.angle)*.5),WIDE,TELE)
	depth=12.
	blur=0.
	aperture=5.6
	shutter=.008
	kelvin=5600
	_set_stock(0)
	game.climate.ev=saved.ev
	_lens()
	_stream()

func _half_height()->float:
	return 18.*size.y/maxf(size.x,1.)

func _lens():
	game.cam.rotation=Vector3(pitch,yaw,deg_to_rad(roll))
	game.cam.fov=rad_to_deg(2.*atan(_half_height()/focal))
	# Thin-lens depth of field, 0.020 mm circle of confusion. Beyond
	# hyperfocal distance, even the skyline belongs in the sharp band.
	var f:=focal*.001
	var hyper:=focal*focal/(1000.*aperture*.02)+f
	var near_focus:=hyper*depth/(hyper+depth-f)
	var far_focus:=minf(FAR*1.6,hyper*depth/maxf(.001,hyper-depth+f))
	var diameter:=focal*focal/(aperture*(depth-f)*1000.)
	optics.dof_blur_near_distance=maxf(.1,near_focus)
	optics.dof_blur_far_distance=far_focus
	optics.dof_blur_near_transition=maxf(.16,near_focus*.68)
	optics.dof_blur_far_transition=maxf(.8,far_focus*1.1)
	optics.dof_blur_amount=blur*clampf(.1+.34*sqrt(diameter/.12),.1,.84)
	optics.dof_blur_near_enabled=blur>0.
	optics.dof_blur_far_enabled=blur>0.

func _notification(what):
	if not active:return
	if what==NOTIFICATION_APPLICATION_FOCUS_OUT:
		looking=false
		drag=-1
		Input.mouse_mode=Input.MOUSE_MODE_VISIBLE
	elif what==NOTIFICATION_RESIZED and is_node_ready():
		_lens()

func _physics_process(_dt):
	if not active or suspended or saving or not focus_at.is_finite():return
	# Scene collision covers architecture, trunks and furniture. Also intersect
	# the elevation survey so a low shot can focus on a path or the lake.
	var eye:Vector3=game.cam.global_position
	var ray:Vector3=game.cam.project_ray_normal(focus_at)
	var query:=PhysicsRayQueryParameters3D.create(eye,eye+ray*FAR,7 if game.hero.visible else 3)
	var hit:Dictionary=game.get_world_3d().direct_space_state.intersect_ray(query)
	var distance:=eye.distance_to(hit.position) if not hit.is_empty() else FAR
	var t:=NEAR
	while t<distance:
		var sample:=eye+ray*t
		if sample.y<13. and sample.y<=game.town.level(sample):
			distance=t
			break
		t+=maxf(.08,t*.023)
	depth=clampf(distance*ray.dot(-game.cam.global_basis.z),NEAR,FAR)
	if blur==0.:blur=.24
	_lens()
	_message("对焦  %.1f m"%depth,1.1)
	focus_at=Vector2.INF

func _process(dt):
	if not active or suspended or saving:return
	if _preview:
		_advance_preview(dt)
		return
	duration=maxf(0.,duration-dt)
	focus_stamp=maxf(0.,focus_stamp-dt)
	if get_window().has_focus() or game.headless_test:
		# Use physical arrows, regardless of which other keys bind UI actions.
		var pan:=Vector2(float(game.key(KEY_RIGHT))-float(game.key(KEY_LEFT)),float(game.key(KEY_DOWN))-float(game.key(KEY_UP)))
		var speed:float=minf(dt,.12)*(.86 if game.key(KEY_CTRL) else 29. if Keys.held("run") else 5.6)
		var up:bool=game.key(KEY_PAGEUP) or (use_qe and game.key(KEY_E))
		var down:bool=game.key(KEY_PAGEDOWN) or (use_qe and game.key(KEY_Q))
		var motion:=Vector3(
			float(Keys.held("right"))-float(Keys.held("left")),
			float(up)-float(down),
			float(Keys.held("backward"))-float(Keys.held("forward")))
		if pan!=Vector2.ZERO:
			_turn(pan*minf(dt,.1)*580.)
		if motion!=Vector3.ZERO:
			var basis:=Basis(Vector3.UP,yaw)*Basis(Vector3.RIGHT,pitch)
			var direction:=basis*Vector3(motion.x,0,motion.z)+Vector3.UP*motion.y
			var point:Vector3=game.cam.position+direction.limit_length()*speed
			point=point.clamp(Vector3(-1640,-8,-1790),Vector3(1030,260,88))
			point.y=maxf(point.y,game.clearance.floor_y(game,point)+.2)
			game.cam.position=point
			_stream()
	queue_redraw()

func _turn(motion:Vector2):
	var scale_factor:float=.0025*game.look_speed*clampf(22./focal,.12,1.35)
	yaw-=motion.x*scale_factor
	pitch=clampf(pitch-motion.y*scale_factor,-1.569,1.569)
	_lens()

func _input(e):
	if not active or suspended:return
	get_viewport().set_input_as_handled()
	if saving or _preview:
		if e is InputEventKey and e.pressed and not e.echo and Keys.event_code(e)==KEY_ESCAPE:
			cancel_export()
		if e is InputEventMouseButton and not e.pressed and e.button_index==MOUSE_BUTTON_RIGHT:
			looking=false
			Input.mouse_mode=Input.MOUSE_MODE_VISIBLE
		return
	if e is InputEventKey and Keys.matches(e,"fullscreen"):
		if e.pressed and not e.echo:
			var win:=get_window()
			win.mode=Window.MODE_WINDOWED if win.mode==Window.MODE_FULLSCREEN else Window.MODE_FULLSCREEN
	if e is InputEventKey and e.pressed and not e.echo:
		var k:=Keys.event_code(e)
		if k==KEY_ESCAPE or Keys.matches(e,"photo"):leave()
		elif k in [KEY_ENTER,KEY_KP_ENTER]:
			if tab==3 and not e.shift_pressed:export_movie()
			else:capture(e.shift_pressed)
		elif k==KEY_TAB:
			tab=posmod(tab+(-1 if e.shift_pressed else 1),tabs.size())
			drag=-1
		elif Keys.matches(e,"hud"):
			drag=-1
			clean=not clean
		elif k==KEY_HOME:_reset()
	if e is InputEventMouseMotion:
		if looking:_turn(e.screen_relative)
		elif drag>=0:_adjust(_local(e.position).x)
	if not e is InputEventMouseButton:return
	match e.button_index:
		MOUSE_BUTTON_RIGHT:
			looking=e.pressed
			drag=-1
			if looking:
				cursor=e.position
				Input.mouse_mode=Input.MOUSE_MODE_CAPTURED
			else:
				Input.mouse_mode=Input.MOUSE_MODE_VISIBLE
				get_viewport().warp_mouse(cursor)
		MOUSE_BUTTON_LEFT:
			drag=-1
			if e.pressed and not looking:_click(e.position)
		MOUSE_BUTTON_WHEEL_UP,MOUSE_BUTTON_WHEEL_DOWN:
			if not e.pressed:return
			focal=clampf(focal*pow(1.1,e.factor*(1. if e.button_index==MOUSE_BUTTON_WHEEL_UP else -1.)),WIDE,TELE)
			_lens()

func _factor()->float:
	return minf(size.x/1920.,size.y/1080.)

func _origin()->Vector2:
	return Vector2(size.x-(PANEL.x+38.)*_factor(),(size.y-PANEL.y*_factor())*.5)

func _local(pos:Vector2)->Vector2:
	return (pos-_origin())/_factor()

func _segment(i:int,n:int,y:float)->Rect2:
	var width:=388./n
	return Rect2(28.+width*i,y,width-8.,48.)

func _hit(p:Vector2,n:int,top:float)->int:
	for i in n:
		if _segment(i,n,top).has_point(p):return i
	return -1

func _stock_rect(i:int)->Rect2:
	return Rect2(28+(i%2)*194,204+(i/2)*82,186,72)

func _click(pos:Vector2):
	var p:=_local(pos)
	var env=game.climate
	if clean or not Rect2(Vector2.ZERO,PANEL).has_point(p):
		focus_at=pos
		focus_stamp=.65
		cursor=pos
		return
	var section:=_hit(p,tabs.size(),81.)
	if section>=0:
		tab=section
		return
	if tab==0 and not game.session:
		var season:=_hit(p,4,207.)
		var weather:=_hit(p,3,269.)
		var day:=_hit(p,4,492.)
		if season>=0:env.season=season
		elif weather>=0:
			if weather==2 and env.season!=3:_message("冬季可以选择雪天")
			else:env.weather=weather
		elif day>=0:
			var dusk:float=[17.6,18.14,16.45,15.67][env.season]
			env.hour=[23.3-dusk,11.65,dusk,21.][day]
		elif BUTTONS.auto.has_point(p):env.auto_season=not env.auto_season
		elif BUTTONS.seasons.has_point(p):capture(false,true)
	elif tab==2:
		for i in Stocks.NAMES.size():
			if _stock_rect(i).has_point(p):_set_stock(i)
		var index:=_hit(p,3,556.)
		if index>=0:quality=index
	elif tab==3:
		var mode:=_hit(p,3,166.)
		var key_index:=_hit(p,Path.CAPACITY,277.)
		var edit:=_hit(p,3,338.)
		var seconds:=_hit(p,Path.DURATIONS.size(),448.)
		var size_index:=_hit(p,Path.HEIGHTS.size(),550.)
		if mode>=0:timeline.mode=mode
		elif key_index>=0 and key_index<timeline.keys.size():
			timeline.selected=key_index
			recall(timeline.keys[key_index])
		elif edit==0:
			if not timeline.add(snapshot()):_message("最多六个关键帧，可选中后替换")
		elif edit==1 and timeline.selected>=0:
			timeline.keys[timeline.selected]=snapshot()
			_message("已更新第 %d 个关键帧"%(timeline.selected+1))
		elif edit==2:timeline.erase()
		elif seconds>=0:timeline.duration_index=seconds
		elif size_index>=0:timeline.resolution_index=size_index
		elif BUTTONS.preview.has_point(p):_preview_clip()
	for i in PAGE_TRACKS[tab]:
		if game.session and tab==0:break
		if absf(p.y-TRACKS[i])<=21.:
			drag=i
			_adjust(p.x)
			return
	for id in BUTTONS:
		if not BUTTONS[id].has_point(p):continue
		match id:
			"grid":grid=not grid
			"people":
				game.hero.visible=not game.hero.visible
				game.extras.visible=game.hero.visible
			"reset":_reset()
			"shot":
				if tab==3 and not game.key(KEY_SHIFT):export_movie()
				else:capture(game.key(KEY_SHIFT))
			"folder":album_requested.emit()
			"memories":memories_requested.emit()
			"bookmark":capture(false,false,true)
			"exit":leave()
		return

func _adjust(x:float):
	if game.session and drag in [0,1]:return
	var unit:=clampf((x-28.)/380.,0.,1.)
	match drag:
		0:game.climate.hour=roundf(unit*1439.)/60.
		1:game.climate.rate=snappedf(unit*6.,.1)
		2:focal=snappedf(WIDE*pow(TELE/WIDE,unit),.1)
		3:depth=NEAR*pow(FAR/NEAR,unit)
		4:blur=snappedf(unit,.01)
		5:game.climate.ev=snappedf(unit*4.-2.,.05)
		6:roll=snappedf(unit*60.-30.,.5)
		7:
			aperture=snappedf(1.2*pow(22./1.2,unit),.1)
			if blur==0.:blur=.32
		8:shutter=SHUTTERS[roundi(unit*(SHUTTERS.size()-1))]
		9:
			var value:=3000+100*roundi(55.*unit)
			if kelvin!=value:
				kelvin=value
				_set_stock(film)
	_lens()

func _message(text:String,seconds:=2.6):
	notice=text
	duration=seconds
	queue_redraw()

func _prepare_folder()->String:
	if not folder.is_empty() and DirAccess.dir_exists_absolute(folder):return folder
	if game.session:
		var campaign:String=game.session.directory.path_join("Photos")
		if DirAccess.make_dir_recursive_absolute(campaign)!=OK:return ""
		folder=campaign
		return folder
	var pictures:=OS.get_system_dir(OS.SYSTEM_DIR_PICTURES)
	var fallback:=ProjectSettings.globalize_path("user://Photos")
	var paths:=[pictures.path_join("JLU Campus"),fallback] if pictures.is_absolute_path() else [fallback]
	if game.headless_test:paths=[ProjectSettings.globalize_path("res://../qa/v22/studio")]
	for path in paths:
		if DirAccess.make_dir_recursive_absolute(path)==OK:
			folder=path
			return folder
	return ""

func _begin_session():
	_start=snapshot()
	_prior_process=game.climate.is_processing()
	game.climate.set_process(false)
	drag=-1
	_cancelled=false
	_progress=0.
	focus_at=Vector2.INF

func _end_session():
	_pose(_start)
	game.extras.studio_time(0.)
	_start.clear()
	_preview=false
	saving=false
	game.climate.set_process(_prior_process)
	if not suspended:show()
	queue_redraw()

func _ready_to_export()->bool:
	if not active or saving or suspended or _preview:return false
	if DisplayServer.get_name()=="headless" or _prepare_folder().is_empty():
		_message("无法导出，请检查存储空间")
		return false
	# Settle the chosen season even if the shutter arrives in the same
	# input batch. Preserve the road's after-rain state in clear weather.
	var env=game.climate
	env.settle_shutter()
	_begin_session()
	saving=true
	return true

func _destination(directory:String,extension:String,suffix:String)->String:
	var stamp:=Time.get_datetime_string_from_system(false,true).replace(":","-")
	var stem:=directory.path_join("JLU Campus "+stamp+suffix)
	var path:=stem+extension
	var n:=1
	while FileAccess.file_exists(path) or FileAccess.file_exists(path+".part"):
		path=stem+" (%d)"%n+extension
		n+=1
	return path

func _write_photo(image:Image,destination:String,suffix:String)->String:
	if not image or image.is_empty():return ""
	var path:=_destination(destination,".png",suffix)
	return path if image.save_png(path)==OK else ""

func _store_image(image:Image,suffix:String)->bool:
	var path:=_write_photo(image,folder,suffix)
	var fallback:=ProjectSettings.globalize_path("user://Photos")
	if path=="" and not game.session and not game.headless_test and folder!=fallback:
		if DirAccess.make_dir_recursive_absolute(fallback)==OK:
			path=_write_photo(image,fallback,suffix)
	if path=="":return false
	last_photo=path
	folder=path.get_base_dir()
	media_saved.emit(path,snapshot())
	return true

func capture(high_resolution:=false,all_seasons:=false,bookmark:=false):
	if game.session and all_seasons:return
	if not _ready_to_export():return
	var target:=2 if high_resolution else quality
	var dim:=get_window().size if target==0 else Sensor.fit(size,2160 if target==2 else 1080)
	var shots:=4 if all_seasons else 1
	var samples:=1 if shutter<=.017 else clampi(ceili(shutter*22.),3,32)
	var sensor:=Sensor.new()
	sensor.open(self,dim,target==1,samples>1)
	if shots==1 and samples==1:hide()
	var completed:=0
	var proof:=""
	game.folio.journal.clear_notice()
	for i in shots:
		if all_seasons:
			var c=game.climate
			c.season=i
			c.weather=0 if _start.weather==2 and i!=3 else int(_start.weather)
			c.settle_shutter()
		var began:=0
		for j in samples:
			if _cancelled:break
			_status="四季连拍    %s"%SEASONS[i] if all_seasons else "曝光中    %s s"%_shutter_label()
			_progress=(i+float(j+1)/samples)/shots
			queue_redraw()
			# Spread real rendered samples over the requested shutter interval.
			# If the GPU is slower, never discard an exposure sample.
			var delay:=0.
			if j>0:
				delay=maxf(0.,shutter*j/(samples-1.)-(Time.get_ticks_msec()-began)*.001-get_process_delta_time())
			game.extras.studio_time(shutter*j/maxf(1.,samples-1.))
			await sensor.sample_frame(j,delay)
			if j==0:began=Time.get_ticks_msec()
		if _cancelled:break
		var print_image=sensor.develop()
		if not _store_image(print_image," "+SEASONS[i] if all_seasons else ""):break
		var subjects=await game.folio.expose(print_image)
		if game.trip:proof=game.trip.exposure(subjects,last_photo.get_file(),saved.pose.origin)
		completed+=1
	last_samples=sensor.count
	sensor.close()
	_end_session()
	if _cancelled:_message("已取消拍摄    已保存 %d 张"%completed)
	elif completed<shots:_message("请检查存储空间    已保存 %d 张"%completed)
	elif bookmark:bookmark_requested.emit()
	elif proof!="":_message(proof,5.)
	elif game.folio.notice()!="":_message(game.folio.notice(),5.)
	elif all_seasons:_message("四季连拍已保存    同一机位 · 4 张 PNG")
	else:_message("已保存至相册    %d × %d   PNG"%[dim.x,dim.y])

func _check_keys()->bool:
	if timeline.mode!=Path.Mode.KEYS or timeline.keys.size()>=2:return true
	_message("请先添加起点和终点两个关键帧")
	return false

func _preview_clip():
	if game.session:return
	if not _check_keys():return
	_begin_session()
	_preview=true
	_clock=0.
	_advance_preview(0.)

func _advance_preview(dt:float):
	_clock+=dt
	_progress=_clock/float(Path.DURATIONS[timeline.duration_index])
	if _progress>=1.:
		_end_session()
		return
	_pose(timeline.frame(_progress,_start))
	game.extras.studio_time(_clock)
	_status="%s预览"%Path.MODES[timeline.mode]
	queue_redraw()

func export_movie():
	if game.session:return
	if not _check_keys() or not _ready_to_export():return
	var dim:=Sensor.fit(size,Path.HEIGHTS[timeline.resolution_index])
	var fps:=Path.FPS
	var frames:int=Path.DURATIONS[timeline.duration_index]*fps
	# A one-frame shutter at 24 fps sets the upper bound on video blur.
	var samples:=1 if shutter<=.008 else (2 if shutter<=.034 else 4)
	var phase:=minf(1.,shutter*fps)
	var kind:String=Path.MODES[timeline.mode]
	var path:=_destination(folder,".avi"," "+kind)
	var reel:=Reel.new()
	var sensor:=Sensor.new()
	var result:=reel.open(path,dim,fps)
	var initial:Dictionary
	if result!=OK and not game.headless_test:
		reel.cancel()
		var fallback:=ProjectSettings.globalize_path("user://Photos")
		if fallback!=folder and DirAccess.make_dir_recursive_absolute(fallback)==OK:
			path=_destination(fallback,".avi"," "+kind)
			result=reel.open(path,dim,fps)
			if result==OK:folder=fallback
	if result==OK:
		sensor.open(self,dim,false,samples>1)
		for i in frames:
			_status="%s影片    %d / %d"%[kind,i+1,frames]
			_progress=float(i+1)/frames
			queue_redraw()
			for j in samples:
				if _cancelled:break
				var offset:=(float(j+.5)/samples-.5)*phase
				var t:=(i+offset)/(frames-1. if timeline.mode==Path.Mode.KEYS else float(frames))
				_pose(timeline.frame(t,_start))
				game.extras.studio_time(maxf(0.,(i+offset)/fps))
				if i==0 and j==0:initial=snapshot()
				await sensor.sample_frame(j)
			if _cancelled:break
			result=reel.append(sensor.develop())
			if result!=OK:break
		last_samples=sensor.count
		sensor.close()
		if not _cancelled and result==OK:result=reel.finish()
	if _cancelled or result!=OK:reel.cancel()
	_end_session()
	if _cancelled:_message("已取消导出，机位已恢复")
	elif result!=OK:
		_message("影片超过文件大小限制，请缩短时长" if result==ERR_OUT_OF_MEMORY else "影片导出失败，请检查存储空间")
	else:
		media_saved.emit(path,initial)
		_message("%s影片已保存    %d × %d   AVI"%[kind,dim.x,dim.y])

func _shutter_label()->String:
	var best:=0
	for i in SHUTTERS.size():
		if absf(SHUTTERS[i]-shutter)<absf(SHUTTERS[best]-shutter):best=i
	return SHUTTER_LABELS[best]

func _box(rect:Rect2,color:Color,radius:=8):
	shape.bg_color=color
	shape.set_corner_radius_all(radius)
	draw_style_box(shape,rect)

func _text(at:Vector2,value:String,px:int,color:Color,font:Font=CN,align:=HORIZONTAL_ALIGNMENT_LEFT,width:=-1.):
	draw_string(font,at,value,align,width,px,color)

func _button(rect:Rect2,title:String,on:=false,enabled:=true,accent:=GOLD):
	var hover:=enabled and not looking and rect.has_point(_local(get_local_mouse_position()))
	var bg:=accent if on else Color("33454a") if hover else FAINT
	if on and hover:bg=bg.lightened(.22)
	_box(rect,bg if enabled else Color(FAINT,.05))
	var ink:=INK if on else PAPER if enabled else Color(SOFT,.38)
	_text(Vector2(rect.position.x,rect.get_center().y+7.),title,20,ink,CN,HORIZONTAL_ALIGNMENT_CENTER,rect.size.x)

func _slider(index:int,unit:float,value:String):
	var y:float=TRACKS[index]
	var left:=Vector2(28,y)
	var mark:=left+Vector2.RIGHT*clampf(unit,0.,1.)*380.
	var hover:=absf(_local(get_local_mouse_position()).y-y)<=21. and Rect2(Vector2.ZERO,PANEL).has_point(_local(get_local_mouse_position()))
	var color:=GOLD if drag==index or hover else SOFT
	_text(left+Vector2(0,-18.),LABELS[index],19,PAPER)
	_text(left+Vector2(0,-18.),value,20,color,CN,HORIZONTAL_ALIGNMENT_RIGHT,380.)
	draw_line(left,left+Vector2.RIGHT*380.,Color(SOFT,.3),3.,true)
	draw_line(left,mark,GOLD,3.,true)
	if index in [5,6]:draw_line(left+Vector2(190,-5),left+Vector2(190,5),SOFT,1.,true)
	draw_circle(mark,11.,Color(GOLD,.12) if drag==index or hover else Color.TRANSPARENT,true,-1.,true)
	draw_circle(mark,6.,GOLD,true,-1.,true)

func _guides():
	if grid:
		for f in [1./3.,2./3.]:
			for pair in [[Vector2(f,0),Vector2(f,1)],[Vector2(0,f),Vector2(1,f)]]:
				draw_line(pair[0]*size,pair[1]*size,Color(INK,.34),3.,true)
				draw_line(pair[0]*size,pair[1]*size,Color(PAPER,.75),1.,true)
	if focus_stamp>0.:
		for direction in [Vector2(1,1),Vector2(1,-1),Vector2(-1,-1),Vector2(-1,1)]:
			var corner:Vector2=cursor+direction*(21.+focus_stamp*12.)
			draw_polyline(PackedVector2Array([corner-direction*Vector2(11,0),corner,corner-direction*Vector2(0,11)]),GOLD,2.,true)

func _panel():
	_box(Rect2(Vector2(0,5),PANEL),Color("020e1440"),19)
	_box(Rect2(Vector2.ZERO,PANEL),GLASS,19)
	_text(Vector2(28,51),"摄影工作室",29,PAPER)
	_button(BUTTONS.folder,"相册")
	_button(BUTTONS.memories,"记忆地图")
	draw_line(Vector2(28,131),Vector2(408,131),FAINT,2.)
	for i in tabs.size():
		var rect:=_segment(i,tabs.size(),81.)
		var hover:=rect.has_point(_local(get_local_mouse_position()))
		var ink:=GOLD if i==tab else PAPER if hover else SOFT
		_text(Vector2(rect.position.x,112.),tabs[i],21,ink,CN,HORIZONTAL_ALIGNMENT_CENTER,rect.size.x)
		if i==tab:
			draw_line(Vector2(rect.position.x,131),Vector2(rect.end.x,131),ink,3.)
	match tab:
		0:_environment_panel()
		1:_lens_panel()
		2:_film_panel()
		3:_movie_panel()
	draw_line(Vector2(28,740),Vector2(408,740),FAINT,1.)
	_button(BUTTONS.grid,"三分线",grid)
	_button(BUTTONS.people,"人物",game.hero.visible)
	_button(BUTTONS.reset,"重置镜头")
	var title:String="拍摄    ·    %s    /    Enter"%QUALITY[quality]
	if tab==3:title="导出影片    ·    AVI    /    Enter"
	_button(BUTTONS.shot,title,true)
	_button(BUTTONS.bookmark,"拍摄并收藏")
	_button(BUTTONS.exit,"返回校园    Esc" if game.session else "返回漫游    Esc")

func _environment_panel():
	if game.session:
		_assignment_panel()
		return
	var env=game.climate
	var tint:Color=TINT[env.season]
	_text(Vector2(28,181),"季节与天气",21,PAPER)
	_button(BUTTONS.auto,"自动换季",env.auto_season,true,tint)
	for i in SEASONS.size():
		_button(_segment(i,4,207.),SEASONS[i],i==env.season,true,tint)
	for i in WEATHER.size():
		_button(_segment(i,3,269.),WEATHER[i],i==env.weather,i!=2 or env.season==3,tint)
	var minutes:=floori(env.hour*60.+.00001)%1440
	_slider(0,minutes/1439.,"%02d:%02d"%[minutes/60,minutes%60])
	_slider(1,env.rate/6.,"暂停" if env.rate==0. else "%.1f 分钟 / 秒"%env.rate)
	for i in DAYLIGHT.size():_button(_segment(i,4,492.),DAYLIGHT[i])
	draw_line(Vector2(28,566),Vector2(408,566),FAINT,1.)
	_button(BUTTONS.seasons,"同机位拍全四季",true,true,tint)
	_text(Vector2(28,687),"锁定镜头和时刻，保存四张 PNG。",19,PAPER)
	_text(Vector2(28,719),"雪天仅限冬季，其余三季使用晴天。",18,SOFT)

func _assignment_panel():
	var d=game.session.d
	var press:bool=d.community.step in ["shoot","print"]
	var row:Dictionary=game.session.community.People[d.community.job] if press else {}
	var subject:int=row.to if press else 2
	var title:String=preload("res://ui/folio/sites.gd").PLACES[subject][1]
	var complete:bool=d.community.step=="print" if press else d.photo==d.day
	_text(Vector2(28,190),title,26,PAPER)
	_text(Vector2(28,189),"已拍摄" if complete else "等待投稿" if press else "等待定场照",19,GOLD,CN,HORIZONTAL_ALIGNMENT_RIGHT,380.)
	var picture:Texture2D=game.folio.art(subject)
	var span:=picture.get_size().x
	draw_texture_rect_region(picture,Rect2(28,223,380,214),Rect2(0,span*.22,span,span*214./380.))
	_text(Vector2(28,482),"校报社    /    "+row.person+"    ·    "+row.title if press else "湖畔乐队    /    小满",21,PAPER)
	_text(Vector2(28,525),"让地标清楚入镜，再按快门保存。" if press else "先走到题名石附近或用无人机靠近。",20,SOFT)
	_text(Vector2(28,560),"拍好后按 Tab 打开手机，C 进校园圈。" if press else "对准石刻，拍清全貌，别让树叶挡住。",20,SOFT)
	_text(Vector2(28,595),"可亲手交稿，也可在线投稿多得 5 币。" if press else "当日定场照可换借音箱，也能留作纪念。",19,SOFT)
	draw_line(Vector2(28,632),Vector2(408,632),FAINT,1.)
	_text(Vector2(28,678),"第 %d 天     %02d:%02d    ·    %s"%[d.day,int(d.minute)/60,int(d.minute)%60,WEATHER[game.climate.weather]],21,GOLD)
	_text(Vector2(28,716),"拍摄期间校园时间暂停，离开后继续。",18,SOFT)

func _lens_panel():
	_slider(2,log(focal/WIDE)/log(TELE/WIDE),"%.1f mm"%focal)
	_slider(3,log(depth/NEAR)/log(FAR/NEAR),"%.1f m"%depth)
	_slider(7,log(aperture/1.2)/log(22./1.2),"f/%.1f"%aperture)
	_slider(4,blur,"关闭" if blur==0. else "%d%%"%roundi(blur*100.))
	_slider(8,float(SHUTTER_LABELS.find(_shutter_label()))/(SHUTTERS.size()-1.),_shutter_label()+" s")
	_slider(5,(game.climate.ev+2.)*.25,"%+.2f EV"%game.climate.ev)
	_slider(6,(roll+30.)/60.,"%+.1f°"%roll)
	_text(Vector2(28,729),"光圈控制景深，慢快门在拍摄时累积动感。",17,SOFT)

func _film_panel():
	_text(Vector2(28,181),"胶片色彩",21,PAPER)
	for i in Stocks.NAMES.size():
		var rect:=_stock_rect(i)
		var on:=film==i
		var hover:=rect.has_point(_local(get_local_mouse_position()))
		_box(rect,GOLD if on else Color("33454a") if hover else FAINT)
		var pen:=rect.position+Vector2(23,36)
		for j in 3:
			var c:=Stocks.grade(i,[Vector3(.11,.18,.24),Vector3(.47,.62,.56),Vector3(.97,.83,.65)][j])
			draw_circle(pen+Vector2(j*16,0),12.,Color(c.x,c.y,c.z),true,-1.,true)
		_text(rect.position+Vector2(93,44),Stocks.NAMES[i],22,INK if on else PAPER)
	_text(Vector2(28,482),Stocks.HINTS[film],18,SOFT)
	draw_line(Vector2(28,503),Vector2(408,503),FAINT,1.)
	_text(Vector2(28,539),"照片画质",21,PAPER)
	for i in QUALITY.size():_button(_segment(i,3,556.),QUALITY[i],quality==i)
	var detail:String=[
		"按当前窗口的像素尺寸独立渲染。",
		"以两倍宽高渲染，精细缩小至 1080p。",
		"原生渲染，最长边可达 3840 像素。"][quality]
	_text(Vector2(28,635),detail,18,PAPER)
	_slider(9,(kelvin-3000.)/5500.,"%d K"%kelvin)
	_text(Vector2(28,726),"Shift + Enter    直接拍摄 4K 照片",18,GOLD)

func _movie_panel():
	for i in Path.MODES.size():
		_button(_segment(i,3,166.),Path.MODES[i],timeline.mode==i)
	var title:="关键帧    %d / %d"%[timeline.keys.size(),Path.CAPACITY]
	_text(Vector2(28,259),title,20,PAPER)
	_text(Vector2(197,259),"点击编号回看机位",17,SOFT,CN,HORIZONTAL_ALIGNMENT_RIGHT,211.)
	for i in Path.CAPACITY:
		_button(_segment(i,Path.CAPACITY,277.),"%02d"%(i+1),timeline.selected==i,i<timeline.keys.size())
	for i in KEY_ACTIONS.size():
		_button(_segment(i,3,338.),KEY_ACTIONS[i],false,i==0 or timeline.selected>=0)
	_text(Vector2(28,430),"影片时长",20,PAPER)
	_text(Vector2(180,430),"24 fps    /    MJPEG",17,SOFT,CN,HORIZONTAL_ALIGNMENT_RIGHT,228.)
	for i in Path.DURATIONS.size():
		_button(_segment(i,Path.DURATIONS.size(),448.),"%d 秒"%Path.DURATIONS[i],timeline.duration_index==i)
	_text(Vector2(28,533),"影片画质",20,PAPER)
	for i in Path.HEIGHTS.size():
		_button(_segment(i,Path.HEIGHTS.size(),550.),"%dp"%Path.HEIGHTS[i],timeline.resolution_index==i)
	_button(BUTTONS.preview,"预览影片",true,true,TINT[1])
	var detail:String=["从当前时刻出发，记录完整的一天。","同一镜头里，四季从当前季节循环。","加入两个机位，镜头沿编号顺序平滑移动。"][timeline.mode]
	_text(Vector2(28,719),detail,17,SOFT)

func _draw():
	if not active or suspended:return
	var factor:=_factor()
	if saving or _preview:
		draw_set_transform(Vector2(size.x*.5-254.*factor,size.y-118.*factor),0.,Vector2.ONE*factor)
		_box(Rect2(0.,0.,508.,82.),GLASS,12)
		_text(Vector2(24.,37.),_status,20,PAPER)
		_text(Vector2(307.,37.),"Esc   取消",18,SOFT,CN,HORIZONTAL_ALIGNMENT_RIGHT,177.)
		draw_line(Vector2(24,59),Vector2(484,59),FAINT,4.)
		draw_line(Vector2(24,59),Vector2(24+460.*_progress,59),GOLD,4.)
		return
	if not clean:
		game.folio.guide(self)
		_guides()
		draw_set_transform(_origin(),0.,Vector2.ONE*factor)
		_panel()
		var keys:="%s%s%s%s  飞行     %s  升降     %s  加速     Ctrl  微调"%[
			Keys.label("forward"),Keys.label("left"),Keys.label("backward"),Keys.label("right"),
			"E / Q" if use_qe else "PgUp / PgDn", Keys.label("run")]
		var hint:="右键拖动  环视     滚轮  变焦     单击  对焦     %s  净屏     Tab  换页     %s  手册"%[Keys.label("hud"),Keys.label("folio")]
		var width:=maxf(CN.get_string_size(keys,0,-1,20).x,CN.get_string_size(hint,0,-1,20).x)+52.
		var pos:=Vector2(38.*factor,_origin().y+PANEL.y*factor-99.*factor)
		draw_set_transform(pos,0.,Vector2.ONE*factor)
		_box(Rect2(0.,0.,width,99.),GLASS,16)
		_text(Vector2(26,38),keys,20,PAPER)
		_text(Vector2(26,75),hint,20,SOFT)
	if duration>0.:
		draw_set_transform(Vector2(38.*factor,_origin().y),0.,Vector2.ONE*factor)
		var width:=CN.get_string_size(notice,0,-1,21).x+56.
		_box(Rect2(0.,0.,width,59.),GLASS,14)
		_text(Vector2(28.,38.),notice,21,GOLD)
