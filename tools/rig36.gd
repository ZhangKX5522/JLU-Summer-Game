extends SceneTree
## Run --headless for the joint sweep, or in a 960x540 window for
## side, shoulder, support-hand, refill and swing frames.
const Rig=preload("res://after/weapon_rig.gd")
const OUT="res://../qa/v36/rig/"
var visual:=DisplayServer.get_name()!="headless"
var bad:=0
var g
var prop:=Rig.new()
var sheet:=Image.create_empty(3*400,4*225,false,Image.FORMAT_RGB8)

func _initialize():
	if "--check" not in OS.get_cmdline_user_args():
		prop.free()
		quit(2)
		return
	run.call_deferred()

func check(ok:bool,label:String):
	if not ok:
		push_error(label)
		bad+=1

func apply(slot:int,aim:=1.,kick:=0.,fill:=0.,swing:=0.,pitch:=0.,yaw:=0.):
	g.update_pose(1./60.)
	var direction:Vector3=g.hero.global_basis*Vector3.FORWARD.rotated(Vector3.RIGHT,pitch).rotated(Vector3.UP,yaw)
	prop.pose(slot,direction,aim,kick,fill,swing)
	check(prop.muzzle().is_finite(),"finite origin")
	if slot==0:return
	var to_tip:Vector3=g.hero.to_local(prop.muzzle())
	check(to_tip.y>-.2 and to_tip.y<2.8 and to_tip.length()<3.,"tip "+str(slot))
	if slot<4 and aim==1. and kick==0. and fill==0.:
		check(-prop._models[slot].global_basis.z.dot(direction)>.9999,"axes "+str(slot))

func capture(slot:int,label:String,eye:Vector3,target:Vector3,cell:=-1):
	if not visual:return
	g.cam.look_at_from_position(g.hero.to_global(eye),g.hero.to_global(target))
	g.cam.reset_physics_interpolation()
	for i in 4:await RenderingServer.frame_post_draw
	var shot:=root.get_texture().get_image()
	check(shot.save_jpg(OUT+str(slot)+"-"+label+".jpg",.97)==OK,"save")
	if cell>=0:
		shot.convert(Image.FORMAT_RGB8)
		shot.resize(400,225,Image.INTERPOLATE_LANCZOS)
		sheet.blit_rect(shot,Rect2i(0,0,400,225),Vector2i(cell*400,(slot-1)*225))

func test(slot:int):
	var worst:=0.
	var scenario:=""
	for i in 61:
		var t:=i/60.
		var aim:=smoothstep(0.,.2,t)
		var load_phase:=smoothstep(.55,1.,t)
		apply(slot,aim,0.,load_phase,t,sin(t*12.)*.86)
		for bone in [6,7,13,14]:
			var x:Transform3D=g.hero.rig.get_bone_pose(bone)
			var scale_y:=x.basis.y.length()
			if scale_y>worst:
				worst=scale_y
				scenario=str([i,bone])
	if slot<4:
		for elevation in [-1.1,-.8,-.4,0.,.4,.8,1.1]:
			for turn in [-.84,0.,.84]:
				apply(slot,1.,0.,0.,0.,elevation,turn)
				for bone in [6,7,13,14]:
					var length:float=g.hero.rig.get_bone_pose(bone).basis.y.length()
					if length>worst:
						worst=length
						scenario=str([elevation,turn,bone])
	print("Slot ",slot," largest link scale ",worst," at ",scenario)
	check(worst<1.04,"arm extension "+str(slot))
	if slot<4:
		apply(slot)
		var start:=prop.muzzle()
		apply(slot,1.,1.)
		check(start.distance_to(prop.muzzle())>.02,"recoil")
		check(prop._moving[slot].position.z>.02,"slide")
		apply(slot,1.,0.,.51)
		check(prop._pods[slot].position.distance_to(Rig.PODS[slot])>.13,"release")
	else:apply(slot,0.,0.,0.,.28)
	var copy:=prop.inspect_model(slot)
	check(copy!=null and copy.get_parent()==null and copy.visible and copy.transform==Transform3D.IDENTITY,"inspect")
	if slot<4:
		check(copy.get_node("Magazine").position==Rig.PODS[slot],"inspect magazine")
		check(copy.get_node("Slide").transform==Transform3D.IDENTITY,"inspect slide")
	copy.free()
	apply(slot,1.,0.,0.,.48 if slot==4 else 0.)
	print("Tip ",g.hero.to_local(prop.muzzle()))
	var center:=Vector3(0,1.344,-.442 if slot==3 else -.316)
	await capture(slot,"right",Vector3(1.23,1.435,-.276),center,0)
	await capture(slot,"left",Vector3(-1.04,1.49,-.94),center,1)
	await capture(slot,"detail",Vector3(.56 if slot==1 or slot==4 else .942,1.57,-.634),Vector3(.044,1.465,-.611 if slot==1 or slot==4 else -.514))
	await capture(slot,"rear",Vector3(.69,1.73,1.073),Vector3(.105,1.399,-.54),2)
	apply(slot,.05,0.,.49 if slot!=4 else 0.,.24 if slot==4 else 0.)
	await capture(slot,"reload",Vector3(1.05,1.53,-1.08),Vector3(0,1.24,-.28))
	apply(slot,0.)
	await capture(slot,"carry",Vector3(1.24,1.49,-.825),Vector3(.127,1.235,-.317))
	await capture(slot,"ready",Vector3(.91,1.67,1.73),Vector3(.08,1.25,-.34))

func run():
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(OUT))
	g=load("res://campus.tscn").instantiate()
	g.waiting_for_intro=true
	root.add_child(g)
	while not g.ready_to_play:await physics_frame
	g.set_physics_process(false)
	g.climate.set_process(false)
	g.travel_to(Vector2(-320.,850.),.3)
	g.climate.hour=15.
	g.climate.apply(0.,true)
	g.hud.hide()
	g.add_child(prop)
	prop.setup(g)
	for i in range(1,5):await test(i)
	g.hero.hide()
	check(not prop.visible,"hide in photo")
	g.hero.show()
	g.update_pose(0.)
	var before:Transform3D=g.hero.rig.get_bone_pose(13)
	prop.pose(0,Vector3.ZERO,0.,0.,0.,0.)
	check(not prop.visible and g.hero.rig.get_bone_pose(13)==before,"empty hands")
	if visual:
		sheet.save_jpg(OUT+"contact.jpg",.97)
		for kind in ["AudioStreamPlayer","AudioStreamPlayer3D"]:
			for player in g.find_children("*",kind,true,false):player.stop()
		await create_timer(.24).timeout
	g.queue_free()
	await process_frame
	print("Rig36 failures ",bad)
	quit(int(bad>0))
