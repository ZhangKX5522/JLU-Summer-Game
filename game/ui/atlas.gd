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
const Doors=preload("res://interiors/doors.gd")
const Book=preload("res://after/contacts.gd")
const SWITCH=Rect2(667,29,182,54)
const LAYERS=["全部委托","校园市集","载物助力车","低速器材车"]
const INDOORS=7
const GROUPS=["全部","教学","宿舍","餐饮","运动","风景","校门","室内"]
# IDs are stable across filters. Map pins and keyboard input both index NAMES.
var group:=0
var places:Array[int]=[]
# These IDs are local to a filtered snapshot. Campaign time is paused on
# the map. Sample the actual vehicle poses again on each visit.
var activity:=false
var cards:Array[Dictionary]=[]
var switch_hover:=false
var texts:Dictionary={}
var group_hover:=-1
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
	["第三教学楼",-966,1169,-957,1186],["日新楼",-336.41,848.32,-333.13,868.41],["西北门",16,24,0,34],
	["基础园餐厅",-291.9,247.,-307.6,246.68],["鸿鹄餐厅",-466.61,678.35,-464.33,692.12],
	["翔远餐厅",-423,825,-417.4,794.6],["鹏程餐厅",-470,763,-447.4,763.1],
	["匡亚明楼",-590,1115,-570,1151],["王湘浩楼",-701.2,1128.43,-703,1172],
	["鼎新南广场西侧环凳",68.6,412.6,70.25,415.8],["鼎新南广场东侧环凳",-84,383.5,-87,385.5],
	["唐敖庆楼",-1124.,929.,-1162.,875.],["晏湖",-1336.,1118.,-1364.,1069.],
	["逸夫图书馆",-654.,764.,-660.,732.],["法学楼",-641.,960.,-611.,955.],
	["法学图书馆",-578.,949.,-595.,952.],["吕振羽楼",-665.,864.,-634.,859.],
	["东荣大厦",-1096.,1129.,-1070.,1169.],["麦克德尔米德实验室",-868.,720.,-897.,700.],
	["鼎新图书馆",-116.,224.,-87.,224.],["鼎新南门",0.,286.,0.,236.],
	["逸夫教学楼南广场",-887.,849.,-895.,814.],["北苑篮球场",-322.,595.,-330.,577.],
	["北苑小球场",-265.,567.,-296.,568.],["北清湖栈道",123.51,574.24,84.,599.],
	["清湖题名石",70.5,785.55,69.49,781.35],["清湖水榭",87.6,650.,95.,649.],
	["西南门",206.,993.,215.,991.],["五月花喷泉",-1057.9,1038.8,-1067.8,1023.84],
	["唐敖庆楼东翼",-1181.,946.,-1203.,965.],["唐敖庆楼西翼",-1085.,885.,-1068.,872.],
	["法学楼B座",-599.,1050.,-603.,1028.],["逸夫报告厅",-704.,737.,-685.,733.],
	["鼎新楼旗台",11.,127.,0.,136.],["晏湖西岸",-1295.,1028.,-1354.,1068.],
	["敬信楼北门",112.,813.,116.5,823.5],
	# Residential entrances
	["北苑一公寓",-346.9,440.87,-347.14,432.87],
	["北苑二公寓",-354.0,153.05,-354.0,145.05],
	["北苑三公寓",-181.46,369.29,-192.16,369.08],
	["北苑四公寓",-189.72,94.47,-197.71,94.66],
	["南苑一公寓",-313.85,968.07,-312.69,974.87],
	["南苑二公寓",-205.01,946.49,-203.94,954.42],
	["南苑三公寓",-298.39,1063.41,-296.82,1071.25],
	["南苑四公寓",-172.84,1043.01,-171.39,1050.87],
	["南苑五公寓",-272.45,1156.78,-271.59,1161.70],
	["南苑六公寓",149.21,1014.72,153.33,1021.58],
	["南苑七公寓",-65.78,1002.29,-68.54,994.78],
	["南苑八公寓",-70.66,1009.95,-69.86,1013.61],
	["南苑九公寓",20.82,972.11,22.66,979.89],
	["文苑一公寓",-583.54,669.34,-582.26,677.24],
	["文苑二公寓",-575.14,718.64,-573.86,726.54],
	["文苑三公寓",-566.74,767.94,-565.46,775.84],
	["文苑四公寓",-558.34,817.24,-557.06,825.14],
	["文苑五公寓",-531.54,661.08,-530.26,668.98],
	["文苑六公寓",-523.14,710.38,-521.86,718.28],
	["文苑七公寓",-514.74,759.68,-513.46,767.58],
	["文苑八公寓",-506.34,808.98,-505.06,816.88],
	["文苑九公寓",-519.82,851.0,-518.43,858.88],
	["王湘浩楼东门",-746.83,1179.86,-731.96,1177.24],
	["敬信楼 EMBA 教育中心",126.10,807.51,132.46,816.49],
	["晏湖题名石",-1319.49,1117.77,-1321.05,1111.74],
	["莘子园餐厅",-238.33,833.6,-235.54,849.0],
	["鼎新大讲堂",154.,224.,122.,224.],
	["中心体育馆东侧花园",-525.,968.85,-525.,957.],
]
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
var supplies:Dictionary={}
var style=StyleBoxFlat.new()

