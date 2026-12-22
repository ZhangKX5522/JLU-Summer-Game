extends "res://ui/folio/paper.gd"
## Open from the walk or the studio. No new HUD, depth pass or simulation
## runs while the book is closed unless a letter is pinned or the shutter fires.
const Keys=preload("res://ui/bindings.gd")
const Mail=preload("res://ui/folio/letters.gd")
const Sites=preload("res://ui/folio/sites.gd")
const Exposure=preload("res://ui/folio/exposure.gd")
const Finder=preload("res://ui/folio/viewfinder.gd")
const TAB=["校园往事","地标集章","终章"]
var journal=preload("res://ui/folio/journal.gd").new()
var game
var section:=0
var chapter:=0
var detail:=-1
var hint:=false
var compared:=false
var previous_mouse:int
var restore_clock:bool
var restore_hud:bool
var last_export:=""
var status:=""
var pictures:Dictionary={}
var sound=AudioStreamPlayer.new()

func _ready():
	hide()
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter=MOUSE_FILTER_STOP
	sound.stream=preload("res://sound/chime.wav")
	add_child(sound)
	texture_repeat=CanvasItem.TEXTURE_REPEAT_ENABLED
	texture_filter=CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	var directory="user://Folio" if not game.headless_test else "res://../qa/v23/user/%d"%OS.get_process_id()
	if game.session:
		directory=game.session.directory.path_join("Folio")
		section=1
	journal.setup(ProjectSettings.globalize_path(directory))
	chapter=mini(3,journal.stage)

func guide(p):
	if journal.active:Finder.draw(p,self)
func negative(n:int)->Texture2D:
	return picture("prints/letter%d.jpg"%n)
func picture(path:String)->Texture2D:
	if not pictures.has(path):
		var asset="res://ui/folio/"+path
		if not ResourceLoader.exists(asset):
			push_error("Missing folio illustration "+asset)
			return null
		pictures[path]=load(asset)
	return pictures[path]
func art(id:int)->Texture2D:
	return picture("art/"+Sites.PLACES[id][0])

func expose(image:Image):
	if not game.session and journal.count+journal.limited==24 and not journal.active:return []
	var scan=Exposure.new()
	var subjects=await scan.identify(game,image)
	var prior=journal.pages.size()
	journal.record(game,image,subjects)
	if journal.pages.size()>prior:
		sound.pitch_scale=1.12 if journal.finale else (.86 if journal.last_letter>=0 else 1.)
		sound.volume_db=-12. if journal.finale else -20.
		sound.play()
	return subjects

func notice()->String:
	var key="    "+Keys.label("folio")+"  翻阅手册"
	if journal.failed:return "照片已导出，手册保存失败，请检查存储空间"
	if journal.missed:return "照片已保存，主体不够清楚。让旧照中的景物完整入镜后再拍。"
	if journal.finale:return "终极成就 · 恰同学少年"+key
	if journal.last_letter>=0:return ("四封信已收齐" if journal.last_letter==3 else "旧照已重合 · 收到下一封来信")+key
	if not journal.new_pages.is_empty():
		var id=journal.new_pages.back()
		return ("限定章 · "+Sites.EXTRAS[id-20][1] if id>=20 else "新地标 · "+Sites.PLACES[id][1])+key
	return ""

func open():
	if visible or not game.ready_to_play or game.waiting_for_intro or game.atlas.visible:return
	var p=game.photo
	if p.saving or p._preview or p.suspended or game.memories.visible:return
	game.request=false
	if game.flight.active:game.flight.hover()
	restore_clock=game.climate.is_processing()
	restore_hud=game.hud.visible
	previous_mouse=Input.mouse_mode
	if p.active:
		p.suspended=true
		previous_mouse=Input.MOUSE_MODE_VISIBLE
	elif game.audio:game.audio.pause_motion(true)
	game.climate.set_process(false)
	game.hud.hide()
	Input.mouse_mode=Input.MOUSE_MODE_VISIBLE
	if journal.finale or (journal.unread and journal.complete() and journal.new_pages.is_empty()):
		section=2
	elif journal.last_letter>=0:
		section=0
		chapter=journal.last_letter
		compared=true
		hint=false
	elif not journal.new_pages.is_empty():
		section=1
		detail=journal.new_pages.front()
	elif journal.active:
		section=0
		chapter=journal.stage
		compared=false
	journal.clear_notice()
	journal.unread=false
	journal.save()
	status=""
	show()
	queue_redraw()

