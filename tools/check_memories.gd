extends SceneTree
## Run in a real window with -- --check [review folder]. Isolates the album
## from both the player's directory and any other capture test.
var errors:=0
var output:String
func verify(ok:bool,label:String):
	if not ok:push_error(label);errors+=1
func screen(label:String):
	for i in 3:await process_frame
	await RenderingServer.frame_post_draw
	verify(root.get_texture().get_image().save_png(output+label+".png")==OK,"Save "+label)

func _initialize():run.call_deferred()
func run():
	var args:=OS.get_cmdline_user_args()
	if args.is_empty() or args[0]!="--check" or DisplayServer.get_name()=="headless":quit(2);return
	output=ProjectSettings.globalize_path("res://../qa/v22/"+(args[1] if args.size()>1 else "journal")+"/")
	var folder=output+"album-"+str(Time.get_ticks_msec())+"-"+str(OS.get_process_id())
	DirAccess.make_dir_recursive_absolute(folder)
	var game=load("res://campus.tscn").instantiate()
	root.add_child(game)
	for i in 24:await process_frame
	if not game.ready_to_play:quit(2);return
	var book=game.memories
	var p=game.photo
	book.book_path=folder.path_join("journal.json")
	p.folder=folder
	p.enter()
	p.quality=0
	p.album_requested.emit()
	verify(book.visible and p.suspended and book.paths.is_empty(),"Empty album")
	book.close()
	for pose in [[Vector3(-929.37,7.21,-1043.72),Vector3(-925.53,7.15,-1046.8),2,19.9,0,4,12.],
			[Vector3(12,9.44,-96),Vector3(0,21,-158),3,11.7,2,0,14.],
			[Vector3(-1318.26,1.43,-1116),Vector3(-1320,1.55,-1108),3,17.,2,0,16.],
			[Vector3(45,1.87,-786),Vector3(81,4,-777),1,18.39,0,2,14.]]:
		var state:Dictionary=p.snapshot()
		var a:Vector3=pose[0]
		var angles:Vector3=Basis.looking_at(pose[1]-a).get_euler()
		state.merge({"x":a.x,"y":a.y,"z":a.z,"yaw":angles.y,"pitch":angles.x,"season":pose[2],"hour":pose[3],"weather":pose[4],"film":pose[5],"focal":pose[6],"kelvin":5375,"aperture":4.},true)
		p.recall(state)
		await p.capture(false,false,true)
		verify(book.visible and book.map_view and p.suspended and book._current==p.last_photo,"Bookmark opens map")
		book.close()
	var file:String=p.last_photo
	var journal:="在清湖边等了一会儿，晚霞落在石岸上。\n明年夏天，还想来这里。"
	book.open(false,file)
	book.note.text=journal
	book._changed()
	await create_timer(.8).timeout
	verify(not book._dirty and book.catalog[file].star,"Autosave")
	verify(book.thumbnail!=null and book.paths.size()==4,"Load preview")
	await screen("album")
	book._action("pins")
	await screen("journal")
	book._action("next")
	verify(book._current!=file,"Switch pin")
	book.close()
	var copy:=FileAccess.get_file_as_string(book.book_path)
	var parsed=JSON.parse_string(copy)
	verify(parsed is Dictionary and parsed[file].note==journal,"Disk record")
	book.catalog.clear()
	book._loaded=false
	book.open(true,file)
	verify(book.note.text==journal and book.paths.size()==4,"Restored across reload")
	game.cam.position=Vector3(20,12,-1050)
	game.climate.hour=9.
	p._set_stock(0)
	book._action("goto")
	verify(not book.visible and not p.suspended and p.active,"Resume")
	verify(game.cam.position.distance_to(Vector3(45,1.87,-786))<.001 and p.film==2 and p.kelvin==5375 and p.aperture==4. and absf(game.climate.hour-18.39)<.001,"Restored lens, pose and conditions")
	p.clean=true
	await screen("recall")
	book.open(true,file)
	book._action("star")
	verify(book.paths.size()==3 and FileAccess.file_exists(file),"Unstar preserves original")
	book.close()
	var reel=preload("res://ui/studio_reel.gd").new()
	var path:String=folder.path_join("JLU Campus Check.avi")
	var frame:=Image.load_from_file(file)
	verify(reel.open(path,frame.get_size(),24)==OK and reel.append(frame)==OK and reel.finish()==OK,"AVI fixture")
	book.record(path,p.snapshot())
	book.open(false,path)
	verify(book.thumbnail!=null and book.paths.size()==5,"Reel poster")
	await screen("poster")
	book._action("star")
	book._action("pins")
	verify(book._next_tag(["tag1","tag2","tag0"])=="tag1","Next co-located marker")
	book.close()
	verify(book._cache.is_empty(),"Preview cache release")
	p.leave()
	verify(not p.active,"Leave photo")
	game.climate.set_process(false)
	game.set_physics_process(false)
	for kind in ["AudioStreamPlayer","AudioStreamPlayer3D"]:
		for player in game.find_children("*",kind,true,false):player.stop()
	await create_timer(.35).timeout
	game.queue_free()
	await create_timer(.35).timeout
	print("Memory checks, errors ",errors)
	quit(int(errors>0))
