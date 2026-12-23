extends Control
## Drawn at 1920×1080 reference size. The plan is the same projection as
## the surface survey, rotated around the player rather than the cursor.
const Bindings=preload("res://ui/bindings.gd")
const CN=preload("res://ui/han.ttf")
const NUM=preload("res://ui/barlowcondensed.ttf")
const SCRIPT=preload("res://ui/yellowtail.ttf")
const CODE=preload("res://street/scan.png")
const PAPER=Color("fffaf0")
const SUN=Color("ffcc73")
const MINT=Color("71e5cf")
const INK=Color("101b22")
const GLASS=Color(.024,.054,.074,.82)
const SHADE=Color(0.,.024,.045,.8)
const FIELD=[-325.4,717.,"中心运动场","Athletics Field"]
const ZONES=[
	[1,20,"西北门","Northwest Gate"],[0,117,"鼎新楼","Dingxin Hall"],
	[0,290,"鼎新广场","Dingxin Square"],[70,416,"鼎新南广场","South Lawn"],[-87,385,"鼎新南广场","South Lawn"],[8,440,"鼎新花园","South Gardens"],
	[207,412,"李四光楼","Li Siguang Hall"],[-283,223,"北苑","North Village"],
	[71,710,"南清湖","South Qing Lake"],[78,599,"北清湖","North Qing Lake"],[61,643,"清湖桥","Qing Lake Bridge"],
	[157,690,"宋治平体育馆","Sports Center"],[152,877,"敬信楼","Jingxin Hall"],
	FIELD,[-103,655,"运动场","Playing Fields"],
	[-325,908,"日新楼","Rixin Hall"],[-210,1086,"南苑","South Village"],
	[-1068,1024,"五月花广场","Mayflower Plaza"],[-1360,1216,"东门","East Gate"],
	[-1162,875,"唐敖庆楼","Tang Aoqing Hall"],[-913,1081,"中心图书馆","Central Library"],
	[-903,796,"逸夫教学楼","Yifu Hall"],[-664,714,"逸夫图书馆","Yifu Library"],
	[-606,954,"法学楼","School of Law"],[-630,864,"吕振羽楼","Lü Zhenyu Hall"],
	[-570,1151,"匡亚明楼","Kuang Yaming Hall"],[-703,1172,"王湘浩楼","Wang Xianghao Hall"],
	[-940,1204,"第三教学楼","Lecture Hall III"],[-1056,1236,"东荣大厦","Dongrong Tower"],
	[-307.6,246.68,"基础园餐厅","Jichuyuan"],[-464.33,692.12,"鸿鹄餐厅","Honghu"],
	[-418,791,"翔远餐厅","Xiangyuan"],[-454,765,"鹏程餐厅","Pengcheng"],
	[-89,900,"湖畔餐厅","Hupan"],[-445,932,"中心体育馆","Gymnasium"],
	[-828,602,"北门","North Gate"],[-819,697,"外语楼","Foreign Languages"],
	[-544,628,"晨园","Chen Garden"],[-769,761,"萃文教学楼","Cuiwen Hall"],
	[-1365,1071,"晏湖","Yan Lake"],[-532,751,"文苑","Wenyuan"],
	[-906,676,"麦克德尔米德实验室","MacDiarmid Laboratory"],[-96,225,"鼎新图书馆","Dingxin Library"],
	[203,993,"西南门","Southwest Gate"]]