func close():
	if not visible or exporting:return
	hide()
	hits.clear()
	hover=""
	game.climate.set_process(restore_clock)
	game.hud.visible=restore_hud
	if game.photo.active:game.photo.suspended=false
	elif game.audio:game.audio.pause_motion(false)
	if get_window().has_focus():Input.mouse_mode=previous_mouse

func _input(e):
	if game.session and game.session.phone_open():return
	var key=e is InputEventKey and e.pressed and not e.echo
	if key and game.flight.active and not game.photo.active:e=Keys.pilot_event(e)
	if not visible:
		if key and Keys.matches(e,"folio"):
			open()
			if visible:get_viewport().set_input_as_handled()
		return
	get_viewport().set_input_as_handled()
	if exporting:return
	if key:
		var k=Keys.event_code(e)
		if Keys.matches(e,"folio") or k==KEY_ESCAPE:close()
		elif k==KEY_TAB:_act(str(posmod(section+(-1 if e.shift_pressed else 1),3)))
		elif k==KEY_LEFT:_turn(-1)
		elif k==KEY_RIGHT:_turn(1)
		elif k in [KEY_ENTER,KEY_KP_ENTER]:
			if section==0:_act("track" if chapter==journal.stage else "compare")
			elif section==1:_turn(1)
			elif journal.complete():_act("save")
	elif e is InputEventMouse:
		var local=(e.position-origin())/ratio()
		hover=""
		for id in hits:
			if hits[id].has_point(local):hover=id
		if e is InputEventMouseButton and e.pressed:
			if e.button_index==MOUSE_BUTTON_LEFT and hover!="":_act(hover.trim_prefix("action_"))
			elif e.button_index==MOUSE_BUTTON_WHEEL_DOWN:_turn(1)
			elif e.button_index==MOUSE_BUTTON_WHEEL_UP:_turn(-1)
	queue_redraw()

func _turn(dir:int):
	if section==0:
		chapter=clampi(chapter+dir,0,mini(3,journal.stage))
		hint=false
		compared=false
	elif section==1:
		var ids=[-1]
		for i in 24:
			if journal.pages.has(i):ids.append(i)
		detail=ids[posmod(ids.find(detail)+dir,ids.size())]
	queue_redraw()

func _act(key:String):
	status=""
	match key:
		"close":close()
		"0","1","2":
			section=key.to_int()
			detail=-1
			compared=false
			hint=false
			if not section:chapter=mini(journal.stage,3)
		"finish":section=2
		"prev":_turn(-1)
		"next","read":_turn(1)
		"hint":hint=not hint
		"compare":compared=not compared
		"track":
			if chapter!=journal.stage:return
			if game.session:
				status="请在「校园漫游」中体验四季来信和终章"
				queue_redraw()
				return
			journal.active=true
			journal.save()
			close()
			if not game.photo.active:game.photo.enter()
			game.photo.clean=false
			game.photo.tab=0
		"stop":
			journal.active=false
			journal.save()
		"save":
			if journal.complete():_keepsake()
		_:
			if key.begins_with("page"):
				var id=key.substr(4).to_int()
				if journal.pages.has(id):detail=id
	queue_redraw()

func _keepsake():
	last_export=""
	exporting=true
	queue_redraw()
	await RenderingServer.frame_post_draw
	var image=get_viewport().get_texture().get_image()
	var folder=game.photo._prepare_folder()
	if image and not folder.is_empty():
		var scale_px=Vector2(image.get_size())/size
		var rect=Rect2i(((origin()+Vector2(129,109)*ratio())*scale_px).round(),(Vector2(1662,850)*ratio()*scale_px).round())
		last_export=game.photo._write_photo(image.get_region(rect),folder," 恰同学少年")
	status="纪念页已保存到照片文件夹" if last_export!="" else "无法保存，请检查存储空间"
	exporting=false
	queue_redraw()

