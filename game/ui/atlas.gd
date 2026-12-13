extends Control
## Map positions use the campus survey's X, -Z in metres. Map right is -X.
const Bindings=preload("res://ui/bindings.gd")
const CN=preload("res://ui/han.ttf")
const NUM=preload("res://ui/barlowcondensed.ttf")
const SCRIPT=preload("res://ui/yellowtail.ttf")
const PLAN=preload("res://ui/atlas.png")
const GOLD=Color("ffcb75")
const MINT=Color("7ce6cc")
const WHITE=Color("fff9eb")
const INK=Color("111f24")
const DIM=Color("a1b6b3")
const PANEL=Color("101f25fa")
const ROWS=11
const ORIGIN=Vector2(1131,512)
const OVERVIEW=Vector2(-556,651)
const GO=Rect2(1507,961,334,70)
const CLOSE=Rect2(1720,29,137,54)
const LIST=Rect2(54,222,371,627)
const HOME=Rect2(1649,842,173,52)
const FRAME=Rect2(0,0,1920,1080)
const NAMES=[
	["鼎新楼",12,110,0,164],["李四光楼",157,471,178,483],["北苑公寓",-290,263,-266,307],
	["北清湖",119.9,625,101,629],["清湖桥",61,643,61,633],["南清湖",51,786,73,751],
	["敬信楼",110,805,116.5,823.5],["宋治平体育馆",155,712,197,688],
	["中心运动场",-325,687,-271,718],["足球训练场",-116,619,-63,619],["篮球场",-122,688,-109,722],
	["中心体育馆",-436,901,-446,943],["湖畔餐厅",-89,917,-94,891],
	["五月花广场",-1091.19,1035.59,-1067.797,1023.84],["东门",-1385.4,1237.96,-1378.94,1227.74],
	["中心图书馆",-969,1092,-914,1080],["北门",-842,584,-826,597],["外语楼",-852,742,-816,697],
	["晨园",-542,643,-544,630],["萃文教学楼",-739,714,-767,758],["逸夫教学楼",-852,791,-889,799],
	["第三教学楼",-966,1169,-957,1186],["日新楼",-321,967,-323,930],["西北门",16,24,0,34],
	["基础园餐厅",-341,293,-343,264],["鸿鹄餐厅",-489,713,-459,709],
	["翔远餐厅",-423,825,-417.4,794.6],["鹏程餐厅",-470,763,-447.4,763.1],
	["匡亚明楼",-590,1115,-570,1151],["王湘浩楼",-701.2,1128.43,-703,1172],
	["鼎新南广场西侧环凳",68.6,412.6,70.25,415.8],["鼎新南广场东侧环凳",-84,383.5,-87,385.5],
]
# Outline follows the playable main campus. Reject the horizon and disconnected
# contextual buildings. Building and water safety are checked separately.
const BORDER=[Vector2(366,-37),Vector2(-363,-39),Vector2(-547,459),Vector2(-1164,628),Vector2(-1532,1005),Vector2(-1378,1319),Vector2(-492,1263),Vector2(-324,1247),Vector2(208,1130),Vector2(278,569)]
var game
var center=OVERVIEW
var scale_map=.511
var pick=-1
var spot=Vector2.ZERO
var chosen=false
var first=0
var focus_row=-1
var warning=""
var was_captured=false
var drag=false
var start=Vector2.ZERO
var previous=Vector2.ZERO
var moved=false
var markers:Array[Rect2]=[]
var style=StyleBoxFlat.new()

func _ready():
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter=Control.MOUSE_FILTER_IGNORE
	texture_filter=CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	hide()

func player()->Vector2:
	return Vector2(game.avatar.position.x,-game.avatar.position.z)

func show_chart():
	was_captured=Input.mouse_mode==Input.MOUSE_MODE_CAPTURED
	Input.mouse_mode=Input.MOUSE_MODE_VISIBLE
	game.request=false
	if game.audio:game.audio.pause_motion(true)
	drag=false
	chosen=false
	pick=-1
	first=0
	focus_row=-1
	warning=""
	overview()
	show()
	queue_redraw()

