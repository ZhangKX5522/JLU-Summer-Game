extends SceneTree
## -- --check <folder> <view indices, all or seals> <hour> <season> <weather> [room ids]
const Doors=preload("res://interiors/doors.gd")
var vp:=SubViewport.new()
func _initialize():
	run.call_deferred()

func frame():
	await process_frame
	RenderingServer.force_draw(false,1./60.)

func seals(geometry:Node3D)->Array[Transform3D]:
	var poses:Array[Transform3D]=[]
	for batch in geometry.get_children():
		if batch is MultiMeshInstance3D and batch.multimesh.mesh is QuadMesh:
			for i in batch.multimesh.instance_count:
				poses.append(batch.multimesh.get_instance_transform(i))
	return poses

func run():
	var args:=OS.get_cmdline_user_args()
	if args.size()<6 or args[0]!="--check" or args[1]!=args[1].get_file() or args[1] in ["",".",".."]:
		quit(2)
		return
	var ids:=args.slice(6)
	if ids.has("hud"):ids.remove_at(ids.find("hud"))
	var count:=0
	var folder:=ProjectSettings.globalize_path("res://../qa/v30/"+args[1]+"/")
	DirAccess.make_dir_recursive_absolute(folder)
	vp.size=Vector2i(1600,900)
	vp.render_target_update_mode=SubViewport.UPDATE_ALWAYS
	vp.own_world_3d=true
	vp.msaa_3d=1
	vp.screen_space_aa=1
	root.add_child(vp)
	for title in Doors.SITES:
		var id:String=Doors.SITES[title][0]
		if not ids.is_empty() and not ids.has(id):continue
		var r=load("res://interiors/room.tscn").instantiate()
		var state={"title":title,"hour":float(args[3]),"season":int(args[4]),"weather":int(args[5]),"ev":0.,"hud":args.has("hud")}
		var prefs=preload("res://ui/preferences.gd").new()
		prefs.values[4]=0
		if not r.prepare(state,prefs):
			push_error("Could not read "+id)
			quit(1)
			return
		vp.add_child(r)
		var detail:=args[2]=="seals"
		var marks:=seals(r.geometry)
		var total:int=marks.size() if detail else r.geometry.data.views.size()
		for i in total:
			if detail:
				var pose:Transform3D=marks[i]
				r.cam.fov=44.
				var offset:=pose.basis.z.normalized()*pose.basis.x.length()*1.65
				r.cam.look_at_from_position(pose.origin+offset,pose.origin)
			else:
				if args[2]!="all" and not str(i) in args[2]:continue
				r.place_camera(i)
			for tick in 5:await frame()
			var img=vp.get_texture().get_image()
			var name=id+("-seal" if detail else "")+str(i)
			if img.save_jpg(folder+name+".jpg",.96)!=OK:
				quit(1)
				return
			print(name," ",r.cam.position)
			count+=1
		r.free()
		await process_frame
	# A fixed-FPS frame can finish before the audio thread releases the
	# last rain stream. Give the mixer wall time to drain before shutdown.
	if int(args[5])==1:
		var until:=Time.get_ticks_msec()+220
		while Time.get_ticks_msec()<until:
			OS.delay_msec(5)
			await process_frame
	if count==0:push_error("No matching views")
	quit(int(count==0))