func category(i:int)->int:
	var title:String=NAMES[i][0]
	if "公寓" in title or title.ends_with("舍"):return 2
	if "餐厅" in title:return 3
	if title.ends_with("体育馆") or title in ["中心运动场","足球训练场","篮球场","北苑篮球场","北苑小球场"]:return 4
	if title in ["东门","北门","西北门","西南门"]:return 6
	if title in ["中心体育馆东侧花园","北清湖","清湖桥","南清湖","晨园","晏湖","鼎新南门","北清湖栈道","清湖水榭","五月花喷泉","鼎新楼旗台"] or title.ends_with("广场") or title.ends_with("环凳") or title.ends_with("题名石"):return 5
	return 1

func _available()->bool:
	return game.session and game.session.community and not game.flight.active

func _switch_key()->Key:
	# Preserve a custom C map binding, including C to close.
	return KEY_X if Bindings.code("map")==KEY_C else KEY_C

func _toggle():
	activity=not activity
	drag=false
	filter_places(0)
	_district()

func _district():
	if not activity and game.session and game.session.d.dispatch.focus and not game.flight.active:
		var district:=Vector2(-311.,742.)
		if Rect2(district-Vector2(241,134),Vector2(482,268)).has_point(player()):
			center=district
			scale_map=2.52

func _categories()->Array:
	return LAYERS if activity else GROUPS

func group_tab(i:int)->Rect2:
	if activity:return Rect2(886.+i*203.,29.,193.,54.)
	return Rect2(885.+i*102.,29.,92.,54.)

func _activity_points():
	var state:Dictionary=game.session.d.community
	if group<2:
		for id in Book.PEOPLE.size():
			var shop:=id in Book.STORE
			if group==1 and not shop:continue
			var row:Dictionary=Book.PEOPLE[id]
			var job:String=Book.JOB[row.kind]
			var due:bool=state.receipts.get(id,0)==game.session.d.day
			var badge:String="进行中" if state.job==id else "已完成" if due else job
			var pay:="基础报酬 %d 币"%Book.PAY[row.kind]
			if due:pay="今日已完成"
			elif state.club==row.kind:pay+="  社员 +6"
			var hint:String="%s    /    %s    ·    %s    /    %s"%[Book.ROLE[row.kind],job,row.title,pay]
			if shop:hint+="    /    市集"
			cards.append({"at":row.at,"title":Book.tag(id),"label":row.place,"hint":hint,
				"badge":badge,"tone":GOLD if state.job==id else DIM if due else MINT if shop else WHITE})
	elif game.trip and game.trip.fleet:
		var fleet=game.trip.fleet
		var kind:="assist" if group==2 else "cart"
		for id in fleet.all:
			if fleet.all[id].kind!=kind:continue
			var serial:int=fleet.serial(id)
			var p:Vector3=fleet.position_of(id)
			if not p.is_finite():continue
			var data:Dictionary=fleet.records[id]
			var badge:="%d%%"%roundi(data.energy)
			var at:=Vector2(p.x,-p.z)
			var title:="%s · %02d 号"%[fleet.station(id),serial]
			var loan:String={"free":"可借用","signed":"已登记","taken":"未登记"}[data.loan]
			var status:="%s    /    %s    /    电量 %s    /    车损 %d%%"%[LAYERS[group],loan,badge,roundi(data.damage)]
			# Do not imply that a relocated vehicle is still at its rack.
			if fleet.RACKS[id].distance_to(p)>14.:
				title=("%s · %02d 号"%["助力车" if group==2 else "器材车",serial])
				status+="    /    已离开"+fleet.station(id)
			cards.append({"at":at,"title":title,"label":title,"badge":badge,
				"tone":MINT if data.energy>=20. else GOLD,"hint":status})
	var origin:=player()
	cards.sort_custom(func(a,b):return origin.distance_squared_to(a.at)<origin.distance_squared_to(b.at))
	for i in cards.size():places.append(i)

