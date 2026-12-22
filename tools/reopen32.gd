extends SceneTree
## Run these two phases in separate processes with -- --check --menu-test.
## Stop the first process after CHECKPOINT, then pass its PID to the second.
const Session=preload("res://after/session.gd")

func _initialize():
	var flags:=OS.get_cmdline_user_args()
	if flags.size()!=3 or not "--check" in flags or not "--menu-test" in flags or DisplayServer.get_name()=="headless":
		quit(2)
		return
	run.call_deferred(flags[-1])

func ready_at(host,inside:bool)->bool:
	for i in 1000:
		await process_frame
		if host.playing and not host.busy and is_instance_valid(host.room)==inside:return true
	push_error("Loading timed out")
	return false

func run(phase:String):
	var host=load("res://arrival.tscn").instantiate()
	var slot=Session.new().slot
	if phase.is_valid_int():
		var previous:String=slot.path.trim_suffix("/").get_base_dir().path_join(phase)
		DirAccess.make_dir_recursive_absolute(slot.path)
		if DirAccess.copy_absolute(previous.path_join("save.bin"),slot.path+"save.bin")!=OK:
			push_error("Missing previous save")
			quit(1)
			return
	root.add_child(host)
	await create_timer(.7).timeout
	if phase=="new":
		host._activate("after_rain")
		if not await ready_at(host,false):
			quit(1)
			return
		host._enter("湖畔餐厅")
		if not await ready_at(host,true):
			quit(1)
			return
		host.room.avatar.position=Vector3(7.,0.,7.55)
		for i in 4:await physics_frame
		host.session.act("borrow")
		for i in 4:await physics_frame
		if host.session.d.cash!=20 or host.session.dirty:
			quit(1)
			return
		print("CHECKPOINT ",OS.get_process_id()," ",slot.path)
		await create_timer(30.).timeout
		quit(2)
		return
	if not host.menu.can_continue:
		quit(1)
		return
	host._activate("continue_after")
	if not await ready_at(host,true):
		quit(1)
		return
	var d:Dictionary=host.session.d
	if not d.rain or d.cash!=20 or d.deposit!=30 or d.box!="hand" or d.loan!="paid" or host.session.site!="hupan":
		push_error("Lost transaction")
		quit(1)
		return
	for i in 4:await physics_frame
	host.session.act("return")
	if d.box!="owner" or d.cash!=50 or d.deposit!=0:
		push_error("Refund failed")
		quit(1)
		return
	print("RECOVERED ",host.session.site," ",d.cash," ",d.box)
	host._shutdown()