var game
var instruments=preload("res://ui/flight_hud.gd").new()
var chart:=TextureRect.new()
var radar:=ShaderMaterial.new()
var dial:=Control.new()
var radius:=105.
var base:=Vector2.ZERO
var span:=93.
var east:Vector2
var back:Vector2
var point:Vector2
var zones:=ZONES.duplicate()
var residence_end:=ZONES.size()
var zone:=1
var zone_timer:=0.
var prompt:=0.
var stamp:=0.
var style:=StyleBoxFlat.new()
func _ready():
	# The southern and northern residences span several hundred metres.
	# Keep the address close to each door instead of stretching a single
	# neighbourhood label across the adjacent teaching courts.
	var gardens={"北苑":"Beiyuan","南苑":"Nanyuan","文苑":"Wenyuan"}
	for entry in game.atlas.NAMES:
		var name_cn:String=entry[0]
		if name_cn.length()!=5 or not name_cn.ends_with("公寓"):continue
		var num="一二三四五六七八九".find(name_cn[2])+1
		var label="%s %d"%[gardens[name_cn.left(2)],num]
		zones.append([entry[3],entry[4],name_cn,label])
	# Append after the mapped residences to preserve every existing zone ID.
	residence_end=zones.size()
	zones.append([-229,883,"莘子园餐厅","Shenziyuan"])
	zones.append([-411,839,"中国银行","Bank of China"])
	zones.append([135,224,"鼎新大讲堂","Dingxin Auditorium"])
	zones.append([-530,956,"中心体育馆东侧花园","Gymnasium Garden"])
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter=Control.MOUSE_FILTER_IGNORE
	chart.texture=preload("res://ui/plan.png")
	chart.expand_mode=TextureRect.EXPAND_IGNORE_SIZE
	chart.size=Vector2.ONE*radius*2.
	chart.mouse_filter=Control.MOUSE_FILTER_IGNORE
	radar.shader=preload("res://ui/radar.gdshader")
	chart.material=radar
	add_child(chart)
	add_child(dial)
	dial.mouse_filter=Control.MOUSE_FILTER_IGNORE
	dial.draw.connect(draw_dial)
func _process(dt):
	if not visible:return
	stamp+=dt
	chart.visible=not game.flight.active and not (game.session and game.session.weapons and game.session.weapons.scoped())
	dial.visible=chart.visible
	var p:Vector3=game.cam.position if game.flight.active else game.avatar.position
	point=Vector2(p.x,-p.z)
	var y:float=game.yaw
	east=Vector2(cos(y),sin(y))
	back=Vector2(sin(y),-cos(y))
	base=Vector2(184.,size.y-167.)
	span=lerpf(span,94.+absf(game.speed)*4.8,1.-exp(-dt*3.5))
	radar.set_shader_parameter("center",point+Vector2(1792,256))
	radar.set_shader_parameter("dir_right",east)
	radar.set_shader_parameter("dir_back",back)
	radar.set_shader_parameter("span",span)
	chart.position=base-Vector2.ONE*radius
	zone_timer+=dt
	var found=zone_at(point)
	if found!=zone:
		zone=found
		zone_timer=0.
	prompt=move_toward(prompt,1. if game.near else 0.,dt*6.5)
	queue_redraw()
	dial.queue_redraw()

func zone_at(p:Vector2)->int:
	# Use the fenced footprint, including its four 12 m corner cuts. The
	# dining halls across the road are closer than midfield to the east seats.
	var offset:=(p-Vector2(FIELD[0],FIELD[1])).rotated(deg_to_rad(10.4))
	var field:=(offset-Vector2(4.,0.)).abs()
	if field.x<=64. and field.y<=93. and field.x+field.y<=145.:
		return ZONES.find(FIELD)
	var closest:=252.
	var found:=-1
	for i in zones.size():
		var a=zones[i]
		var dist=p.distance_to(Vector2(a[0],a[1]))-(6. if zone==i else 0.)
		if i>=ZONES.size() and i<residence_end:
			if dist>33.:continue
			dist-=34.
		if dist<closest:
			found=i
			closest=dist
	return found

func txt(at:Vector2,label:String,font:Font,px:int,c:Color,align=0,sh:=true):
	if align!=0:at.x-=font.get_string_size(label,HORIZONTAL_ALIGNMENT_LEFT,-1,px).x*(.5 if align==1 else 1.)
	if sh:
		draw_string(font,at+Vector2(1,3),label,HORIZONTAL_ALIGNMENT_LEFT,-1,px,Color(0,0,0,.64*c.a))
		draw_string_outline(font,at,label,HORIZONTAL_ALIGNMENT_LEFT,-1,px,3,Color(.02,.04,.07,.51*c.a))
	draw_string(font,at,label,HORIZONTAL_ALIGNMENT_LEFT,-1,px,c)

func box(at:Vector2,dim:Vector2,c:Color,r:int):
	style.bg_color=c
	style.set_corner_radius_all(r)
	draw_style_box(style,Rect2(at,dim))

