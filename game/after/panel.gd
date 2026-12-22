extends CanvasLayer
## Shared outdoor and indoor overlay. The campaign owns the actions, clock
## and message log. The view only keeps focus, scroll and pointer state.
const Keys=preload("res://ui/bindings.gd")
const Chapter=preload("res://after/qinghu.gd")
const CN=preload("res://ui/han.ttf")
const NUM=preload("res://ui/barlowcondensed.ttf")
const PAPER=Color("fff9eb")
const GOLD=Color("ffcb75")
const MINT=Color("7ce6cc")
const FADED=Color("b9ccca")
const WARN=Color("ff9981")
const INK=Color("0d1c22")
const GLASS=Color("061820dc")
const PHONE=Vector2(548,952)
const ROWS=[
	["notice","群发","通知观众转场"],
	["call_yuan","回拨","阿沅    /    放映社"],
	["call_man","回拨","小满    /    乐队"],
	["call_cheng","回拨","程川    /    值班"],
	["nav_hupan","标路","湖畔餐厅"],
	["nav_lake","标路","清湖放映点"],
	["nav_jingxin","标路","敬信楼"],
	["sleep","休息","睡到次日"]]
const PREV=Rect2(337,180,61,49)
const NEXT=Rect2(436,180,61,49)
const CLOSE=Rect2(450,35,76,56)
const SWITCH=Rect2(204,99,152,54)
const CIRCLE=Rect2(362,99,153,54)
var circle=preload("res://after/circle.gd").new()
const RESULTS={"lake":"清湖首映","room":"敬信首映","preview":"小范围试映","silent":"现场配音","delay":"放映延期"}
var world
var site:=""
var s
var opened:=false
var surface:=Control.new()
var style:=StyleBoxFlat.new()
var cursor:=0
var _choice:=""
var selected:String:
	get:return "" if s.actions.is_empty() else s.actions[_index()].id
var scrollback:=0
var was_captured:=false
var dispatch:=false
var confirm_until:=0

func _ready():
	layer=4
	add_child(surface)
	surface.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	surface.mouse_filter=Control.MOUSE_FILTER_IGNORE
	surface.draw.connect(_paint)

func _available()->bool:
	return site!="" or not (world.photo.active or world.folio.visible or world.atlas.visible or world.flight.active)

func _process(_dt):
	surface.visible=(opened or world.hud.is_visible_in_tree()) and _available()
	surface.modulate.a=world.hud.modulate.a

func _index()->int:
	for i in s.actions.size():
		if s.actions[i].id==_choice:return i
	return 0

func step(_dt:float):
	# Only explicit cycling pins a choice. New interactions take priority
	# over the ever-present drop action as the player approaches a door.
	if _choice!="" and _choice!=selected:_choice=""
	surface.queue_redraw()

func close_phone():
	if not opened:return
	confirm_until=0
	opened=false
	if was_captured and get_window().has_focus():Input.mouse_mode=Input.MOUSE_MODE_CAPTURED
	surface.queue_redraw()

func handle(event)->bool:
	if not _available():return false
	if event is InputEventKey and event.pressed:
		var k:=Keys.event_code(event)
		if event.echo and k not in [KEY_UP,KEY_DOWN,KEY_LEFT,KEY_RIGHT]:return opened
		if k==KEY_TAB or (opened and k==KEY_ESCAPE):
			if opened:close_phone()
			else:
				if site=="" and world.get("stride") and world.stride.airborne:return true
				if site=="" and (world.mode not in ["walk","sit","ride"] or (world.mode=="ride" and absf(world.speed)>.1)):
					s.say("请先停稳再查看手机")
					return true
				opened=true
				was_captured=Input.mouse_mode==Input.MOUSE_MODE_CAPTURED
				Input.mouse_mode=Input.MOUSE_MODE_VISIBLE
				scrollback=0
				_page(s.d.dispatch.focus)
				if s.d.community.focus and s.community:open_circle("home")
			surface.queue_redraw()
			return true
		if opened:
			if k in [KEY_UP,KEY_DOWN]:
				confirm_until=0
				circle.confirm=0
			match k:
				KEY_Q:_page(not dispatch)
				KEY_C:open_circle("home")
				KEY_UP,KEY_DOWN:cursor=posmod(cursor+(1 if k==KEY_DOWN else -1),ROWS.size())
				KEY_LEFT,KEY_RIGHT:_scroll(1 if k==KEY_LEFT else -1)
				KEY_ENTER,KEY_KP_ENTER:_execute()
		elif not s.actions.is_empty():
			if Keys.matches(event,"alternate"):
				_choice=s.actions[(_index()+1)%s.actions.size()].id
				return true
			if Keys.matches(event,"interact"):
				s.act(selected)
				_choice=""
				return true
	if opened:
		if event is InputEventMouse:_point(event)
		surface.queue_redraw()
		return true
	return false

