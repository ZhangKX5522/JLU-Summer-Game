extends Control
## Shared mouse/keyboard state machine for title, settings and in-game pause.
signal accepted(action:String)
signal changed
const Keys=preload("res://ui/bindings.gd")
const OWNER_FILE:="user://owner/after-debug.key"
const OWNER_DIGEST:="0f6caaa9eac2bc70c61f7770a1d9d6b288991de71684f90b36096d582da95095"
const KEY_ROWS:=8
const FIELD:=Rect2(0,0,1920,1080)
const BACK:=Rect2(126,79,157,55)
const DEFAULT:=Rect2(1270,883,260,61)
const TABS:=[Rect2(132,224,232,72),Rect2(403,224,216,72)]
var prefs
var page:="home"
var next:=""
var paused:=false
var focus:=0
var listening:=""
var listen_time:=0.
var notice:=""
var notice_time:=0.
var error_text:=""
var menu_opacity:=0.
var age:=0.
var intro:=0.
var active_y:=0.
var stage:=0
var progress:=0.
var target:=0.
var previous:="home"
var after:=false
var can_continue:=false
var launch:="start"
var confirmation:=""
var _after_allowed:=_owner_debug()

static func _owner_debug()->bool:
	# A public PCK also stays locked when loaded with the editor binary.
	if not OS.is_debug_build() or OS.has_feature("campus_public"):return false
	return FileAccess.file_exists(OWNER_FILE) and FileAccess.get_sha256(OWNER_FILE)==OWNER_DIGEST

func after_allowed()->bool:
	return _after_allowed

func locked()->bool:
	return page=="home" and not paused and not _after_allowed

func open_title(saved:bool):
	cancel_listen()
	can_continue=_after_allowed and saved
	after=false
	paused=false
	page="home"
	previous=page
	next=""
	confirmation=""
	focus=0
	active_y=0.
	menu_opacity=0.
	modulate.a=1.
	show()

func _ready():
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter=Control.MOUSE_FILTER_IGNORE

func _process(delta:float):
	if not visible:return
	var dt:=minf(delta,.064)
	age+=dt
	intro=minf(1.,intro+dt*1.4)
	if next!="":
		menu_opacity=move_toward(menu_opacity,0.,dt*7.5)
		if menu_opacity==0.:
			page=next
			next=""
			focus=0
			active_y=0.
	else:
		menu_opacity=move_toward(menu_opacity,1.,dt*3.9)
	active_y=lerpf(active_y,focus,1.-exp(-dt*20.))
	progress=move_toward(progress,target,dt*maxf(.45,4.2*(target-progress)))
	notice_time=maxf(0.,notice_time-dt)
	if listening!="":
		listen_time-=delta
		if listen_time<=0:cancel_listen()
	queue_redraw()

func to_page(dest:String):
	if dest=="after" and not _after_allowed:return
	cancel_listen()
	notice_time=0.
	next=dest

func open_pause():
	paused=true
	page="home"
	focus=0
	active_y=0.
	menu_opacity=0.
	modulate.a=0.
	next=""
	show()
	create_tween().tween_property(self,"modulate:a",1.,.2)

func rect_for(i:int)->Rect2:
	match page:
		"home":return Rect2(134,478+i*77,455,71)
		"after":return Rect2(134,454+i*71,535,66)
		"options":return Rect2(136,338+i*84,947,78)
		"keys":return Rect2(136+(i/KEY_ROWS)*717,323+(i%KEY_ROWS)*69,680,63)
		"error","confirm":return Rect2(142+i*266,605,244,78)
	return Rect2()

func local_pos(pos:Vector2)->Vector2:
	var factor:=minf(size.x/1920.,size.y/1080.)
	return (pos-(size-FIELD.size*factor)*.5)/factor

func count()->int:
	match page:
		"home":return 4
		"after":return 5 if can_continue else 4
		"options":return prefs.NAMES.size()
		"keys":return Keys.ACTIONS.size()
		"confirm","error":return 2
	return 0

func choose(i:int):
	var row:=posmod(i,count())
	if locked():
		if row==1:row=0 if i<focus else 2
		# Don't animate the highlight through the disabled second row.
		if (row==0)!=(focus==0):active_y=float(row)
	focus=row

func message(text:String):
	notice_time=2.7
	notice=text

func cancel_listen():
	listening=""
	notice_time=0.

