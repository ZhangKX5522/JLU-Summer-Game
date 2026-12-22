extends SceneTree
## Run from repository root, optionally with --headless
## godot --path game -s "$PWD/tools/panel32.gd" -- --check
const Foyer=preload("res://ui/foyer.gd")
const ScreenPanel=preload("res://after/panel.gd")
const Session=preload("res://after/session.gd")
var menu
var panel
var s
var fired:=""
var failures:=0
var windowed:=false
var dir:=ProjectSettings.globalize_path("res://../qa/v32/panel/")

class Place extends Node:
	var avatar:={"position":Vector3(-93.15,0.,-894.37)}
	var mode:="walk"
	var speed:=0.
	var yaw:=0.
	var hud:=Control.new()
	var atlas:={"visible":false}
	var folio:={"visible":false}
	var photo:={"active":false}
	var flight:={"active":false}
	func _ready():
		add_child(hud)

func _initialize():
	if not "--check" in OS.get_cmdline_user_args():
		quit(2)
		return
	windowed=DisplayServer.get_name()!="headless"
	DirAccess.make_dir_recursive_absolute(dir)
	run.call_deferred()

func check(ok:bool,description:String):
	if not ok:
		push_error(description)
		failures+=1

func snap(title:String):
	if windowed:
		await RenderingServer.frame_post_draw
		root.get_texture().get_image().save_png(dir+title+".png")

func tap(code:Key):
	var e=InputEventKey.new()
	e.keycode=code
	e.pressed=true
	if panel:return panel.handle(e)
	menu.handle(e)
	# Advance the menu transition without waiting for wall time.
	for i in 18:menu._process(.06)
	return true

func run():
	menu=Foyer.new()
	root.add_child(menu)
	menu.accepted.connect(func(action):fired=action)
	for i in 18:menu._process(.06)
	await snap("home")
	tap(KEY_ENTER)
	check(fired=="start" and not menu.after,"Default roam")
	tap(KEY_DOWN)
	await snap("home_after")
	tap(KEY_ENTER)
	await snap("episode")
	tap(KEY_ENTER)
	check(fired=="after_sun" and menu.after,"Clear weather start")
	tap(KEY_DOWN)
	tap(KEY_ENTER)
	check(fired=="after_rain" and menu.after,"Wet weather start")
	tap(KEY_DOWN)
	tap(KEY_ENTER)
	check(fired=="after_life","Campus network start")
	tap(KEY_DOWN)
	await snap("wheels")
	tap(KEY_ENTER)
	check(fired=="after_wheels" and menu.after,"Rixin start")
	menu.open_title(true)
	tap(KEY_DOWN)
	tap(KEY_ENTER)
	await snap("continue")
	tap(KEY_ENTER)
	check(fired=="continue_after","Continue")
	tap(KEY_DOWN)
	tap(KEY_ENTER)
	check(menu.page=="confirm" and menu.focus==0,"Default to cancelling overwrite")
	tap(KEY_ENTER)
	check(menu.page=="after" and fired=="continue_after","Cancel overwrite")
	tap(KEY_UP)
	tap(KEY_UP)
	tap(KEY_UP)
	tap(KEY_ENTER)
	await snap("overwrite")
	tap(KEY_RIGHT)
	tap(KEY_ENTER)
	check(fired=="after_rain","Confirm overwrite")
	menu.open_pause()
	tap(KEY_UP)
	tap(KEY_UP)
	tap(KEY_ENTER)
	tap(KEY_RIGHT)
	tap(KEY_ENTER)
	check(fired=="title","Exit to title")
	menu.queue_free()
	var background:=TextureRect.new()
	background.texture=Foyer.COVER
	background.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	background.expand_mode=TextureRect.EXPAND_IGNORE_SIZE
	root.add_child(background)
	var place:=Place.new()
	root.add_child(place)
	s=Session.new()
	s.start(true)
	panel=ScreenPanel.new()
	panel.world=place
	panel.s=s
	s.panel=panel
	place.add_child(panel)
	await process_frame
	panel.step(.016)
	await snap("invitation")
	check(not tap(KEY_E) and not tap(KEY_F),"Forward empty interactions")
	s.option("drop","在脚边放下音箱")
	panel.step(.016)
	s.actions.push_front({"id":"interact","label":"进入湖畔餐厅"})
	panel.step(.016)
	check(s.actions[panel._index()].id=="interact","Prefer newly reached doorway over drop")
	s.actions.clear()
	s.option("borrow","押金 30 · 借音箱")
	s.option("photo","询问摄影换借")
	s.option("take","直接拿走音箱")
	panel.step(.016)
	tap(KEY_F)
	await snap("actions")
	check(panel.selected=="photo","Cycle available interaction")
	tap(KEY_E)
	check(s.d.destination=="清湖题名石" and s.d.cash==50,"Photo offer")
	panel.step(.016)
	tap(KEY_TAB)
	check(panel.opened and tap(KEY_W),"Phone consumes keys")
	await snap("phone")
	tap(KEY_LEFT)
	check(panel.scrollback==1,"Earlier message")
	tap(KEY_RIGHT)
	tap(KEY_ENTER)
	check(s.d.destination=="清湖放映点","Call host")
	tap(KEY_ESCAPE)
	check(not panel.opened,"Close without pausing")
	tap(KEY_TAB)
	var click:=InputEventMouseButton.new()
	click.button_index=MOUSE_BUTTON_LEFT
	click.pressed=true
	click.position=panel._origin()+panel._row(6).get_center()
	check(panel.handle(click) and s.d.destination=="敬信楼","Phone pointer selects a destination")
	click.position=panel._origin()+panel.CLOSE.get_center()
	check(panel.handle(click) and not panel.opened,"Mouse dismissal consumed")
	s.d.room=true
	s.advance(38.)
	tap(KEY_TAB)
	tap(KEY_ENTER)
	check(s.d.notice,"Group notification")
	await snap("broadcast")
	s.advance(22.)
	check(s.d.result=="room","Auditorium premiere")
	tap(KEY_TAB)
	place.atlas.visible=true
	check(not tap(KEY_TAB) and not panel.opened,"Do not steal map Tab")
	place.atlas.visible=false
	for mode in ["scan","mount","dismount"]:
		place.mode=mode
		check(tap(KEY_TAB) and not panel.opened,"Block phone during "+mode)
	place.mode="ride"
	for speed in [-1.,2.]:
		place.speed=speed
		check(tap(KEY_TAB) and not panel.opened,"Block phone while moving on a bicycle")
	place.speed=0.
	check(tap(KEY_TAB) and panel.opened,"Allow phone on a stopped bicycle")
	panel.close_phone()
	place.mode="walk"
	place.hud.hide()
	tap(KEY_TAB)
	await process_frame
	check(panel.opened and panel.surface.visible,"Phone remains available without HUD")
	panel.close_phone()
	s.panel=null
	place.queue_free()
	await process_frame
	print("Panel tests complete, failures ",failures)
	quit(1 if failures else 0)