func dismiss():
	drag=false
	hide()
	if game.audio:game.audio.pause_motion(false)
	if was_captured:Input.mouse_mode=Input.MOUSE_MODE_CAPTURED

func overview():
	markers.clear()
	center=OVERVIEW
	scale_map=.511

func factor()->float:
	return minf(size.x/1920.,size.y/1080.)

func screen(p:Vector2)->Vector2:
	return ORIGIN+(p-center)*Vector2(-scale_map,scale_map)

func world(p:Vector2)->Vector2:
	return center+(p-ORIGIN)/Vector2(-scale_map,scale_map)

func label(i:int)->Vector2:
	return Vector2(NAMES[i][1],NAMES[i][2])

func choose(i:int):
	pick=posmod(i,NAMES.size())
	spot=label(pick)
	chosen=true
	first=clampi(first,pick-ROWS+1,pick)
	warning=""
	if not Rect2(503,170,1220,625).has_point(screen(spot)):
		center=spot
		markers.clear()
	queue_redraw()

func confirm():
	if not chosen:
		warning="请先选择地图位置或地标"
	elif not Geometry2D.is_point_in_polygon(spot,PackedVector2Array(BORDER)):
		warning="该位置在校园范围外"
	else:
		var look=game.yaw
		if pick>=0:
			var direction=Vector2(NAMES[pick][3],NAMES[pick][4])-spot
			look=atan2(-direction.x,direction.y)
		var distance=game.travel_to(spot,look)
		if distance>=0:
			dismiss()
			var name=NAMES[pick][0] if pick>=0 else "地图标记"
			game.inform("已到达  ·  "+name+("附近" if distance>2. else ""))
			return
		warning="附近没有安全落点，请选择道路或空地"
	queue_redraw()

func zoom_map(p:Vector2,k:float):
	var anchor=world(p)
	scale_map=clampf(scale_map*k,.46,4.8)
	center+=anchor-world(p)
	clamp_view()

func clamp_view():
	markers.clear()
	center=center.clamp(Vector2(-1510,0),Vector2(366,1280))
	queue_redraw()

func hit(p:Vector2)->int:
	for i in markers.size():
		if markers[i].has_point(p):return i
	return -1

func _input(event):
	if not visible:return
	get_viewport().set_input_as_handled()
	if event is InputEventKey and event.pressed:
		var k=Bindings.event_code(event)
		if k in [KEY_UP,KEY_DOWN]:
			choose((pick if chosen and pick>=0 else (-1 if k==KEY_DOWN else 0))+(1 if k==KEY_DOWN else -1))
		elif not event.echo:
			if k==Bindings.code("map") or k==KEY_ESCAPE:
				dismiss()
				return
			match k:
				KEY_ENTER,KEY_KP_ENTER:confirm()
				KEY_HOME:overview()
				KEY_EQUAL,KEY_KP_ADD:zoom_map(ORIGIN,1.33)
				KEY_MINUS,KEY_KP_SUBTRACT:zoom_map(ORIGIN,.75)
		queue_redraw()
	if not (event is InputEventMouse):return
	var p=(event.position-size*.5)/factor()+FRAME.size*.5
	if event is InputEventMouseMotion:
		if drag:
			if start.distance_to(p)>5:moved=true
			if moved:
				center-=world(p)-world(previous)
				clamp_view()
			previous=p
		focus_row=first+int((p.y-LIST.position.y)/57) if LIST.has_point(p) else -1
		queue_redraw()
		return
	if event is not InputEventMouseButton:return
	if not event.pressed:
		if event.button_index==MOUSE_BUTTON_LEFT and drag:
			drag=false
			if moved:return
			var id=hit(p)
			if id>=0:choose(id)
			else:
				spot=world(p)
				chosen=true
				pick=-1
				warning=""
				queue_redraw()
		return
	if event.button_index in [MOUSE_BUTTON_WHEEL_DOWN,MOUSE_BUTTON_WHEEL_UP]:
		var s=1 if event.button_index==MOUSE_BUTTON_WHEEL_UP else -1
		if p.x<450:first=clampi(first-2*s,0,NAMES.size()-ROWS)
		else:zoom_map(p,pow(1.24,s))
	elif event.button_index==MOUSE_BUTTON_RIGHT:
		chosen=false
		warning=""
		pick=-1
	elif event.button_index==MOUSE_BUTTON_LEFT:
		if CLOSE.has_point(p):dismiss()
		elif GO.has_point(p):confirm()
		elif HOME.has_point(p):overview()
		elif LIST.has_point(p):choose(first+int((p.y-LIST.position.y)/57.))
		elif Rect2(1672,772,69,59).has_point(p):zoom_map(ORIGIN,.72)
		elif Rect2(1751,772,69,59).has_point(p):zoom_map(ORIGIN,1.39)
		elif p.x>450 and p.y>109 and p.y<925:
			if event.double_click and chosen:confirm()
			else:
				start=p
				previous=p
				drag=true
				moved=false
	queue_redraw()