func _draw():
	if not visible:return
	hits.clear()
	paper()
	if not exporting:
		for i in 3:
			var r=Rect2(164+192*i,48,182,64)
			hits[str(i)]=r
			draw_rect(r,Color("f4ebd8") if section==i else (CARMINE if hover==str(i) else TEAL))
			center(r.get_center().x,89,TAB[i],25,TEAL if section==i else CREAM)
		hits.close=Rect2(1510,43,261,66)
		ink(1510,87,"合上手册    "+Keys.label("folio")+"  /  Esc",23,Color("ffcf8e") if hover=="close" else CREAM,CN,258,HORIZONTAL_ALIGNMENT_RIGHT)
	match section:
		0:_letters()
		1:
			if detail<0:_index()
			else:_page()
		2:_ending()
	finish_paper()
	if exporting:return
	var bottom="Tab   切换书签       ←   →   翻页"
	if section==0:bottom+="       /       校园往事为虚构故事"
	if journal.failed:bottom="手册未能保存，请检查存储空间"
	elif status!="":bottom=status
	ink(151,1016,bottom,22,CREAM)
	if section==0:
		if chapter>0:button("prev","上一封",Rect2(1328,977,166,59),true)
		if chapter<min(3,journal.stage):button("next","下一封",Rect2(1512,977,250,59),true)
	elif section==1 and detail>=0:
		button("prev","上一页",Rect2(1166,977,158,59),true)
		button("1","集章目录",Rect2(1340,977,232,59),true)
		button("next","下一页",Rect2(1588,977,172,59),true)
	elif section==2 and journal.complete():button("save","保存纪念页   PNG",Rect2(1460,977,302,59),true)

func _letters():
	var d=Mail.LETTERS[chapter]
	var done=chapter<journal.stage
	ink(1026,202,"校园往事    /    第"+["一","二","三","四"][chapter]+"封",25,TEAL)
	ink(1610,202,"%02d   /   04"%(chapter+1),27,MUTE,NUM)
	place(Vector2(551,531),-.041)
	frame(Rect2(-326,-216,652,435))
	torn(negative(chapter),Rect2(-311,-201,622,350))
	ink(-294,196,"旧相纸    ·    "+Mail.when(chapter),23,MUTE)
	draw_rect(Rect2(-77,-234,154,36),Color("d1bc86a9"))
	place()
	ink(220,816,"重拍留念    /    "+("已收录" if done else "等待回信"),23,MUTE)
	if done:seal(Vector2(793,751),chapter+1,"回信")
	ink(1026,323,d[0],57,INK,PEN)
	if done and compared:
		frame(Rect2(1070,355,591,339))
		texture_fit(journal.texture(24+chapter),Rect2(1076,361,579,327),true)
		ink(1070,738,journal.pages[24+chapter],21,MUTE)
	else:
		var lines=d[9].split("\n")
		if done:lines.append_array(("\n"+d[11]).split("\n"))
		var step=44 if done else 57
		for i in lines.size():
			var baseline=409+i*step
			rule(1026,baseline+12,683)
			ink(1034,baseline,lines[i],30 if done else 32,CARMINE if done and i>=lines.size()-3 else INK,PEN)
		if not done:
			ink(1027,697,Mail.when(chapter)+"     /     约 %.0f mm"%Mail.mm(chapter),24,TEAL)
			ink(1027,742,d[10] if hint else "在摄影模式中靠近原机位，调整光线与构图后按下快门。",22,MUTE)
	if done:
		button("compare","读回信" if compared else "新旧对照",Rect2(1028,773,206,63),true)
		if chapter<3:button("read","拆下一封信",Rect2(1455,773,255,63))
		else:button("finish","看终章",Rect2(1455,773,255,63))
	else:
		button("hint","收起提示" if hint else "看一条提示",Rect2(1028,773,184,63))
		if journal.active:button("stop","取下旧照",Rect2(1228,773,166,63))
		button("track","继续复拍" if journal.active else "夹进取景框",Rect2(1421,773,289,63),true)
	ink(1026,903,"Q I N G    L A K E     /     L E T T E R S",19,MUTE,NUM)