func _origin()->Vector2:
	return Vector2(surface.size.x-PHONE.x-64.,(surface.size.y-PHONE.y)*.5)

func _row(i:int)->Rect2:
	return Rect2(33,352+i*61,482,58)

func _point(event):
	var p:Vector2=event.position-_origin()
	var click:bool=event is InputEventMouseButton and event.pressed
	if click:
		match event.button_index:
			MOUSE_BUTTON_RIGHT:close_phone()
			MOUSE_BUTTON_WHEEL_UP:_scroll(1)
			MOUSE_BUTTON_WHEEL_DOWN:_scroll(-1)
			MOUSE_BUTTON_LEFT:
				if PREV.has_point(p):_scroll(1)
				elif NEXT.has_point(p):_scroll(-1)
				elif CLOSE.has_point(p):close_phone()
				elif SWITCH.has_point(p):_page(not dispatch)
				elif CIRCLE.has_point(p):open_circle("home")
			_:return
	for i in ROWS.size():
		if not _row(i).has_point(p):continue
		if cursor!=i:
			confirm_until=0
			circle.confirm=0
		cursor=i
		if click and event.button_index==MOUSE_BUTTON_LEFT:_execute()
		break

func _scroll(delta:int):
	scrollback=clampi(scrollback+delta,0,maxi(0,s.d.messages.size()-1))

func _page(delivery:bool):
	circle.page=""
	dispatch=delivery
	confirm_until=0
	cursor=0 if dispatch or (s.d.room and not s.d.notice and s.d.result=="") else 1

func open_circle(page:String):
	if not s.community:return
	if not opened:
		opened=true
		was_captured=Input.mouse_mode==Input.MOUSE_MODE_CAPTURED
		Input.mouse_mode=Input.MOUSE_MODE_VISIBLE
	circle.enter(s,page)
	scrollback=0
	cursor=0
	confirm_until=0
	surface.queue_redraw()

func _orders()->Array:
	var task=s.supply
	var o:Dictionary=s.d.dispatch
	var gate:String=task.NAMES[o.gate]
	var summary:="南侧 25 币  /  北侧 35 币"
	if o.finished:summary="已签收   %.1f 秒   +%d 币"%[o.last,o.reward]
	elif o.started>=0.:summary="配送中   %.1f 秒   %d/2 件签收"%[task.elapsed(),o.items.count("done")]
	var end:=["dispatch_cart","找车","定位器材车  ·  双货位"]
	if o.finished:end=["dispatch_next","接单","再送一趟  ·  轮换角门"]
	elif o.started>=0.:end=["dispatch_cancel","退单","再按一次确认退回" if Time.get_ticks_msec()<confirm_until else "退回两件物资"]
	var best:float=o.best.get(gate,0.)
	var locked:bool=o.items.has("done")
	var details=gate+("    最佳 %.1f 秒"%best if best>0 else "    已锁定" if locked else "    首件交接前可换")
	return [
		["dispatch_focus","成绩" if o.finished else "跟踪",summary],
		["dispatch_0","定位","接力棒   /   "+task.describe(0)],
		["dispatch_1","定位","饮水箱   /   "+task.describe(1)],
		["dispatch_finish","导航","中心运动场   /   "+gate],
		["dispatch_finish" if locked else "dispatch_gate","记录" if locked else "换门",details],
		["dispatch_vehicle","找车","最近的载货车辆"],
		end,["dispatch_film","跟踪","清湖七点见"]]

