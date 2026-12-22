extends Control
## Local journal indexed by media path. The adjacent image/video is never
## overwritten, moved or deleted. The map uses the playable atlas convention.
const Atlas=preload("res://ui/atlas.gd")
const CN=preload("res://ui/han.ttf")
const SCRIPT=preload("res://ui/yellowtail.ttf")
const NUM=preload("res://ui/barlowcondensed.ttf")
const GOLD=Color("ffcf8c")
const LIGHT=Color("fff6e7")
const DIM=Color("afc7c5")
const INK=Color("0d2229")
const ACCENT=Color("8cdec7")
const FIELD=Vector2(1920,1080)
const PANEL=Rect2(62,174,1200,675)
const CENTER=Vector2(-549.,702.)
const STOCKS=preload("res://ui/studio_film.gd")
const PAPER=Rect2(1310,174,548,815)
const S=["春","夏","秋","冬"]
const W=["晴","雨","雪"]
var game
var book_path:String
var catalog:Dictionary={}
var paths:Array[String]=[]
var picked:=-1
var map_view:=false
var tags:Array[Dictionary]=[]
var thumbnail:ImageTexture
var _cache:Dictionary={}
var paper:=StyleBoxFlat.new()
@onready var note:=TextEdit.new()
var caption:=""
var status:=""
var _last_path:=""
var _loaded:=false
var _editing:=false
var _current:=""
var _hint:=0.
var _dirty:=false

func _ready():
	hide()
	mouse_filter=Control.MOUSE_FILTER_STOP
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	book_path=ProjectSettings.globalize_path("res://../qa/v22/journal.json" if game.headless_test else "user://journal.json")
	if game.session:book_path=game.session.directory.path_join("journal.json")
	add_child(note)
	note.wrap_mode=TextEdit.LINE_WRAPPING_BOUNDARY
	note.placeholder_text="写下这一天的回忆…"
	var font:=SystemFont.new()
	font.font_names=PackedStringArray(["PingFang SC","Microsoft YaHei","Noto Sans CJK SC","WenQuanYi Zen Hei"])
	font.fallbacks=[CN]
	note.add_theme_font_override("font",font)
	note.add_theme_font_size_override("font_size",24)
	note.add_theme_color_override("font_color",LIGHT)
	note.add_theme_color_override("font_placeholder_color",DIM)
	var style:=StyleBoxFlat.new()
	style.bg_color=Color("0b1b20")
	style.set_content_margin_all(16.)
	style.set_corner_radius_all(9)
	note.add_theme_stylebox_override("normal",style)
	var focus:=style.duplicate()
	focus.set_border_width_all(1)
	focus.border_color=GOLD
	note.add_theme_stylebox_override("focus",focus)
	note.text_changed.connect(_changed)
	resized.connect(_fit)
	_fit()
	set_process(false)

func connect_studio():
	var p=game.photo
	p.album_requested.connect(func():open(false))
	p.memories_requested.connect(func():open(true))
	p.media_saved.connect(record)
	p.bookmark_requested.connect(bookmark)

func _scale_ui()->float:
	return minf(size.x/FIELD.x,size.y/FIELD.y)
func _edge()->Vector2:
	return (size-FIELD*_scale_ui())*.5
func _fit():
	var f:=maxf(_scale_ui(),.01)
	note.position=_edge()+Vector2(1346,561)*f
	note.size=Vector2(476,161)
	note.scale=Vector2.ONE*f
	queue_redraw()

func _load_catalog():
	if _loaded:return
	_loaded=true
	for source in [book_path,book_path+".old"]:
		if not FileAccess.file_exists(source):continue
		var parser:=JSON.new()
		if parser.parse(FileAccess.get_file_as_string(source))!=OK or not parser.data is Dictionary:continue
		for file in parser.data:
			var entry=parser.data[file]
			if not entry is Dictionary or not file is String:continue
			if not file.is_absolute_path() or file.get_extension().to_lower() not in ["png","avi"]:continue
			if not entry.get("view") is Dictionary or not entry.get("note") is String:continue
			if not entry.get("stamp") is String or not entry.get("star") is bool:continue
			catalog[file]=entry
		break