func _name(i:int)->String:
	return cards[i].title if activity else NAMES[i][0]

func filter_places(index:int):
	group=posmod(index,_categories().size())
	places.clear()
	cards.clear()
	supplies.clear()
	if activity:_activity_points()
	else:
		for i in NAMES.size():
			if group==0 or category(i)==group or (group==INDOORS and Doors.SITES.has(NAMES[i][0])):places.append(i)
	first=0
	focus_row=-1
	group_hover=-1
	chosen=false
	pick=-1
	warning=""
	overview()
	queue_redraw()

func _ready():
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter=Control.MOUSE_FILTER_IGNORE
	texture_filter=CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	hide()

func player()->Vector2:
	var eye:Vector3=game.cam.position if game.flight.active else game.avatar.position
	return Vector2(eye.x,-eye.z)

func show_chart():
	if game.flight.active:game.flight.hover()
	was_captured=Input.mouse_mode==Input.MOUSE_MODE_CAPTURED
	Input.mouse_mode=Input.MOUSE_MODE_VISIBLE
	game.request=false
	if game.audio:game.audio.pause_motion(true)
	drag=false
	chosen=false
	pick=-1
	first=0
	focus_row=-1
	switch_hover=false
	activity=_available() and game.session.d.community.focus and not game.session.d.dispatch.focus and game.session.d.race==""
	filter_places(0)
	_district()
	show()
	queue_redraw()

func dismiss():
	drag=false
	hide()
	if game.audio:game.audio.pause_motion(false)
	if was_captured:Input.mouse_mode=Input.MOUSE_MODE_CAPTURED

func overview():
	texts.clear()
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
	if activity:return cards[i].at
	# In the campaign a marker on a building should lead to its actual door.
	if group==INDOORS or (game.session and Doors.SITES.has(NAMES[i][0])):
		return Doors.threshold(Doors.SITES[NAMES[i][0]])
	return Vector2(NAMES[i][1],NAMES[i][2])

func choose(i:int):
	if places.is_empty():return
	var id=posmod(i,cards.size() if activity else NAMES.size())
	if not places.has(id):filter_places(0)
	pick=id
	spot=label(pick)
	chosen=true
	var pos=places.find(pick)
	first=clampi(first,pos-ROWS+1,pos)
	warning=""
	# Separate nearby destinations when selecting from the list.
	var resolve=maxf(1.32,scale_map) if activity else scale_map
	for other in places:
		if other!=pick:resolve=maxf(resolve,minf(3.25,39./maxf(1.,spot.distance_to(label(other)))))
	if resolve>scale_map+.02 or not Rect2(503,170,1220,625).has_point(screen(spot)):
		scale_map=resolve
		texts.clear()
		center=spot
		markers.clear()
	queue_redraw()

func confirm():
	if not chosen:
		warning="请先选择地图位置或地标"
	elif game.boundary.distance_out(Vector3(spot.x,0,-spot.y))>game.boundary.BEGIN:
		warning="该位置在校园范围外"
	elif game.session:
		if game.session.d.race!="":
			warning="清湖计时中，右键结束计时后可标路"
		else:
			game.session.d.target=spot
			var name_at_spot:String=_name(pick) if pick>=0 else "地图标记"
			if pick<0 and game.session.supply:
				var task=game.session.supply
				var index:int=(task.DEPOTS+task.GATES).find(spot)
				if index>=0:name_at_spot=task.place_name(index)
			game.session.d.destination=name_at_spot
			game.session.changed()
			dismiss()
	else:
		var look=game.flight.yaw if game.flight.active else game.yaw
		if pick>=0:
			var direction=Vector2(NAMES[pick][3],NAMES[pick][4])-spot
			look=atan2(-direction.x,direction.y)
			# Compose small inscriptions to the right of the player.
			if NAMES[pick][0].ends_with("题名石"):look+=.35
		if pick>=0 and group==INDOORS:look=deg_to_rad(Doors.SITES[NAMES[pick][0]][4])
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
	texts.clear()
	markers.clear()
	center=center.clamp(Vector2(-1510,0),Vector2(366,1280))
	queue_redraw()