func draw_dial():
	var v=base
	dial.draw_arc(v,radius,0,TAU,104,Color(1,1,1,.52),2.,true)
	dial.draw_arc(v,radius+6.,0,TAU,104,Color(.012,.028,.04,.78),8.,true)
	dial.draw_arc(v,radius+6.,PI*.52,PI*.94,36,MINT,5.,true)
	dial.draw_arc(v,radius+6.,PI*.19,PI*.48,27,SUN,5.,true)
	var n=Vector2(.257,-.967)
	var north=v+Vector2(east.dot(n),back.dot(n))*(radius+4.)
	dial.draw_circle(north,14,INK,true,-1,true)
	dial.draw_string(NUM,north+Vector2(-5.7,6.2),"N",0,-1,19,PAPER)
	var tri=PackedVector2Array([v+Vector2(0,-14),v+Vector2(10,10),v+Vector2(0,6),v+Vector2(-10,10)])
	if game.session and game.session.d.destination!="":
		var target:Vector2=game.session.supply.routing() if game.session.supply else game.session.d.target
		var delta:Vector2=target-point
		var pin:Vector2=v+Vector2(east.dot(delta),back.dot(delta)).limit_length(span*.88)*radius/span
		dial.draw_circle(pin,9.,INK,true,-1.,true)
		dial.draw_circle(pin,6.,MINT,true,-1.,true)
	if game.session and game.session.alert_level()>0:
		for person in game.session.patrol.positions(true):
			var offset:Vector2=Vector2(person.x,-person.z)-point
			if offset.length()>span:continue
			var alert:Vector2=v+Vector2(east.dot(offset),back.dot(offset))*radius/span
			dial.draw_circle(alert,7.,INK,true,-1.,true)
			dial.draw_circle(alert,5.,Color("ff795b"),true,-1.,true)
	dial.draw_colored_polygon(tri,PAPER)
	tri.append(tri[0])
	dial.draw_polyline(tri,INK,2.3,true)