func _store()->bool:
	DirAccess.make_dir_recursive_absolute(book_path.get_base_dir())
	var fresh:=book_path+".tmp"
	var f:=FileAccess.open(fresh,FileAccess.WRITE)
	if f==null:return false
	f.store_string(JSON.stringify(catalog,"",true,true))
	f.flush()
	var written:=f.get_error()==OK
	f.close()
	if not written:return false
	if FileAccess.file_exists(book_path):
		if DirAccess.rename_absolute(book_path,book_path+".old")!=OK:return false
	if DirAccess.rename_absolute(fresh,book_path)!=OK:
		if FileAccess.file_exists(book_path+".old"):DirAccess.rename_absolute(book_path+".old",book_path)
		return false
	_dirty=false
	return true

func record(path:String,state:Dictionary):
	_load_catalog()
	_last_path=path
	catalog[path]={"view":state.duplicate(true),"note":"","star":false,"stamp":Time.get_datetime_string_from_system(false,true)}
	_dirty=true
	if not _store():game.photo._message("媒体已导出，机位记录写入失败")

func bookmark():
	if not catalog.has(_last_path):return
	catalog[_last_path].star=true
	_dirty=true
	var ok:=_store()
	open(true,_last_path)
	_say("机位已收藏" if ok else "无法保存，请检查可用空间")
	note.grab_focus()

func _changed():
	if _editing or _current=="" or not _valid(_current):return
	catalog[_current].note=note.text
	catalog[_current].star=true
	_dirty=true
	_hint=.65
	status="正在记录…"
	queue_redraw()

func _save_note()->bool:
	if not _dirty:return true
	if not _store():
		_say("未能写入，请检查可用空间")
		return false
	_say("已保存到本机")
	return true

func _say(s:String):
	status=s
	_hint=2.2
	queue_redraw()

func _process(dt:float):
	if _hint<=0.:return
	_hint-=dt
	if _hint<=0.:
		status=""
		if _dirty:_save_note()
		queue_redraw()

func _valid(path:String)->bool:
	if not catalog.has(path):return false
	var v:Dictionary=catalog[path].view
	for key in ["x","y","z","yaw","pitch","focal","depth","blur","ev","hour","season","weather"]:
		if not (v.get(key) is float or v.get(key) is int) or not is_finite(v[key]):return false
	if v.has("blend") or not v.get("people",false) is bool:return false
	for key in ["roll","aperture","shutter","film","kelvin","wetness","clearing"]:
		if v.has(key) and (not (v[key] is float or v[key] is int) or not is_finite(v[key])):return false
	return v.season>=0 and v.season<=3 and v.weather>=0 and v.weather<=2 and v.focal>0.

func _make_list():
	paths.clear()
	for key:String in catalog:
		if map_view and (not _valid(key) or not catalog[key].get("star",false)):continue
		paths.append(key)
	if not map_view:
		var folder:String=game.photo._prepare_folder()
		if folder!="":
			for file in DirAccess.get_files_at(folder):
				if file.begins_with("JLU Campus ") and file.get_extension().to_lower() in ["png","avi"]:
					var path:=folder.path_join(file)
					if not catalog.has(path):paths.append(path)
	paths.sort_custom(func(a,b):
		var sa:String=catalog.get(a,{}).get("stamp",a.get_file().trim_prefix("JLU Campus "))
		var sb:String=catalog.get(b,{}).get("stamp",b.get_file().trim_prefix("JLU Campus "))
		if sa!=sb:return sa>sb
		return a.naturalnocasecmp_to(b)>0)
	if paths.has(_last_path):
		paths.erase(_last_path)
		paths.push_front(_last_path)

func open(as_map:bool,select_path:=""):
	if not game.photo.active:return
	_load_catalog()
	_save_note()
	game.photo.suspended=true
	Input.mouse_mode=Input.MOUSE_MODE_VISIBLE
	map_view=as_map
	status=""
	_make_list()
	show()
	set_process(true)
	_fit()
	_select(maxi(0,paths.find(select_path)))