func _execute():
	scrollback=0
	if circle.page!="":
		var previous:String=circle.page
		var action:String=circle.rows()[cursor][0]
		circle.execute(action)
		if previous!=circle.page or action=="page":cursor=0
		return
	var id:String=(_orders() if dispatch else ROWS)[cursor][0]
	if id=="dispatch_cancel" and Time.get_ticks_msec()>=confirm_until:
		confirm_until=Time.get_ticks_msec()+3500
		return
	confirm_until=0
	if id.begins_with("nav_") and s.d.race!="":
		s.say("计时中，按赛道标记骑行")
		return
	s.act(id)

func _box(at:Vector2,size:Vector2,color:Color,r:=14):
	style.bg_color=color
	style.set_corner_radius_all(r)
	surface.draw_style_box(style,Rect2(at,size))

func _text(at:Vector2,text:String,px:=23,c:=PAPER,font:Font=CN,align:=0):
	if align!=0:at.x-=font.get_string_size(text,0,-1,px).x*(.5 if align==1 else 1.)
	surface.draw_string(font,at,text,0,-1,px,c)

func _time()->String:
	var mins:=floori(s.d.minute)
	return "%02d:%02d"%[mins/60%24,mins%60]

func _goal()->String:
	var d:Dictionary=s.d
	if d.chase!="":return "小满在找你  ·  停下归还或解释"
	if d.caught and d.loan=="taken":return "小满追上了你  ·  归还或补办借用"
	if d.community.focus and s.community:return s.community.goal()
	if d.dispatch.focus and s.supply:return s.supply.goal()
	if d.result!="":
		var result:String=RESULTS.get(d.result,"清湖七点见")
		if d.loan!="":return result+"  ·  回拨小满归还音箱"
		if d.day>1:return result+"  ·  手机查看来信"
		return result+"  ·  19:30 后可休息"
	if d.room:return "敬信已借场  ·  "+("观众已通知" if d.notice else "用手机通知观众")
	if site=="jingxin" and d.minute<Chapter.RESERVE:return "18:50 前沿阶梯到讲台找程川"
	if site=="hupan" and d.box=="owner" and d.minute<Chapter.DEPART:return "入口右侧窗边  ·  找小满借音箱"
	if s.wet():return "雨中收幕  ·  "+("18:50 前去敬信借场" if d.minute<Chapter.RESERVE else "等待补映消息")
	match d.box:
		"hand":return "带着音箱去清湖找阿沅"
		"bike":return "音箱在车筐  ·  到清湖后取出"
		"screen":return "音箱就位  ·  19:00 开场"
		"ground":return "音箱已放下  ·  别忘了带走"
	if d.photo==d.day:return "拿定场照找小满换借音箱"
	if d.minute>=Chapter.RESERVE:return "借场已截止  ·  去清湖找阿沅"
	if d.minute>=Chapter.DEPART:return "回拨小满找音箱，或去敬信借场"
	return "湖畔找小满借音箱，或去敬信借场"

