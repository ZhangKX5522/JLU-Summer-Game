extends Control
## The live camera leaves the player in place. A clean frame uses the same
## viewport, sky, optics and streaming cells seen through the viewfinder.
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
	"auto":Rect2(265,20,143,52),
	"grid":Rect2(28,759,112,52), "people":Rect2(150,759,112,52),
	"reset":Rect2(272,759,136,52), "shot":Rect2(28,829,380,62),
	"folder":Rect2(28,904,174,48), "exit":Rect2(214,904,194,48)
}
const TRACKS = [295.,362.,460.,523.,586.,649.,712.]
const LABELS = ["时间","漫游时速","等效焦距","对焦距离","景深虚化","曝光补偿","镜头倾斜"]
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

func _ready():
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter=Control.MOUSE_FILTER_IGNORE
	hide()

func enter():
	if active or game.atlas.visible or game.waiting_for_intro:return
	active=true
	use_qe=true
	for action in Keys.ACTIONS:
		if action not in ["interact","alternate","brake"] and Keys.code(action) in [KEY_E,KEY_Q]:
			use_qe=false
	saved={
		"pose":game.cam.transform, "angle":game.cam.fov, "lens":game.cam.attributes,
		"hud":game.hud.visible, "hero":game.hero.visible, "extras":game.extras.visible,
		"mouse":Input.mouse_mode, "ev":game.climate.ev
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
	if not active or saving:return
	active=false
	hide()
	looking=false
	drag=-1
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
	roll=0.
	# A 36 mm horizontal gate. Camera3D uses vertical FOV (KEEP_HEIGHT).
	focal=clampf(_half_height()/tan(deg_to_rad(saved.angle)*.5),WIDE,TELE)
	depth=12.
	blur=0.
	game.climate.ev=saved.ev
	_lens()
	_stream()

func _half_height()->float:
	return 18.*size.y/maxf(size.x,1.)

func _lens():
	game.cam.rotation=Vector3(pitch,yaw,deg_to_rad(roll))
	game.cam.fov=rad_to_deg(2.*atan(_half_height()/focal))
	# A sharp band centred on the chosen plane with gentle transitions.
	var band:=maxf(.04,depth*lerpf(.24,.045,blur))
	optics.dof_blur_near_distance=maxf(.1,depth-band)
	optics.dof_blur_far_distance=depth+band
	optics.dof_blur_near_transition=maxf(.16,depth*.6)
	optics.dof_blur_far_transition=maxf(1.,depth*1.45)
	optics.dof_blur_amount=blur*.52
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
	if not active or saving or not focus_at.is_finite():return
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
	if not active or saving:return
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
			point.y=maxf(point.y,game.town.level(point)+.14)
			game.cam.position=point
			_stream()
	queue_redraw()

func _turn(motion:Vector2):
	var scale_factor:float=.0025*game.look_speed*clampf(22./focal,.12,1.35)
	yaw-=motion.x*scale_factor
	pitch=clampf(pitch-motion.y*scale_factor,-1.569,1.569)
	_lens()

func _input(e):
	if not active:return
	get_viewport().set_input_as_handled()
	if saving:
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
		elif k in [KEY_ENTER,KEY_KP_ENTER]:capture(e.shift_pressed)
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

func _click(pos:Vector2):
	var p:=_local(pos)
	var env=game.climate
	if clean or not Rect2(Vector2.ZERO,PANEL).has_point(p):
		focus_at=pos
		focus_stamp=.65
		cursor=pos
		return
	for i in SEASONS.size():
		if _segment(i,4,106.).has_point(p):
			if i!=3 and env.weather==2:env.weather=0
			env.season=i
			return
	for i in WEATHER.size():
		if _segment(i,3,169.).has_point(p):
			if i==2 and env.season!=3:_message("冬季可以选择雪天")
			else:env.weather=i
			return
	for i in TRACKS.size():
		if absf(p.y-TRACKS[i])<=21.:
			drag=i
			_adjust(p.x)
			return
	for id in BUTTONS:
		if not BUTTONS[id].has_point(p):continue
		match id:
			"auto":env.auto_season=not env.auto_season
			"grid":grid=not grid
			"people":
				game.hero.visible=not game.hero.visible
				game.extras.visible=game.hero.visible
			"reset":_reset()
			"shot":capture(game.key(KEY_SHIFT))
			"folder":
				if _prepare_folder()=="" or OS.shell_open(folder)!=OK:_message("无法打开相册")
			"exit":leave()
		return

func _adjust(x:float):
	var unit:=clampf((x-28.)/380.,0.,1.)
	match drag:
		0:game.climate.hour=roundf(unit*1439.)/60.
		1:game.climate.rate=snappedf(unit*6.,.1)
		2:focal=snappedf(WIDE*pow(TELE/WIDE,unit),.1)
		3:depth=NEAR*pow(FAR/NEAR,unit)
		4:blur=snappedf(unit,.01)
		5:game.climate.ev=snappedf(unit*4.-2.,.05)
		6:roll=snappedf(unit*60.-30.,.5)
	_lens()

func _message(text:String,seconds:=2.6):
	notice=text
	duration=seconds
	queue_redraw()

func _prepare_folder()->String:
	if not folder.is_empty() and DirAccess.dir_exists_absolute(folder):return folder
	var pictures:=OS.get_system_dir(OS.SYSTEM_DIR_PICTURES)
	var fallback:=ProjectSettings.globalize_path("user://Photos")
	var paths:=[pictures.path_join("JLU Campus"),fallback] if pictures.is_absolute_path() else [fallback]
	if game.headless_test:paths=[ProjectSettings.globalize_path("res://../qa/v20/photos")]
	for path in paths:
		if DirAccess.make_dir_recursive_absolute(path)==OK:
			folder=path
			return folder
	return ""

func _large_frame()->Image:
	# Render the same world and framing into a private 3D viewport. Keep
	# the full monitor, UI canvas and user-selected gameplay scale intact.
	var view:=SubViewport.new()
	var frame:=get_viewport().get_visible_rect().size
	var ratio:=minf(3840./frame.x,2160./frame.y)
	view.size=Vector2i((frame*ratio).round())
	view.world_3d=game.get_world_3d()
	view.msaa_3d=Viewport.MSAA_2X
	view.screen_space_aa=Viewport.SCREEN_SPACE_AA_FXAA
	view.render_target_update_mode=SubViewport.UPDATE_ALWAYS
	add_child(view)
	var lens:=Camera3D.new()
	lens.transform=game.cam.global_transform
	lens.fov=game.cam.fov
	lens.near=game.cam.near
	lens.far=game.cam.far
	lens.attributes=optics
	view.add_child(lens)
	lens.current=true
	for i in 3:await RenderingServer.frame_post_draw
	var frame_image:=view.get_texture().get_image()
	view.render_target_update_mode=SubViewport.UPDATE_DISABLED
	view.queue_free()
	return frame_image

func capture(high_resolution:=false):
	if not active or saving:return
	if DisplayServer.get_name()=="headless" or _prepare_folder().is_empty():
		_message("无法保存照片，请检查存储空间")
		return
	saving=true
	# The shutter can arrive in the same input batch as the season switch.
	# Settle snow, spray visibility, precipitation and light before drawing.
	game.climate.apply(0.,true)
	drag=-1
	hide()
	# Wait out any draw submitted before the overlay was hidden.
	await get_tree().process_frame
	await RenderingServer.frame_post_draw
	var image:Image
	if high_resolution:image=await _large_frame()
	else:image=get_viewport().get_texture().get_image()
	var path:=_write_photo(image,folder)
	# On managed desktops Pictures may already exist but be read-only.
	var fallback:=ProjectSettings.globalize_path("user://Photos")
	if path=="" and not game.headless_test and folder!=fallback:
		if DirAccess.make_dir_recursive_absolute(fallback)==OK:
			path=_write_photo(image,fallback)
	if path!="":
		last_photo=path
		folder=path.get_base_dir()
		_message("已保存至相册    %d × %d   PNG"%[image.get_width(),image.get_height()])
	else:_message("无法保存照片，请检查存储空间")
	saving=false
	show()

func _write_photo(image:Image,destination:String)->String:
	if not image or image.is_empty():return ""
	var stamp:=Time.get_datetime_string_from_system(false,true).replace(":","-")
	var stem:=destination.path_join("JLU Campus "+stamp)
	var path:=stem+".png"
	var n:=1
	while FileAccess.file_exists(path):
		path=stem+" (%d).png"%n
		n+=1
	return path if image.save_png(path)==OK else ""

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
	if index>=5:draw_line(left+Vector2(190,-5),left+Vector2(190,5),SOFT,1.,true)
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
	var env=game.climate
	var tint:Color=TINT[env.season]
	_box(Rect2(Vector2(0,5),PANEL),Color("020e1440"),19)
	_box(Rect2(Vector2.ZERO,PANEL),GLASS,19)
	_text(Vector2(28,59),"摄影模式",31,PAPER)
	_button(BUTTONS.auto,"自动换季",env.auto_season,true,tint)
	for y in [88,395,740]:draw_line(Vector2(28,y),Vector2(408,y),FAINT,1.,true)
	for i in SEASONS.size():
		_button(_segment(i,4,106.),SEASONS[i],i==env.season,true,tint)
	for i in WEATHER.size():
		_button(_segment(i,3,169.),WEATHER[i],i==env.weather,i!=2 or env.season==3,tint)
	var minutes:=floori(env.hour*60.+.00001)%1440
	_slider(0,minutes/1439.,"%02d:%02d"%[minutes/60,minutes%60])
	_slider(1,env.rate/6.,"暂停" if env.rate==0. else "%.1f 分钟 / 秒"%env.rate)
	_slider(2,log(focal/WIDE)/log(TELE/WIDE),"%.1f mm"%focal)
	_slider(3,log(depth/NEAR)/log(FAR/NEAR),"%.1f m"%depth)
	_slider(4,blur,"关闭" if blur==0. else "%d%%"%roundi(blur*100.))
	_slider(5,(env.ev+2.)*.25,"%+.2f EV"%env.ev)
	_slider(6,(roll+30.)/60.,"%+.1f°"%roll)
	_button(BUTTONS.grid,"三分线",grid)
	_button(BUTTONS.people,"人物",game.hero.visible)
	_button(BUTTONS.reset,"重置镜头")
	_button(BUTTONS.shot,"拍摄   Enter     ·     4K   Shift + Enter",true)
	_button(BUTTONS.folder,"打开相册")
	_button(BUTTONS.exit,"返回漫游    Esc")

func _draw():
	if not active:return
	var factor:=_factor()
	if not clean:
		_guides()
		draw_set_transform(_origin(),0.,Vector2.ONE*factor)
		_panel()
		var keys:="%s%s%s%s  飞行     %s  升降     %s  加速     Ctrl  微调"%[
			Keys.label("forward"),Keys.label("left"),Keys.label("backward"),Keys.label("right"),
			"E / Q" if use_qe else "PgUp / PgDn", Keys.label("run")]
		var hint:="右键拖动  环视     滚轮  变焦     单击  对焦     %s  净屏     Enter  拍摄"%Keys.label("hud")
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