func _poster(path:String)->Image:
	# A reel from studio_reel.gd starts with a fixed single-stream AVI header.
	# Decode only its first JPEG, never read the full reel into the album.
	var f:=FileAccess.open(path,FileAccess.READ)
	if not f or f.get_length()<234:return null
	f.seek(220)
	if f.get_buffer(8).get_string_from_ascii()!="movi00dc":return null
	var bytes:=f.get_32()
	if bytes<2 or bytes>24*1024*1024 or bytes>f.get_length()-f.get_position():return null
	var img:=Image.new()
	if img.load_jpg_from_buffer(f.get_buffer(bytes))!=OK:return null
	return img

func _select(index:int):
	note.release_focus()
	_save_note()
	thumbnail=null
	picked=-1 if paths.is_empty() else posmod(index,paths.size())
	_current="" if picked<0 else paths[picked]
	var entry:Dictionary=catalog.get(_current,{})
	note.visible=_valid(_current)
	_editing=true
	note.text=entry.get("note","")
	_editing=false
	caption="空相册"
	if _current!="":
		caption="文件已移动，仍可重返机位"
		if FileAccess.file_exists(_current):
			caption="影片  ·  点击打开" if _current.get_extension()=="avi" else "无法读取照片"
			if _cache.has(_current):thumbnail=_cache[_current]
			else:
				var img:=_poster(_current) if _current.get_extension()=="avi" else Image.load_from_file(_current)
				if img and not img.is_empty():
					var ratio:=minf(1440./img.get_width(),810./img.get_height())
					if ratio<1.:img.resize(maxi(1,roundi(img.get_width()*ratio)),maxi(1,roundi(img.get_height()*ratio)),Image.INTERPOLATE_BILINEAR)
					thumbnail=ImageTexture.create_from_image(img)
					if _cache.size()>=3:_cache.erase(_cache.keys()[0])
					_cache[_current]=thumbnail
	queue_redraw()

func close():
	_save_note()
	note.release_focus()
	hide()
	thumbnail=null
	_cache.clear()
	set_process(false)
	game.photo.suspended=false

func _recall():
	if not _valid(_current):return
	var v:Dictionary=catalog[_current].view.duplicate(true)
	close()
	game.photo.recall(v)

func _toggle():
	if not _valid(_current):return
	var row:Dictionary=catalog[_current]
	row.star=not row.star
	_dirty=true
	_save_note()
	if map_view and not row.star:
		_make_list()
		_select(maxi(picked,0))
	_say("已加入记忆地图" if row.star else "已取消收藏，原文件保留")

func _input(event):
	if not visible:return
	if event is InputEventKey and event.pressed:
		if event.keycode==KEY_ESCAPE:
			if note.has_focus():note.release_focus();_save_note()
			else:close()
		elif note.has_focus():return
		elif event.keycode==KEY_LEFT:_select(picked-1)
		elif event.keycode==KEY_RIGHT:_select(picked+1)
		elif event.keycode==KEY_ENTER:_recall()
		else:return
		get_viewport().set_input_as_handled()
	if event is InputEventMouseButton and event.pressed:
		var point=(event.position-_edge())/_scale_ui()
		if note.visible and Rect2(1346,561,476,161).has_point(point):return
		get_viewport().set_input_as_handled()
		if event.button_index==MOUSE_BUTTON_WHEEL_UP:_select(picked-1)
		elif event.button_index==MOUSE_BUTTON_WHEEL_DOWN:_select(picked+1)
		elif event.button_index==MOUSE_BUTTON_LEFT:
			note.release_focus()
			if map_view and PANEL.has_point(point):
				var hits:=[]
				for tag in tags:
					if tag.tag.begins_with("tag") and tag.r.has_point(point):hits.append(tag.tag)
				if hits.size():
					_action(_next_tag(hits))
					return
			for j in range(tags.size()-1,-1,-1):
				if tags[j].r.has_point(point):
					_action(tags[j].tag)
					return

func _next_tag(hits:Array)->String:
	var current:="tag"+str(picked)
	if hits.has(current):
		for hit in hits:
			if int(hit.trim_prefix("tag"))>picked:return hit
	return hits[0]