func _paint():
	if surface.size.x<=0:return
	if s.weapons and (s.weapons.wheel or s.weapons.scoped()):return
	var focused:bool=s.weapons and s.weapons.aligned()
	var d:Dictionary=s.d
	if world.hud.visible:
		var at:=Vector2(64,46) if site=="" else Vector2(48,116)
		var colour:=WARN if d.chase!="" or s.alert_level()>0 else GOLD
		var title:="下课以后" if site!="" or d.result!="" else "清湖七点见"
		var timer:=_time() if site!="" else "19:00" if d.result=="" else "DAY %d"%d.day
		if d.dispatch.focus and s.supply:
			title="赛前补给"
			timer="%.1f s"%s.supply.elapsed() if d.dispatch.started>=0. else _time()
		if d.community.focus and s.community:
			title="校园圈"
			timer="%d 币"%d.cash
		var goal:=_goal()
		var width:=maxf(420.,CN.get_string_size(goal,0,-1,23).x+50.)
		_box(at,Vector2(width,101),GLASS,17)
		_text(at+Vector2(22,39),title,26,colour)
		_text(at+Vector2(166,39),timer,23 if d.community.focus else 28,FADED,CN if d.community.focus else NUM)
		_box(at+Vector2(width-143,13),Vector2(126,36),MINT,10)
		_text(at+Vector2(width-80,39),"Tab   收起" if opened else "Tab   手机",21,INK,CN,1)
		_text(at+Vector2(22,80),goal)
		var line:=at+Vector2(0,111)
		if site=="" and d.destination!="":
			_navigation(line)
			line.y+=64
		if d.race!="":
			_strip(line,d.race,GOLD)
			line.y+=62
		if site=="" and world.mode=="ride" and s.traffic:
			var status:String=world.trip.fleet.status()
			if status!="":
				var road:String={"road":"车道","plaza":"停靠区","walk":"步道","blocked":"禁行"}[s.traffic.road(world.avatar.position)]
				_strip(line,status+"   /   "+road,PAPER)
				line.y+=62
		if s.alert_level()>0:
			_strip(line,"警戒 "+s.patrol.status(),WARN)
			line.y+=62
		if site=="" and world.mode=="walk" and (d.community.energy<99. or d.community.focus):
			var energy:float=d.community.energy
			_box(line,Vector2(237,43),GLASS,12)
			_text(line+Vector2(15,30),"休息" if d.community.tired else "体力",20,WARN if d.community.tired else FADED)
			_box(line+Vector2(72,18),Vector2(145,8),Color("415160"),4)
			_box(line+Vector2(72,18),Vector2(1.45*energy,8),MINT if energy>=25. else WARN,4)
		if not opened and not focused and not s.actions.is_empty():_prompt()
	if opened:
		surface.draw_set_transform(_origin())
		_phone()
		surface.draw_set_transform(Vector2.ZERO)
	if not focused and s.remaining>0 and s.message!="" and not (opened and "Tab" in s.message):
		var center:=surface.size.x*.5
		if opened:center=(surface.size.x-PHONE.x-64.)*.5
		var width:=minf(1030.,CN.get_string_size(s.message,0,-1,25).x+54.)
		var at:=Vector2(center-width*.5,surface.size.y-322)
		var lines:=ceili(CN.get_string_size(s.message,0,-1,25).x/(width-52.))
		_box(at,Vector2(width,36+lines*38),GLASS,18)
		surface.draw_multiline_string(CN,at+Vector2(22,46),s.message,HORIZONTAL_ALIGNMENT_CENTER,width-44.,25,-1,PAPER)

func _strip(at:Vector2,text:String,c:Color):
	_box(at,Vector2(CN.get_string_size(text,0,-1,23).x+44,52),GLASS)
	_text(at+Vector2(22,35),text,23,c)

func _navigation(at:Vector2):
	var p:Vector3=world.avatar.position
	var target:Vector2=s.supply.routing() if s.supply else s.d.target
	var delta:Vector2=target-Vector2(p.x,-p.z)
	var text:String=(s.d.destination if target==s.d.target else s.supply.NAMES[s.d.dispatch.gate]+" · 停靠区")+"    %d m"%roundi(delta.length())
	_box(at,Vector2(CN.get_string_size(text,0,-1,22).x+79,54),GLASS,15)
	_text(at+Vector2(57,36),text,22,MINT)
	var center:=at+Vector2(29,27)
	if delta.length()<3.:
		surface.draw_circle(center,8.,MINT,true,-1.,true)
		return
	# Survey axes are X and -Z. Project onto the same basis as the radar.
	var local:=delta.rotated(-world.yaw)
	var dir:=Vector2(local.x,-local.y).normalized()
	var side:=dir.orthogonal()
	surface.draw_colored_polygon(PackedVector2Array([
		center+dir*16.,center-dir*11.+side*11.,center-dir*5.,center-dir*11.-side*11.]),MINT)