func back():
	if listening!="":
		cancel_listen()
	elif page=="confirm":to_page(previous)
	elif page=="error":accepted.emit("exit")
	elif page=="home":
		if paused:accepted.emit("resume")
		else:confirm()
	else:to_page("home")

func confirm(action:="exit"):
	previous=page
	confirmation=action if page in ["home","after"] else "restore"
	to_page("confirm")

func play(action:String):
	if action!="start" and not _after_allowed:return
	after=action!="start"
	launch=action
	accepted.emit(action)

func after_choice(i:int)->String:
	if can_continue and i==0:return "continue_after"
	if i==count()-1:return "after_wheels"
	if i==count()-2:return "after_life"
	return "after_rain" if i==count()-3 else "after_sun"

func adjust(step:int):
	prefs.adjust(focus,step)
	changed.emit()
	if not prefs.saved:message("设置保存失败，请检查存储空间")

func activate():
	match page:
		"home":
			if focus==1 and locked():return
			if focus==0:
				if paused:accepted.emit("resume")
				else:play("start")
			elif focus==1 and not paused:to_page("after")
			elif focus==2 and paused:confirm("title")
			elif focus==3:confirm()
			else:to_page("options")
		"after":
			if not _after_allowed:return
			var action:=after_choice(focus)
			if can_continue and action!="continue_after":confirm(action)
			else:play(action)
		"options":
			adjust(-1 if prefs.values[focus]==prefs.LIMITS[focus] else 1)
		"keys":
			listening=Keys.ACTIONS.keys()[focus]
			listen_time=10.
			notice_time=0.
		"error":
			accepted.emit(launch if focus==0 else "exit")
		"confirm":
			if focus==0:back()
			elif previous=="home":accepted.emit(confirmation)
			elif previous=="after":play(confirmation)
			else:
				var err:=""
				if previous=="keys":err=Keys.reset()
				else:
					prefs.values=prefs.DEFAULTS.duplicate()
					prefs.save()
					changed.emit()
				to_page(previous)
				message(err if err!="" else "已恢复默认设置")

func handle(event):
	if next!="" or page=="loading":return
	if event is InputEventKey:
		if not event.pressed:return
		var k:=Keys.event_code(event)
		if event.echo and (listening!="" or k not in [KEY_UP,KEY_DOWN,KEY_LEFT,KEY_RIGHT]):return
		if k==KEY_ESCAPE:
			back()
			return
		if listening!="":
			var error:=Keys.assign(listening,k)
			if error=="":
				cancel_listen()
				message("键位已更新")
			else:message(error)
			return
		match k:
			KEY_ENTER,KEY_KP_ENTER,KEY_SPACE:activate()
			KEY_TAB:
				if page in ["keys","options"]:to_page("keys" if page=="options" else "options")
				else:choose(focus+1)
			KEY_UP,KEY_DOWN:
				var delta:=1 if k==KEY_DOWN else -1
				if page=="keys":
					var offset:=(focus/KEY_ROWS)*KEY_ROWS
					choose(offset+posmod(focus-offset+delta,mini(count()-offset,KEY_ROWS)))
				else:choose(focus+delta)
			KEY_LEFT,KEY_RIGHT:
				if page=="options":adjust(1 if k==KEY_RIGHT else -1)
				elif page=="keys":choose(focus-KEY_ROWS if focus>=KEY_ROWS else mini(focus+KEY_ROWS,count()-1))
				elif page in ["confirm","error"]:choose(focus+1)
			KEY_HOME:
				if page in ["options","keys"]:confirm()
		return
	if not (event is InputEventMouseMotion or event is InputEventMouseButton):return
	var p=local_pos(event.position)
	var hit:bool=event is InputEventMouseButton and event.pressed
	if hit and event.button_index==MOUSE_BUTTON_RIGHT:
		back()
		return
	if hit and event.button_index!=MOUSE_BUTTON_LEFT:return
	if page in ["keys","options","after"] and hit and BACK.has_point(p):
		back()
		return
	if page in ["keys","options"]:
		if listening!="":return
		if hit and DEFAULT.has_point(p):
			confirm()
			return
		for i in 2:
			var dest:String=["options","keys"][i]
			if hit and TABS[i].has_point(p) and page!=dest:
				to_page(dest)
				return
	for i in count():
		if not rect_for(i).has_point(p):continue
		if i==1 and locked():return
		choose(i)
		if not hit:return
		if page=="options" and p.x>=685:adjust(-1 if p.x<884 else 1)
		else:activate()
		return