func hit(p:Vector2)->int:
	var winner=-1
	var nearest=INF
	for i in markers.size():
		if not markers[i].has_point(p):continue
		var d=p.distance_squared_to(markers[i].get_center())
		if d<nearest:
			winner=i
			nearest=d
	if winner>=0:return winner
	for i in texts:
		if texts[i].has_point(p):return i
	return -1

func _input(event):
	if not visible:return
	get_viewport().set_input_as_handled()
	if event is InputEventKey and event.pressed:
		var k=Bindings.event_code(event)
		if k in [KEY_UP,KEY_DOWN,KEY_PAGEUP,KEY_PAGEDOWN] and not places.is_empty():
			var step_size=ROWS if k in [KEY_PAGEUP,KEY_PAGEDOWN] else 1
			var delta=step_size if k in [KEY_DOWN,KEY_PAGEDOWN] else -step_size
			var row=places.find(pick)
			if row<0:row=-delta if delta>0 else -1-delta
			choose(places[posmod(row+delta,places.size())])
		elif k==KEY_TAB and not event.echo:
			filter_places(group+(-1 if event.shift_pressed else 1))
		elif not event.echo:
			if k==Bindings.code("map") or k==KEY_ESCAPE:
				dismiss()
				return
			if k==_switch_key() and _available():
				_toggle()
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
		var row=first+int((p.y-LIST.position.y)/57)
		focus_row=places[row] if LIST.has_point(p) and row<places.size() else -1
		group_hover=-1
		switch_hover=_available() and SWITCH.has_point(p)
		for i in _categories().size():
			if group_tab(i).has_point(p):group_hover=i
		queue_redraw()
		return
	if event is not InputEventMouseButton:return
	if not event.pressed:
		if event.button_index==MOUSE_BUTTON_LEFT and drag:
			drag=false
			if moved:return
			for at in supplies:
				if supplies[at].has_point(p):
					spot=at
					chosen=true
					pick=-1
					warning=""
					queue_redraw()
					return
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
		if p.x<450:first=clampi(first-2*s,0,maxi(places.size()-ROWS,0))
		else:zoom_map(p,pow(1.24,s))
	elif event.button_index==MOUSE_BUTTON_RIGHT:
		chosen=false
		warning=""
		pick=-1
		if game.session:
			if game.trip and game.session.d.race!="":
				game.trip.cancel_race()
			else:
				game.session.d.destination=""
				game.session.changed()
	elif event.button_index==MOUSE_BUTTON_LEFT:
		if SWITCH.has_point(p) and _available():
			_toggle()
			return
		for i in _categories().size():
			if group_tab(i).has_point(p):
				filter_places(i)
				return
		if CLOSE.has_point(p):dismiss()
		elif GO.has_point(p):confirm()
		elif HOME.has_point(p):overview()
		elif LIST.has_point(p):
			var row=first+int((p.y-LIST.position.y)/57.)
			if row<places.size():choose(places[row])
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

func _pin_space(q:Vector2)->bool:
	return Rect2(475,132,1360,755).has_point(q) and not Rect2(1650,750,193,173).has_point(q) and not Rect2(1716,139,114,114).has_point(q)