func _action(key:String):
	match key:
		"all":open(false,_current)
		"pins":open(true,_current)
		"leave":close()
		"save":_save_note();_say("已保存到本机" if not _dirty else "未能写入本机")
		"star":_toggle()
		"back":_select(picked-1)
		"next":_select(picked+1)
		"goto":_recall()
		"folder":
			var directory:String=game.photo._prepare_folder()
			if directory=="" or OS.shell_open(directory)!=OK:_say("无法打开相册目录")
		"view":
			if _current!="" and FileAccess.file_exists(_current) and OS.shell_open(_current)!=OK:_say("无法打开文件")
		_:
			if key.begins_with("tag"):_select(key.trim_prefix("tag").to_int())

func _box(r:Rect2,c:Color,corner:=12):
	paper.bg_color=c
	paper.set_corner_radius_all(corner)
	draw_style_box(paper,r)
func _label(x:float,y:float,s:String,px:int,c:=LIGHT,width:=-1.,font:Font=CN):
	draw_string(font,Vector2(x,y),s,HORIZONTAL_ALIGNMENT_LEFT,width,px,c)
func _button(key:String,s:String,r:Rect2,active:=false):
	tags.append({"tag":key,"r":r})
	_box(r,GOLD if active else Color("203a43"),9)
	draw_string(CN,Vector2(r.position.x,r.get_center().y+9.),s,HORIZONTAL_ALIGNMENT_CENTER,r.size.x,24,INK if active else LIGHT)
func _location(v:Dictionary)->String:
	var point:=Vector2(v.x,-v.z)
	var best:=INF
	var name_here:=""
	for row in Atlas.NAMES:
		var d:=point.distance_to(Vector2(row[1],row[2]))
		if d<best:
			best=d
			name_here=row[0]
	return name_here+("附近" if best>38. else "")

func _image(r:Rect2):
	if not thumbnail:
		_label(r.position.x+32,r.get_center().y,caption,24,DIM)
		return
	var s:=thumbnail.get_size()
	s*=minf(r.size.x/s.x,r.size.y/s.y)
	draw_texture_rect(thumbnail,Rect2(r.get_center()-s*.5,s),false)
	if _current.get_extension()=="avi":
		var c:=r.get_center()
		draw_circle(c,32.,Color("071d22c7"))
		draw_colored_polygon(PackedVector2Array([c+Vector2(-8,-14),c+Vector2(16,0),c+Vector2(-8,14)]),LIGHT)

func _map():
	var f:=_scale_ui()
	var center:=PANEL.get_center()
	var zoom:=.399
	_box(PANEL,Color("243a35"))
	var corner:=center+(Vector2(-1792,-256)-CENTER)*Vector2(-zoom,zoom)
	var tex:=Atlas.PLAN.get_size()
	var start:=(PANEL.position-corner)/Vector2(-zoom,zoom)
	var end:=(PANEL.end-corner)/Vector2(-zoom,zoom)
	var limits:=Rect2(start,end-start).abs().intersection(Rect2(Vector2.ZERO,tex))
	var bounds:=Rect2(corner+limits.position*Vector2(-zoom,zoom),limits.size*Vector2(-zoom,zoom)).abs()
	draw_set_transform(_edge()+Vector2(bounds.end.x,bounds.position.y)*f,0.,Vector2(-f,f))
	draw_texture_rect_region(Atlas.PLAN,Rect2(Vector2.ZERO,bounds.size),limits)
	draw_set_transform(_edge(),0.,Vector2.ONE*f)
	var order:=range(paths.size())
	if picked>=0:
		order.erase(picked)
		order.append(picked)
	for i in order:
		var v:Dictionary=catalog[paths[i]].view
		var p:=center+(Vector2(v.x,-v.z)-CENTER)*Vector2(-zoom,zoom)
		p=p.clamp(PANEL.position+Vector2.ONE*23.,PANEL.end-Vector2.ONE*23.)
		var selected:bool=picked==i
		if selected:
			var aim:=Vector2(sin(v.yaw),cos(v.yaw))
			draw_colored_polygon(PackedVector2Array([p,p+aim.rotated(-.33)*61.,p+aim*65.,p+aim.rotated(.33)*61.]),Color(GOLD,.34))
			draw_circle(p,29.,Color(GOLD,.23))
		draw_circle(p,23. if selected else 16.,INK)
		draw_circle(p,18. if selected else 13.,GOLD if selected else ACCENT)
		draw_string(NUM,p+Vector2(-20.,7.),str(i+1),HORIZONTAL_ALIGNMENT_CENTER,40.,19,INK)
		tags.append({"tag":"tag"+str(i),"r":Rect2(p-Vector2.ONE*21.,Vector2.ONE*42.)})
	if paths.is_empty():
		_box(Rect2(281,462,758,98),INK)
		_label(332,522,"在摄影模式中存机位，或在相册中收藏照片",31)