func text_at(x:float,y:float,msg:String,font:Font,px:int,col:Color):
	draw_string(font,Vector2(x,y),msg,HORIZONTAL_ALIGNMENT_LEFT,-1,px,col)

func box(r:Rect2,color:Color,corner:int=8):
	style.bg_color=color
	style.set_corner_radius_all(corner)
	draw_style_box(style,r)

func pin(i:int):
	var q=screen(label(i))
	markers.append(Rect2())
	if not Rect2(475,132,1360,755).has_point(q):return
	var current=pick==i
	var c=GOLD if current else WHITE
	var r=17. if current else 12.
	markers[i]=Rect2(q-Vector2.ONE*16,Vector2.ONE*32)
	draw_circle(q,r+3,INK,true,-1,true)
	draw_circle(q,r,c,true,-1,true)
	text_at(q.x-7.3,q.y+5.5,"%02d"%(i+1),NUM,16,INK)

func _draw():
	var f=factor()
	var offset=size*.5-FRAME.size*f*.5
	draw_rect(Rect2(Vector2.ZERO,size),Color("233d39"))
	draw_set_transform(offset+screen(Vector2(-1792,-256))*f,0.,Vector2(-1,1)*scale_map*f)
	draw_texture(PLAN,Vector2.ZERO)
	draw_set_transform(offset,0.,Vector2.ONE*f)
	for x in range(0,1921,96):draw_line(Vector2(x,0),Vector2(x,1080),Color(1,1,1,.026))
	for y in range(0,1081,96):draw_line(Vector2(0,y),Vector2(1920,y),Color(1,1,1,.026))
	markers.clear()
	for i in NAMES.size():pin(i)
	# Give labels space at each zoom and preserve the selected label.
	var occupied=markers.duplicate()
	var order=[pick,0,13,16,14,8,4,17,6,2,15,12,19,23]
	for i in NAMES.size():
		if not order.has(i):order.append(i)
	var drawn={}
	for i in order:
		if i<0 or drawn.has(i) or not markers[i].has_area():continue
		var q=screen(label(i))
		var title=NAMES[i][0]
		var width=CN.get_string_size(title,0,-1,18).x+18
		for anchor in [Vector2(17,-15),Vector2(-17-width,-15),Vector2(-width/2,18),Vector2(-width/2,-48)]:
			var rect=Rect2(q+anchor,Vector2(width,30))
			if not Rect2(463,120,1374,777).encloses(rect):continue
			if occupied.any(func(r):return r.intersects(rect)):continue
			box(rect,GOLD if pick==i else Color("102128e5"),5)
			text_at(rect.position.x+9,rect.position.y+22,title,CN,18,INK if pick==i else WHITE)
			occupied.append(rect.grow(3))
			markers[i]=markers[i].merge(rect)
			drawn[i]=true
			break
	var me=screen(player())
	if chosen:
		var aim=screen(spot)
		draw_dashed_line(me,aim,Color(GOLD,.65),2.,7.)
		draw_circle(aim,23.,GOLD,false,2.6,true)
		if pick<0:draw_circle(aim,5.,GOLD,true,-1,true)
	var dir=Vector2(sin(game.yaw),cos(game.yaw))
	draw_circle(me,16,INK,true,-1,true)
	draw_circle(me,22,Color(MINT,.34),true,-1,true)
	draw_colored_polygon(PackedVector2Array([me+dir*17,me+dir.rotated(2.42)*14,me-dir*6,me+dir.rotated(-2.42)*14]),MINT)
	draw_rect(Rect2(-3000,-3000,3450,6000),PANEL)
	draw_rect(Rect2(-3000,-3000,8000,3108),INK)
	draw_rect(Rect2(-3000,925,8000,3000),INK)
	text_at(67,74,"向晚",CN,44,GOLD)
	text_at(188,72,"Jilin University",SCRIPT,41,WHITE)
	text_at(501,69,"校园地图",CN,32,WHITE)
	text_at(675,67,"CENTRAL CAMPUS",NUM,23,DIM)
	box(CLOSE,Color("2a3b3f"))
	var close_text=Bindings.label("map")+"   关闭"
	text_at(CLOSE.get_center().x-CN.get_string_size(close_text,0,-1,21).x*.5,65,close_text,CN,21,WHITE)
	text_at(73,178,"快速传送",CN,27,WHITE)
	text_at(314,176,"%02d – %02d  /  %d"%[first+1,first+ROWS,NAMES.size()],NUM,21,DIM)
	draw_line(Vector2(71,201),Vector2(407,201),Color("34494a"))
	for row in ROWS:
		var i=first+row
		var y=222.+row*57.
		if i==pick or i==focus_row:box(Rect2(55,y,354,54),GOLD if i==pick else Color("233a3d"))
		text_at(78,y+35,"%02d"%(i+1),NUM,21,INK if i==pick else GOLD)
		text_at(133,y+35,NAMES[i][0],CN,21,INK if i==pick else WHITE)
	draw_rect(Rect2(419,226,3,619),Color("354547"))
	draw_rect(Rect2(419,226+first*619./NAMES.size(),3,ROWS*619./NAMES.size()),GOLD)
	text_at(73,890,"滚轮翻页    /    方向键选择",CN,18,DIM)
	for pair in [[1672,"−"],[1751,"+"]]:
		box(Rect2(pair[0],772,69,59),PANEL)
		text_at(pair[0]+24,812,pair[1],CN,27,WHITE)
	box(HOME,PANEL)
	text_at(1670,876,"全图   HOME",CN,21,WHITE)
	var north=Vector2(1773,196)
	draw_circle(north,39,PANEL,true,-1,true)
	text_at(1767,185,"N",NUM,19,WHITE)
	draw_colored_polygon(PackedVector2Array([north+Vector2(-3,-6),north+Vector2(-7,24),north+Vector2(3,14),north+Vector2(17,17)]),GOLD)
	var m=100 if scale_map<1.5 else 25
	draw_line(Vector2(500,878),Vector2(500+m*scale_map,878),WHITE,3.)
	text_at(500,866,str(m)+" m",NUM,19,WHITE)
	var title=NAMES[pick][0] if pick>=0 else "自选位置"
	text_at(68,988,"目的地" if chosen else "当前位置",CN,18,DIM)
	text_at(68,1031,title if chosen else game.hud.ZONES[game.hud.zone][2] if game.hud.zone>=0 else "中心校区",CN,28,GOLD if chosen else WHITE)
	if chosen:text_at(340,1030,"%d m"%roundi(player().distance_to(spot)),NUM,27,MINT)
	text_at(504,991,"点击地图选点    /    拖动平移    /    滚轮缩放    /    右键取消",CN,20,WHITE)
	text_at(504,1029,warning if warning else "传送到附近可通行的地面，骑行时单车同行",CN,20,GOLD if warning else DIM)
	box(GO,GOLD if chosen else Color("30454a"))
	text_at(1547,1005,"ENTER    确认传送",CN,25,INK if chosen else DIM)