func _draw():
	if game.session and game.session.weapons and game.session.weapons.scoped():return
	if game.flight.active:
		instruments.draw(self)
		return
	instruments.edge(self)
	var w=size.x
	var h=size.y
	var right=w-69.
	var ride=game.mode=="ride"
	var map_text=Bindings.label("map")+"  地图"
	var map_width=maxf(103.,CN.get_string_size(map_text,0,-1,19).x+28.)
	box(Vector2(184.-map_width*.5,h-46),Vector2(map_width,33),GLASS,9)
	txt(Vector2(184,h-22),map_text,CN,19,PAPER,1,false)
	draw_circle(base,119.,Color(0,0,0,.21),true,-1,true)
	draw_circle(base,113.,GLASS,true,-1,true)
	if game.session and game.session.phone_open():return
	var climate=game.climate
	if climate:
		var mins:=floori(climate.hour*60.+.00001)%1440
		var season:String=["春","夏","秋","冬"][climate.season]
		var weather:String=["晴","雨","雪"][climate.weather]
		var ink:Color=[Color("ffb7b1"),MINT,SUN,Color("bde6ff")][climate.season]
		box(Vector2(right-229,46),Vector2(235,51),GLASS,24)
		draw_circle(Vector2(right-203,72),5.,ink,true,-1.,true)
		txt(Vector2(right-185,81),season+"  ·  "+weather,CN,22,PAPER,0,false)
		draw_line(Vector2(right-99,61),Vector2(right-99,83),Color(1,1,1,.42),1.2)
		txt(Vector2(right-17,82),"%02d:%02d"%[mins/60,mins%60],NUM,31,PAPER,2,false)
	var camera_hint:=Bindings.label("photo")+"  摄影"
	var camera_width:=CN.get_string_size(camera_hint,0,-1,18).x+30.
	box(Vector2(right+6.-camera_width,107),Vector2(camera_width,35),GLASS,16)
	txt(Vector2(right-9.,131),camera_hint,CN,18,PAPER,2,false)
	var book_hint=Bindings.label("folio")+"  手册"
	var bw=CN.get_string_size(book_hint,0,-1,18).x+31.
	var edge=right-camera_width-5.
	box(Vector2(edge-bw,107),Vector2(bw,35),GLASS,16)
	txt(Vector2(edge-15.,131),book_hint,CN,18,SUN if game.folio.journal.unread else PAPER,2,false)
	var pilot:=Bindings.label("flight")+"  无人机"
	var pilot_width:=CN.get_string_size(pilot,0,-1,18).x+31.
	var slot=edge-bw-11.
	box(Vector2(slot-pilot_width,107),Vector2(pilot_width,35),GLASS,16)
	txt(Vector2(slot-15,131),pilot,CN,18,MINT,2,false)
	if game.folio.journal.unread:draw_circle(Vector2(edge-5,111),4.5,SUN)
	if not game.session and game.folio.journal.unread and game.folio.journal.pages.is_empty() and game.clock<15.:
		var fade=smoothstep(2.,2.6,game.clock)*(1.-smoothstep(13.,15.,game.clock))
		var corner=Vector2(right-268.,160.-(1.-fade)*9.)
		box(corner,Vector2(274,68),Color(GLASS,fade*.81),10)
		var envelope=corner+Vector2(19,21)
		draw_rect(Rect2(envelope,Vector2(39,26)),Color(SUN,fade),false,2.,true)
		draw_polyline(PackedVector2Array([envelope,envelope+Vector2(19.5,15),envelope+Vector2(39,0)]),Color(SUN,fade),2.,true)
		txt(corner+Vector2(77,29),"来自清湖的信",CN,21,Color(PAPER,fade),0,false)
		txt(corner+Vector2(77,54),"按 "+Bindings.label("folio")+" 拆开第一封信",CN,17,Color(SUN,fade),0,false)
	var loc=zones[zone] if zone>=0 else [0,0,"中心校区","South Campus"]
	if ride:
		txt(Vector2(right-84,h-93),"%02d"%roundi(absf(game.speed)*3.6),NUM,86,PAPER,2)
		txt(Vector2(right,h-96),"KM/H",NUM,28,SUN,2)
		txt(Vector2(right,h-56),loc[2]+"    ·    "+Bindings.label("interact")+"  下车",CN,23,PAPER,2)
		draw_line(Vector2(right-200,h-82),Vector2(right,h-82),GLASS,5.)
		draw_line(Vector2(right-200,h-82),Vector2(right-199+absf(game.speed)*20.5,h-82),SUN,4.)
	else:
		var opacity=clampf(.43+smoothstep(.0,.4,zone_timer)*.57,.43,1.)
		var py=h-100.+12.*(1.-opacity)
		txt(Vector2(right,py),loc[3],SCRIPT,67,Color(PAPER,opacity),2)
		txt(Vector2(right,py+44.),"吉林大学    /    "+loc[2],CN,24,Color(SUN,opacity),2)
	if game.session and game.session.weapons and (game.session.weapons.aligned() or game.session.weapons.wheel):return
	var context:bool=game.session!=null and not game.session.actions.is_empty()
	if not context and game.doorway!="" and game.mode=="walk":
		draw_action(Vector2(w*.5,h-156.),"进入"+game.doorway,false)
	elif not context and game.near and (not game.session or (game.near.kind=="bike" and not game.session.carrying())):
		var s=game.near
		var target=s.pos()+Vector3.UP*(1.31 if s.is_bike else 1.09)
		if not game.cam.is_position_behind(target):
			var rel=game.cam.unproject_position(target)/get_viewport_rect().size
			var here=rel*size
			if Rect2(Vector2(115,110),size-Vector2(230,190)).has_point(here):
				draw_action(here+Vector2(0,-24.-sin(stamp*2.)*3.),"扫码骑行" if s.is_bike else "坐下",s.is_bike)
			else:draw_action(Vector2(w*.5,h-156.),"扫码骑行" if s.is_bike else "坐下",s.is_bike)
		else:draw_action(Vector2(w*.5,h-156.),"扫码骑行" if s.is_bike else "坐下",s.is_bike)
	if game.mode=="scan":scan_card(w,h,game.phase)
	var tip=""
	if game.message_time>0:tip=game.message
	elif not context and game.mode=="walk" and not game.near and game.greet_ready:
		tip=Bindings.label("interact")+"    向天鹅打招呼"
	elif game.mode=="sit" and game.phase>=.97:tip=Bindings.label("interact")+"    起身"
	elif game.mode=="approach":tip=Bindings.label("interact")+"    取消"
	elif ride and game.clock<19.:
		tip="%s  加速     %s  减速 / 倒车     %s %s  转向     %s  刹车"%[
			Bindings.label("forward"),Bindings.label("backward"),Bindings.label("left"),
			Bindings.label("right"),Bindings.label("brake")]
	elif game.mode=="walk" and game.clock<10.:
		tip="%s %s %s %s  移动     %s  跑步     鼠标  环视"%[
			Bindings.label("forward"),Bindings.label("left"),Bindings.label("backward"),
			Bindings.label("right"),Bindings.label("run")]
		if game.session:tip+="     "+Bindings.label("brake")+"  短跳"
	if not game.headless_test and Input.mouse_mode==Input.MOUSE_MODE_VISIBLE:tip="单击画面继续环视"
	if tip:
		var space=CN.get_string_size(tip,0,-1,22).x
		box(Vector2(w*.5-space*.5-23,h-89),Vector2(space+46.,49),Color(.024,.048,.063,.68),24)
		txt(Vector2(w*.5,h-56),tip,CN,22,PAPER,1,false)

