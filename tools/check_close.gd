extends SceneTree
## Run once per phase with a window, e.g. -- --check --menu-test reader.
## A successful shutdown quits the tree. Treat engine errors in the log as failures.
func _initialize():
	run.call_deferred()

func run():
	var args:=OS.get_cmdline_user_args()
	if not ("--check" in args and "--menu-test" in args) or DisplayServer.get_name()=="headless" \
			or args[-1] not in ["title","window","reader","geometry","play","paused"]:
		push_error("Expected -- --check --menu-test title|window|reader|geometry|play|paused")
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
	await create_timer(12.).timeout
	push_error("Shutdown timed out")
	quit(1)