func _index():
	ink(1026,202,"地标集章    %02d / 20"%journal.count,26,TEAL)
	ink(1509,202,"限定    %02d / 04"%journal.limited,24,CARMINE)
	for i in 24:
		var k=i%12
		var r=Rect2((210 if i<12 else 1026)+(k%4)*174,256+(k/4)*197,160,179)
		var id="page%d"%i
		var bonus=i>=20
		var earned=journal.pages.has(i)
		var color=CARMINE if bonus else TEAL
		if earned:
			hits[id]=r
			frame(r)
			var subject=Sites.EXTRAS[i-20][0] if bonus else i
			texture_fit(art(subject),Rect2(r.position+Vector2(5,5),Vector2(150,132)))
			var title=Sites.EXTRAS[i-20][1] if bonus else Sites.PLACES[i][1]
			center(r.get_center().x,r.end.y-13,title,mini(21,146/title.length()),color,PEN)
			if hover==id:draw_rect(r,color,false,2.3,true)
			if bonus:imprint(r.position+Vector2(21,21),i-20,.38)
		else:
			draw_rect(r,Color(color,.025))
			draw_rect(r,Color(color,.2),false,1.25,true)
			var pt=r.get_center()
			draw_arc(pt,31.,0,TAU,72,Color(color,.27),1.6,true)
			center(pt.x,pt.y+8,("S %d"%(i-19)) if bonus else ("%02d"%(i+1)),24,Color(color,.6),NUM)
	ink(1026,903,"用摄影模式拍下校园里的景物，让相纸自己显影。",21,MUTE)

func _page():
	var bonus=detail>=20
	var id=Sites.EXTRAS[detail-20][0] if bonus else detail
	var site=Sites.PLACES[id]
	var title=Sites.EXTRAS[detail-20][1] if bonus else site[1]
	ink(1026,202,"限定收藏" if bonus else "地标集章",26,CARMINE if bonus else TEAL)
	ink(1582,202,"No.   %02d"%int(detail+1),28,MUTE,NUM)
	place(Vector2(549,538),-.022)
	frame(Rect2(-282,-282,564,564))
	texture_fit(art(id),Rect2(-276,-276,552,552))
	place()
	seal(Vector2(823,773),detail+1,"限定" if bonus else "留影")
	if bonus:imprint(Vector2(320,330),detail-20,1.)
	ink(1026,324,title,54 if title.length()<11 else 47,INK,PEN)
	frame(Rect2(1026,358,677,390))
	texture_fit(journal.texture(detail),Rect2(1035,367,659,372),true)
	ink(1028,819,Sites.EXTRAS[detail-20][2] if bonus else site[2],32,TEAL,PEN)
	ink(1026,903,journal.pages[detail],22,MUTE)

func _ending():
	ink(1026,202,"终章    /    写给接过相机的人",26,TEAL)
	if not journal.complete():
		center(550,479,"还有一些页，留给明天。",46,TEAL,PEN)
		center(550,561,"JLU Campus",62,Color(TEAL,.45),SCRIPT)
		for i in 2:
			var y=373+i*197
			var value=journal.stage if i==0 else journal.count
			var total=4 if i==0 else 20
			ink(1030,y,["收齐四封回信","收齐二十枚地标章"][i],37,INK,PEN)
			ink(1582,y,"%02d  /  %02d"%[value,total],30,CARMINE,NUM)
			rule(1030,y+52,657,Color(TEAL,.15),5.)
			rule(1030,y+52,657.*value/total,TEAL,5.)
		ink(1030,727,"限定章是意外的礼物，留待以后慢慢遇见。",24,MUTE)
		button("0","读信",Rect2(1030,774,166,62),true)
		button("1","翻看集章",Rect2(1222,774,182,62))
		return
	for i in 4:
		var p=Vector2(381+340*(i%2),404+267*(i/2))
		place(p,[-.066,.052,.047,-.038][i])
		frame(Rect2(-166,-117,332,235))
		texture_fit(journal.texture(24+i),Rect2(-158,-109,316,178))
		center(0,102,Mail.LETTERS[i][0],23,INK,PEN)
	place()
	ink(1024,343,"恰同学少年",72,CARMINE,PEN)
	ink(1027,402,"终极成就     /     四封回信    ·    二十枚地标章",23,TEAL)
	var lines=["那天，清湖边的灯终于亮了。","你替我们留下了雪，也把这一路的风景","装进了自己的相册。","","下一次再路过，记得把相机交给朋友。","去吧，这一次，换你站到光里。"]
	for i in lines.size():ink(1026,481+i*48,lines[i],32,INK,PEN)
	ink(1026,823,"With love, JLU Campus",50,TEAL,SCRIPT)
	seal(Vector2(1645,778),24,"珍藏")
	ink(1026,903,"漫游手册    /    长春    ·    吉林大学中心校区",21,MUTE)
