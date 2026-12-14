extends SceneTree
## Run once per phase with a window, e.g. -- --check --menu-test reader.
## A successful shutdown quits the tree. Treat engine errors in the log as failures.
func _initialize():
	run.call_deferred()

func run():
	var args:=OS.get_cmdline_user_args()
	if not ("--check" in args and "--menu-test" in args) or DisplayServer.get_name()=="headless" \
			or args[-1] not in ["title","window","reader","geometry","play","paused","photo","movie","journal","folio"]:
		push_error("Expected -- --check --menu-test title|window|reader|geometry|play|paused|photo|movie|journal|folio")
		quit(2)
		return
	var phase:=args[-1]
	var host=load("res://arrival.tscn").instantiate()
	root.add_child(host)
	await create_timer(.7).timeout
	if phase not in ["title","window"]:
		host.menu.accepted.emit("start")
		match phase:
			"reader":
				while not host.loader.is_started():await process_frame
			"geometry":
				while not host.game:await process_frame
			_:
				while not host.playing:await process_frame
				await create_timer(.5).timeout
	if phase=="photo":
		host.game.photo.enter()
		host.game.climate.weather=1
		host.game.climate.apply(.2,true)
		await create_timer(.36).timeout
		if not host.game.photo.active or not host.game.audio._rain.playing:
			push_error("Photo rain not playing")
			quit(1)
			return
	if phase in ["movie","journal"]:
		var p=host.game.photo
		p.enter()
		var folder:=ProjectSettings.globalize_path("res://../qa/v22/shutdown/"+phase)
		DirAccess.make_dir_recursive_absolute(folder)
		p.folder=folder
		host.game.memories.book_path=folder.path_join("journal.json")
		if phase=="movie":
			p.timeline.mode=1
			p.export_movie()
			for i in 5:await process_frame
			if not p.saving:push_error("Reel did not start");quit(1);return
		else:
			p.quality=0
			await p.capture(false,false,true)
			if not host.game.memories.visible:push_error("Missing journal");quit(1);return
			host.game.memories.note.text="最后一笔"
			host.game.memories._changed()
	if phase=="folio":
		host.game.folio.open()
		await process_frame
		if not host.game.folio.visible:push_error("Missing folio");quit(1);return
	if phase=="paused":
		var event:=InputEventKey.new()
		event.keycode=KEY_ESCAPE
		event.pressed=true
		root.push_input(event,true)
		await create_timer(.3).timeout
		if not paused:
			push_error("Could not pause")
			quit(1)
			return
	print("Closing from ",phase)
	if phase in ["title","paused"]:host.menu.accepted.emit("exit")
	else:root.close_requested.emit()
	# The reader and geometry phases may still be loading when the curtain
	# closes. Check the mixer only after the game has stopped its updates.
	var timer:=create_timer(12.)
	while timer.time_left>0.:
		await process_frame
		if not host.game or not host.game.ready_to_play or host.game.climate.is_processing():continue
		# The book freezes the sky before quitting. Wait until the 0.36 s
		# curtain has also halted locomotion, then check every audio node.
		if host.game.is_physics_processing() or host.game.photo.saving or host.game.photo._preview:continue
		if not host.closing:continue
		for player in host.find_children("*","AudioStreamPlayer",true,false)+host.find_children("*","AudioStreamPlayer3D",true,false):
			if player.playing:
				push_error("Audio resumed during shutdown: "+player.name)
				quit(1)
				return
	push_error("Shutdown timed out")
	quit(1)