func draw_action(center:Vector2,label:String,bike:bool):
	var color=SUN if bike else MINT
	var key_name=Bindings.label("interact")
	var key_size=28 if key_name.length()==1 else 21
	var key_width=maxf(43.,CN.get_string_size(key_name,0,-1,key_size).x+17.)
	var breadth=ceilf(CN.get_string_size(label,0,-1,26).x)+45.+key_width
	var left=center-Vector2(breadth*.5,32.)
	box(left+Vector2(0,3),Vector2(breadth,63),Color(0,0,0,.195),15)
	box(left,Vector2(breadth,63),GLASS,15)
	box(left+Vector2(10,10),Vector2(key_width,43),color,10)
	txt(left+Vector2(10.+key_width*.5,31.+key_size*.37),key_name,CN,key_size,INK,1,false)
	txt(left+Vector2(key_width+25.,41),label,CN,26,PAPER,0,false)
	draw_circle(center+Vector2(0,46),6.,INK,true,-1,true)
	draw_circle(center+Vector2(0,46),3.9,color,true,-1,true)

func scan_card(w:float,h:float,t:float):
	var k=smoothstep(.03,.227,t)*(1.-smoothstep(.81,.98,t))
	var center=Vector2(w+210.-k*472.,h*.521)
	var at=center-Vector2(163.,235.)
	box(at+Vector2(3,9),Vector2(326,470),Color(0,0,0,.25),43)
	box(at-Vector2.ONE*3,Vector2(332,476),Color("849295"),46)
	box(at,Vector2(326,470),Color("0c171f"),43)
	box(at+Vector2(126,15),Vector2(74,8),Color("29343c"),5)
	txt(at+Vector2(28,65),"JLU   /   GO",NUM,34,SUN,0,false)
	txt(at+Vector2(296,64),"共享单车",CN,21,PAPER,2,false)
	box(at+Vector2(28,94),Vector2(270,270),PAPER,22)
	draw_texture_rect(CODE,Rect2(at+Vector2(41,107),Vector2(244,244)),false)
	var ok=t>=.64
	var done=smoothstep(.14,.64,t)
	var scan_y=at.y+109.+done*234.
	if not ok:
		draw_line(Vector2(at.x+33,scan_y),Vector2(at.x+293,scan_y),Color(.12,.82,.73,.23),15.)
		draw_line(Vector2(at.x+33,scan_y),Vector2(at.x+293,scan_y),Color("14b28d"),4.)
	txt(at+Vector2(163,416),"解锁成功" if ok else "正在扫码  ·  %d%%"%roundi(done*100.),CN,25,MINT if ok else PAPER,1,false)
	box(at+Vector2(100,443),Vector2(126,5),Color("6d797d"),3)
