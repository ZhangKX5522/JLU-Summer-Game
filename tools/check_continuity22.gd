extends SceneTree
## Move through overlapping tree bands while rendering each frame. Also
## audit CPU streaming at high-speed camera positions and abrupt FOV changes.
var errors:=0
var inspected:=0
var transitions:=0

func _initialize():
	run.call_deferred()

func audit(t,cam):
	var eye:Vector3=cam.position
	var limits:Vector4=t._material.get_shader_parameter("bands")
	for sector in t._sectors.values():
		if sector.origin.distance_squared_to(eye)>560.*560.:continue
		for tree in sector.trees:
			var delta:Vector3=tree.t.origin-eye
			var d:=Vector2(delta.x,delta.z).length()
			var need:=0
			if d<limits.y:need|=1
			if d>limits.x and d<limits.w:need|=2
			if d>limits.z and d<t.VISIBILITY:need|=4
			if need==0:continue
			inspected+=1
			if need in [3,6]:transitions+=1
			if (tree.lod_mask&need)!=need:
				if errors<4:push_error("Gap %s, distance %.4f at %s"%[tree.t.origin,d,eye])
				errors+=1

func run():
	var args:=OS.get_cmdline_user_args()
	if not args.has("--check") or DisplayServer.get_name()=="headless":quit(2);return
	var output:=ProjectSettings.globalize_path("res://../qa/v22/"+(args[1] if args.size()>1 else "motion")+"/")
	DirAccess.make_dir_recursive_absolute(output)
	var game=load("res://campus.tscn").instantiate()
	root.add_child(game)
	for i in 24:await process_frame
	if not game.ready_to_play:quit(1);return
	game.photo.enter()
	game.photo.clean=true
	game.photo.hide()
	game.photo.set_process(false)
	game.climate.season=2
	game.climate.hour=15.
	game.climate.apply(0.,true)
	var cam:Camera3D=game.cam
	for path in 3:
		var prior:=PackedByteArray()
		var diffs:Array[float]=[]
		var length:=96 if path!=1 else 120
		var worst:=0.
		var idx:=0
		for i in length:
			var k:=float(i)/(length-1)
			if path==0:
				cam.position=Vector3(140.-k*24.,1.75,-797.)
				cam.fov=56.
				cam.look_at(cam.position+Vector3(-32,1.,-2.9))
			elif path==1:
				cam.position=Vector3(56.,2.71,-620.)
				cam.look_at(Vector3(86.,1.66,-627.))
				cam.fov=lerpf(49.,10.,k)
			else:
				cam.position=Vector3(-50.-12.*k,1.75,-998.)
				cam.fov=48.
				cam.look_at(cam.position+Vector3(-9.,.2,7.))
			game.trees.update_view(cam.position)
			game.town.meadow.follow(cam.position)
			audit(game.trees,cam)
			if i==0:
				for j in 7:await process_frame
			await RenderingServer.frame_post_draw
			var img:=root.get_texture().get_image()
			if i in [0,length/2,length-1]:
				img.save_png(output+"move%d_%03d.png"%[path,i])
			img.resize(144,81,Image.INTERPOLATE_BILINEAR)
			img.convert(Image.FORMAT_L8)
			var p:=img.get_data()
			if prior.size():
				var delta:=0.
				for j in p.size():delta+=absi(int(p[j])-prior[j])
				delta/=p.size()
				diffs.append(delta)
				if delta>worst:
					worst=delta
					idx=i
			prior=p
		diffs.sort()
		print("Path ",path," frames ",length," mean absolute luma difference median / P95 / max ",diffs[diffs.size()/2]," / ",diffs[int(.95*diffs.size())]," / ",worst," at ",idx)
	for i in 60:
		cam.position=Vector3(123.-i*17.,3.,-800.-i*2.)
		cam.fov=8. if i%2 else 75.
		game.trees.update_view(cam.position)
		audit(game.trees,cam)
		await process_frame
	print("Tree checks ",inspected," overlap checks ",transitions," missing ",errors)
	game.climate.set_process(false)
	for kind in ["AudioStreamPlayer","AudioStreamPlayer3D"]:
		for player in game.find_children("*",kind,true,false):player.stop()
	await create_timer(.35).timeout
	game.queue_free()
	await create_timer(.35).timeout
	quit(int(errors>0 or transitions==0))
