extends SceneTree
## --fixed-fps 60 -s "$PWD/tools/wheel36.gd" -- --check
## Exercise the view with independent controller state over the real HUD.
const Hud=preload("res://after/weapon_hud.gd")
const OUT="res://../qa/v36/wheel/"
class Demo extends RefCounted:
	const A=preload("res://after/armory.gd")
	const NAMES=A.NAMES
	const CAPS=A.CAPS
	const INFO=A.INFO
	const COST=A.COST
	var s=preload("res://after/session.gd").new()
	var d=A.initial()
	var world
	var rig
	var wheel:=false
	var cursor:=0
	var slot:=0
	var aim:=0.
	var kick:=0.
	var hit:=0.
	var reload_amount:=0.
	var ready_hint:=0.
	var mission:=""
	var range_m:=-1.
	var power:=2
	func scope_power()->int:return power
	var show:=true
	var selector:="Q"
	var refill:="R"
	func overlay()->bool:return show
	func wheel_label()->String:return selector
	func reload_label()->String:return refill
	func mission_text()->String:return mission

var w:=Demo.new()
var ui:Hud
var errors:=0
var windowed:=DisplayServer.get_name()!="headless"

func _initialize():
	if "--check" not in OS.get_cmdline_user_args():
		quit(2)
		return
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(OUT))
	run.call_deferred()

func check(ok:bool,label:String):
	if ok:return
	errors+=1
	push_error(label)

func capture(tag:String):
	ui.refresh()
	check(ui.visible==w.show,"overlay "+tag)
	if not windowed:return
	for i in 3:await RenderingServer.frame_post_draw
	var img:=root.get_texture().get_image()
	check(img.save_jpg(OUT+tag+".jpg",.97)==OK,"capture "+tag)
	if w.show and not w.wheel and w.slot in [1,2,3]:
		var mid:Vector2i=img.get_size()/2
		check(img.get_pixelv(mid).r>.71,"center at "+str(mid))

func run():
	var g=load("res://campus.tscn").instantiate()
	w.s.start(false)
	w.s.message=""
	w.s.remaining=0.
	w.world=g
	g.session=w.s
	g.waiting_for_intro=true
	root.add_child(g)
	while not g.ready_to_play:await physics_frame
	g.set_physics_process(false)
	g.climate.set_process(false)
	g.travel_to(Vector2(-320.,850.),.3)
	g.climate.hour=15.
	g.climate.apply(0.,true)
	g.hud.show()
	var panel=preload("res://after/panel.gd").new()
	panel.s=w.s
	panel.world=g
	w.s.panel=panel
	g.add_child(panel)
	ui=Hud.new()
	ui.w=w
	g.add_child(ui)
	await physics_frame
	print("canvas ",ui.face.size,", viewport ",root.size)
	check(ui.pick(Vector2.ZERO)==0 and ui.pick(Vector2(15,15))==0,"center")
	for id in range(1,5):
		for off in [-.777,0.,.777]:
			var direction:=Vector2.from_angle((id-2)*PI*.5+off)
			for distance in [100.,240.,760.]:
				check(ui.pick(direction*distance)==id,"selection "+str(id))
	w.ready_hint=1.
	await capture("start")
	w.ready_hint=0.
	w.wheel=true
	await capture("hand")
	w.cursor=2
	await capture("locked")
	w.d.owned[2]=true
	w.d.owned[3]=true
	w.d.mag=[0,8,17,5,0]
	w.d.reserve=[0,15,109,12,0]
	w.slot=1
	await capture("select")
	w.cursor=3
	await capture("precision")
	w.selector="F12"
	w.cursor=4
	await capture("baton")
	w.wheel=false
	w.mission="故障巡检机  2 / 3  ·  护盾 80"
	w.aim=1.
	await capture("aim")
	w.hit=.95
	w.kick=.72
	w.slot=2
	await capture("hit")
	w.hit=0.
	w.kick=0.
	w.d.mag[2]=0
	w.refill="F10"
	await capture("empty")
	w.reload_amount=.57
	await capture("reload")
	w.reload_amount=0.
	w.slot=3
	w.aim=.75
	await capture("ready")
	check(not ui.mask.visible,"partial aim")
	w.aim=1.
	g.hero.hide()
	g.cam.fov=rad_to_deg(2.*atan(tan(deg_to_rad(27.))/w.power))
	await capture("scope")
	check(ui.mask.visible,"open scope")
	w.range_m=38.4
	w.power=4
	g.cam.fov=rad_to_deg(2.*atan(tan(deg_to_rad(27.))/w.power))
	await capture("scope-range")
	w.power=8
	g.cam.fov=rad_to_deg(2.*atan(tan(deg_to_rad(27.))/w.power))
	w.hit=.88
	await capture("scope-hit")
	w.hit=0.
	w.reload_amount=.53
	g.cam.fov=54.
	await capture("scope-reload")
	check(not ui.mask.visible,"reload interrupts scope")
	w.reload_amount=0.
	w.wheel=true
	ui.refresh()
	check(not ui.mask.visible,"selector over scope")
	w.wheel=false
	g.hero.show()
	w.slot=4
	await capture("swing")
	w.show=false
	await capture("hidden")
	if "--inspect" in OS.get_cmdline_user_args():await inspect(g)
	if windowed:
		for kind in ["AudioStreamPlayer","AudioStreamPlayer3D"]:
			for node in g.find_children("*",kind,true,false):node.stop()
		await create_timer(.32).timeout
	g.queue_free()
	await process_frame
	print("Wheel failures ",errors)
	quit(int(errors>0))

func inspect(g):
	w.rig=preload("res://after/weapon_rig.gd").new()
	g.add_child(w.rig)
	w.rig.setup(g)
	w.selector="Q"
	w.wheel=true
	w.d.owned[2]=false
	for id in range(1,5):
		w.cursor=id
		var page=preload("res://after/weapon_inspect.gd").new()
		page.w=w
		g.add_child(page)
		check(page._extent.length()>.1,"visible prop "+str(id))
		await capture("inspect-"+str(id))
		page.turn(Vector2(89,-47))
		page.zoom(1)
		for j in 12:page._process(1./60.)
		check(page._lens.size<page._fit,"zoom "+str(id))
		if id==2:await capture("inspect-turn")
		page.queue_free()
		await process_frame