func _draw():
	if not visible:return
	tags.clear()
	draw_rect(Rect2(Vector2.ZERO,size),Color("08171cfb"))
	draw_set_transform(_edge(),0.,Vector2.ONE*_scale_ui())
	_label(62,102,"JLU Campus",61,GOLD,-1,SCRIPT)
	_button("all","我的相册",Rect2(494,51,183,64),not map_view)
	_button("pins","记忆地图",Rect2(694,51,183,64),map_view)
	_button("folder","打开目录",Rect2(1468,51,182,64))
	_button("leave","返回摄影   Esc",Rect2(1666,51,192,64))
	_box(PANEL,Color("10272c"))
	_box(PAPER,Color("122930"))
	if map_view:_map()
	elif picked>=0:
		_image(PANEL)
		tags.append({"tag":"view","r":PANEL})
	else:_label(389,522,"按 Enter 拍下第一张校园风景",36)
	_label(62,929,"%03d   /   %03d"%[picked+1,paths.size()],36,GOLD,-1,NUM)
	_label(62,974,"滚轮或方向键切换    ·    单击标记查看机位" if map_view else "滚轮或方向键切换    ·    单击画面打开原文件",23,DIM)
	if paths.size()>1:
		_button("back","上一张",Rect2(933,892,145,66))
		_button("next","下一张",Rect2(1090,892,172,66))
	if picked<0:
		_label(1350,287,"吉大记忆",45)
		_label(1350,358,"在这里留下你的文字和照片",25,DIM)
		return
	var row:Dictionary=catalog.get(_current,{})
	if not _valid(_current):
		_label(1346,256,"本地照片",34)
		_label(1346,333,_current.get_file(),22,DIM,475)
		_label(1346,405,"此文件没有随附机位信息",24,DIM)
		return
	var v:Dictionary=row.view
	_label(1346,236,_location(v),33,LIGHT,477)
	_label(1346,279,row.stamp,23,DIM)
	var mins:=roundi(v.hour*60.)%1440
	_label(1346,333,"%s季　%s　%02d:%02d　　 %.1f mm"%[S[int(v.season)],W[int(v.weather)],mins/60,mins%60,v.focal],26,GOLD)
	if map_view:
		_image(Rect2(1346,352,474,174))
		tags.append({"tag":"view","r":Rect2(1346,352,474,174)})
	else:
		var exposure:float=clampf(v.get("shutter",.008),.001,2.)
		var speed:="1/%d s"%roundi(1./exposure) if exposure<.5 else "%.2f s"%exposure
		var stock:=clampi(v.get("film",0),0,STOCKS.NAMES.size()-1)
		_label(1346,387,"f/%.1f　　%s　　%+.2f EV"%[v.get("aperture",5.6),speed,v.ev],26,LIGHT)
		_label(1346,436,"对焦  %.2f m　　 倾斜  %+.1f°"%[v.depth,v.get("roll",0.)],24,DIM)
		_label(1346,487,"%s　　 %d K　　 虚化  %d%%"%[STOCKS.NAMES[stock],v.get("kelvin",5600),roundi(v.blur*100.)],24,DIM)
		_label(1346,540,"吉大记忆",23,ACCENT)
	_button("star","取消收藏" if row.star else "收藏机位",Rect2(1346,745,221,62),row.star)
	_button("save","保存文字",Rect2(1583,745,238,62))
	_button("goto","返回这个机位    Enter",Rect2(1346,830,475,73),true)
	_label(1346,956,status if not status.is_empty() else "仅保存在本机",22,ACCENT)