func _prompt():
	var i:=_index()
	var n:int=s.actions.size()
	var label:String=s.actions[i].label
	var next:=""
	if n>1:next="%s  切换至  %s    %d/%d"%[Keys.label("alternate"),s.actions[(i+1)%n].label,i+1,n]
	var w:=maxf(232.,maxf(CN.get_string_size(label,0,-1,26).x+109.,CN.get_string_size(next,0,-1,22).x+50.))
	var at:=Vector2((surface.size.x-w)*.5,surface.size.y-(220. if n>1 else 186.))
	_box(at,Vector2(w,109 if n>1 else 69),GLASS,16)
	_box(at+Vector2(14,12),Vector2(61,45),MINT,10)
	_text(at+Vector2(45,44),Keys.label("interact"),23,INK,CN,1)
	_text(at+Vector2(89,44),label,26)
	if n>1:_text(at+Vector2(w*.5,91),next,22,GOLD,CN,1)

func _phone():
	var d:Dictionary=s.d
	_box(Vector2(3,10),PHONE,Color("00000042"),47)
	_box(Vector2.ZERO,PHONE,Color("86a09d"),47)
	_box(Vector2.ONE*3,PHONE-Vector2.ONE*6,INK,45)
	_box(Vector2(226,18),Vector2(96,7),Color("3c4e52"),4)
	_text(Vector2(43,75),_time(),36,PAPER,NUM)
	_text(Vector2(149,74),"第 %d 天"%d.day,22,FADED)
	_text(Vector2(425,74),"余额   %d"%d.cash,22,GOLD,CN,2)
	_text(Vector2(488,74),"关闭",21,MINT,CN,1)
	var weather:="正在下雨" if s.wet() else "晴"
	if d.rain and d.minute<Chapter.DEPART and d.day==1:weather="18:35 有雨"
	var social:bool=circle.page!=""
	_text(Vector2(39,139),circle.title() if social else "赛前补给" if dispatch else "清湖七点见",28)
	_box(SWITCH.position,SWITCH.size,Color("25454b"),16)
	_box(CIRCLE.position,CIRCLE.size,MINT if social else Color("25454b"),16)
	_text(SWITCH.get_center()+Vector2(0,8),"Q  清湖" if dispatch else "Q  补给",23,MINT,CN,1)
	_text(CIRCLE.get_center()+Vector2(0,8),"C  校园圈",22,INK if social else MINT,CN,1)
	_box(Vector2(33,172),Vector2(482,165),Color("20363d"),22)
	var count:int=d.messages.size()
	var i:=maxi(0,count-scrollback-1)
	_text(Vector2(55,211),"消息",23,MINT)
	_text(Vector2(140,211),weather,21,GOLD)
	_text(Vector2(366,211),"←",25,FADED if i>0 else Color("587074"),CN,1)
	_text(Vector2(417,211),"%d / %d"%[i+1 if count else 0,count],21,FADED,NUM,1)
	_text(Vector2(467,211),"→",25,FADED if i<count-1 else Color("587074"),CN,1)
	var message:String=d.messages[i] if count else "暂无消息"
	var px:=22
	while px>17 and CN.get_string_size(message,0,-1,px).x>425*3: px-=1
	surface.draw_multiline_string(CN,Vector2(55,251),message,0,438,px,3,PAPER)
	var rows:Array=circle.rows() if social else _orders() if dispatch else ROWS
	for j in rows.size():
		var row:=_row(j)
		var focused:=cursor==j
		if focused:_box(row.position,row.size,MINT,14)
		var ink:=INK if focused else PAPER
		var cat:=INK if focused else (GOLD if j==0 else FADED)
		var text:String=rows[j][2]
		if not social and not dispatch and j==0 and d.notice:text="转场通知已发送"
		if rows[j][0]=="sleep" and d.day==1 and d.minute<Chapter.RETURN:text="19:30 后可休息"
		_text(row.position+Vector2(22,38),rows[j][1],21,cat)
		var px_row:=24
		while px_row>17 and CN.get_string_size(text,0,-1,px_row).x>298:px_row-=1
		_text(row.position+Vector2(96,38),text,px_row,ink)
		if focused:_text(row.position+Vector2(461,38),"Enter",20,INK,CN,2)
	_text(Vector2(PHONE.x*.5,891),"↑ ↓  选择      ← →  消息      Tab  收起",21,FADED,CN,1)
	_box(Vector2(209,923),Vector2(130,6),Color("778a90"),3)