func pin(i:int):
	var q=screen(label(i))
	if not _pin_space(q):return
	if activity:
		# At the player's feet, use a short leader instead of painting the
		# pin under the arrow. Hit testing uses its displayed position;
		# navigation always resolves the contact's actual survey point.
		var me:=screen(player())
		if q.distance_squared_to(me)<40.*40.:
			var offsets:=[Vector2.DOWN,Vector2.RIGHT,Vector2.LEFT,Vector2.UP]
			for direction in offsets:
				var shifted:Vector2=me+direction*49.
				if not _pin_space(shifted):continue
				if markers.any(func(r):return r.has_area() and r.get_center().distance_squared_to(shifted)<1024.):continue
				draw_line(q,shifted,Color(MINT,.8),2.,true)
				q=shifted
				break
	# Dense groups expand on selection or zoom.
	if pick!=i and markers.any(func(r):return r.has_area() and r.get_center().distance_squared_to(q)<921.):return
	var current=pick==i
	var c=GOLD if current else cards[i].tone if activity else WHITE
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
	markers.resize(cards.size() if activity else NAMES.size())
	texts.clear()
	var priority=[pick] if activity else [pick,0,32,33,13,16,14,8,4,17,6,2,15,12,19,23,34,35,37,38]
	for i in places:
		if not priority.has(i):priority.append(i)
	var drawn={}
	for i in priority:
		if places.has(i) and not drawn.has(i):
			pin(i)
			drawn[i]=true
	# Give labels space at each zoom and preserve the selected label.
	var occupied=markers.duplicate()
	occupied.append(Rect2(1660,763,172,148))
	occupied.append(Rect2(1722,151,98,95))
	occupied.append(Rect2(screen(player())-Vector2(24,24),Vector2(48,48)))
	supplies.clear()
	if not activity and game.session and game.session.supply and game.session.d.dispatch.focus and scale_map>=1.25:
		var task=game.session.supply
		for i in task.points.size():
			var location:Vector3=task.points[i]
			var point:=Vector2(location.x,-location.z)
			var pos:Vector2=screen(point)
			if not Rect2(475,145,1345,735).has_point(pos):continue
			var tag:String=["棒","水","西南","东南","东北","西北"][i]
			var accent:=GOLD if i==task.order.gate+2 else MINT
			var rect:=Rect2(pos-Vector2(24,14),Vector2(48,28))
			for shift_by in [Vector2.ZERO,Vector2(0,-43),Vector2(-54,0),Vector2(54,0),Vector2(0,43)]:
				rect.position=pos+shift_by-rect.size*.5
				if not Rect2(457,119,1382,784).encloses(rect):continue
				if occupied.any(func(r):return r.intersects(rect)):continue
				if shift_by!=Vector2.ZERO:draw_line(pos,rect.get_center(),accent,2.,true)
				box(rect,accent,9)
				text_at(rect.get_center().x-9*tag.length(),rect.get_center().y+7,tag,CN,18,INK)
				supplies[point]=rect
				occupied.append(rect.grow(3))
				break
	drawn.clear()
	for i in priority:
		if i<0 or drawn.has(i) or not markers[i].has_area():continue
		var q=markers[i].get_center()
		var title=cards[i].label if activity else NAMES[i][0]
		var width=CN.get_string_size(title,0,-1,18).x+18
		var anchors:=[Vector2(17,-15),Vector2(-17-width,-15),Vector2(-width/2,18),Vector2(-width/2,-48)]
		if activity:
			anchors.append_array([Vector2(12,-43),Vector2(-12-width,-43),Vector2(12,13),Vector2(-12-width,13)])
		for anchor in anchors:
			var rect=Rect2(q+anchor,Vector2(width,30))
			if not Rect2(463,120,1374,777).encloses(rect):continue
			if occupied.any(func(r):return r.intersects(rect)):continue
			box(rect,GOLD if pick==i else Color("102128e5"),5)
			text_at(rect.position.x+9,rect.position.y+22,title,CN,18,INK if pick==i else WHITE)
			occupied.append(rect.grow(3))
			texts[i]=rect
			drawn[i]=true
			break
	var me=screen(player())
	if game.trip and (not activity or game.session.d.race!=""):game.trip.draw_course(self)
	if game.session and game.session.d.destination!="" and not chosen:
		var dest:Vector2=game.session.supply.routing() if game.session.supply else game.session.d.target
		var mark=screen(dest)
		if dest!=game.session.d.target:
			draw_dashed_line(mark,screen(game.session.d.target),MINT,2.,5.)
		draw_dashed_line(me,mark,Color(GOLD,.65),2.,7.)
		draw_circle(mark,23.,GOLD,false,2.6,true)
	if chosen:
		var aim=screen(spot)
		draw_dashed_line(me,aim,Color(GOLD,.65),2.,7.)
		draw_circle(aim,23.,GOLD,false,2.6,true)
		if pick<0:draw_circle(aim,5.,GOLD,true,-1,true)
	var heading:float=game.flight.yaw if game.flight.active else game.yaw
	if game.flight.active:
		var home=screen(Vector2(game.avatar.position.x,-game.avatar.position.z))
		draw_circle(home,12,INK,true,-1,true)
		draw_circle(home,26 if home.distance_to(me)<32. else 8,GOLD,false,3,true)
	var dir=Vector2(sin(heading),cos(heading))
	draw_circle(me,16,INK,true,-1,true)
	draw_circle(me,22,Color(MINT,.34),true,-1,true)
	draw_colored_polygon(PackedVector2Array([me+dir*17,me+dir.rotated(2.42)*14,me-dir*6,me+dir.rotated(-2.42)*14]),MINT)
	draw_rect(Rect2(-3000,-3000,3450,6000),PANEL)
	draw_rect(Rect2(-3000,-3000,8000,3108),INK)
	draw_rect(Rect2(-3000,925,8000,3000),INK)
	text_at(66,71,"JLU",NUM,54,GOLD)
	text_at(148,72,"Campus",SCRIPT,56,WHITE)
	text_at(501,69,"校园圈" if activity else "校园地图",CN,32,WHITE)
	if _available():
		box(SWITCH,Color("38535a") if switch_hover else Color("22373c"))
		box(Rect2(680,38,36,36),MINT,6)
		text_at(692,64,String.chr(_switch_key()),NUM,22,INK)
		text_at(731,65,"校园地图" if activity else "校园圈",CN,21,WHITE)
	else:text_at(675,67,"CENTRAL CAMPUS",NUM,23,DIM)
	for i in _categories().size():
		var tab=group_tab(i)
		if group==i or group_hover==i:box(tab,GOLD if group==i else Color("2a3b3f"))
		var nameplate:String=_categories()[i]
		text_at(tab.get_center().x-CN.get_string_size(nameplate,0,-1,22).x*.5,65,nameplate,CN,22,INK if group==i else WHITE)
	box(CLOSE,Color("2a3b3f"))
	var close_text=Bindings.label("map")+"   关闭"
	text_at(CLOSE.get_center().x-CN.get_string_size(close_text,0,-1,21).x*.5,65,close_text,CN,21,WHITE)
	text_at(73,178,"由近到远" if activity else "目的地标记" if game.session else ("无人机移位" if game.flight.active else "快速传送"),CN,27,WHITE)
	text_at(314,176,"%02d – %02d  /  %d"%[first+1,mini(first+ROWS,places.size()),places.size()],NUM,21,DIM)
	draw_line(Vector2(71,201),Vector2(407,201),Color("34494a"))
	for row in mini(ROWS,places.size()-first):
		var i=places[first+row]
		var y=222.+row*57.
		if i==pick or i==focus_row:box(Rect2(55,y,354,54),GOLD if i==pick else Color("233a3d"))
		text_at(78,y+35,"%02d"%(i+1),NUM,21,INK if i==pick else cards[i].tone if activity else GOLD)
		text_at(117 if activity else 133,y+35,_name(i),CN,21,INK if i==pick else WHITE)
		if activity:
			var badge:String=cards[i].badge
			text_at(392-CN.get_string_size(badge,0,-1,18).x,y+34,badge,CN,18,INK if i==pick else cards[i].tone)
	if places.size()>ROWS:
		draw_rect(Rect2(419,226,3,619),Color("354547"))
		draw_rect(Rect2(419,226+first*619./places.size(),3,ROWS*619./places.size()),GOLD)
	text_at(73,890,"Tab 切换分类    /    方向键选择",CN,18,DIM)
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
	var title=_name(pick) if pick>=0 else "自选位置"
	text_at(68,988,"目的地" if chosen else "当前位置",CN,18,DIM)
	text_at(68,1031,title if chosen else game.hud.zones[game.hud.zone][2] if game.hud.zone>=0 else "中心校区",CN,28,GOLD if chosen else WHITE)
	if chosen:text_at(391,1030,"%d m"%roundi(player().distance_to(spot)),NUM,27,MINT)
	text_at(504,991,"点击地图选点    /    拖动平移    /    滚轮缩放    /    右键取消",CN,20,WHITE)
	var hint:="仅移动无人机，金色圆环为起飞点" if game.flight.active else "传送到附近可通行的地面，骑行时单车同行"
	if game.session:hint="仅标注方向与直线距离，右键清除标记"
	if activity:
		if pick>=0:hint=cards[pick].hint
		elif group<2:hint="青色标记设有市集    /    选择地点查看详情    /    %s 切换校园地图"%String.chr(_switch_key())
		else:hint="显示车辆当前位置与剩余电量    /    %s 切换校园地图"%String.chr(_switch_key())
	if group==INDOORS and not game.flight.active:
		hint=(Doors.SITES[title][1]+"    /    " if pick>=0 else "")+"步行到门前按 "+Bindings.label("interact")+" 进入室内"
	if game.session and game.session.d.race!="":hint="清湖计时中，沿青色路线经过各标记点。右键结束计时"
	text_at(504,1029,warning if warning else hint,CN,20,GOLD if warning else DIM)
	box(GO,GOLD if chosen else Color("30454a"))
	text_at(1547,1005,"ENTER    标记方向" if game.session else ("ENTER    移动机位" if game.flight.active else "ENTER    确认传送"),CN,25,INK if chosen else DIM)
