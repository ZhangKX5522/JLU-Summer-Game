extends SceneTree
## A complete playthrough using real PNG shutters, no injected progress.
const S=preload("check_sites23.gd")
const Mail=preload("res://ui/folio/letters.gd")
const Journal=preload("res://ui/folio/journal.gd")
var dir:String
var g
var b
var j
var bad:=0
func _initialize():run.call_deferred()
func check(ok:bool,label:String):
	if not ok:
		bad+=1
		push_error(label)

func snap(label:String):
	for i in 3:await process_frame
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_jpg(dir+label+".jpg",.965)

func tap(k:Key):
	for pressed in [true,false]:
		var event=InputEventKey.new()
		event.physical_keycode=k
		event.keycode=k
		event.pressed=pressed
		root.push_input(event,true)

func aim(pos:Vector3,target:Vector3,fov:float,season:=1,hour:=10.,weather:=0):
	var state=g.photo.snapshot()
	state.x=pos.x
	state.y=pos.y
	state.z=pos.z
	var rotation=Basis.looking_at(target-pos).get_euler()
	state.yaw=rotation.y
	state.pitch=rotation.x
	state.focal=10.125/tan(deg_to_rad(fov)*.5)
	state.season=season
	state.hour=hour
	state.weather=weather
	g.photo.recall(state)
	for i in 4:await process_frame

func run():
	if not "--check" in OS.get_cmdline_user_args() or DisplayServer.get_name()=="headless":quit(2);return
	dir=OS.get_cmdline_user_args()[1]+"/"
	DirAccess.make_dir_recursive_absolute(dir+"photos")
	g=load("res://campus.tscn").instantiate()
	root.add_child(g)
	for i in 20:await process_frame
	g.photo.folder=dir+"photos"
	g.memories.book_path=dir+"album.json"
	b=g.folio
	j=b.journal
	g.clock=4.
	await snap("roam")
	tap(KEY_J)
	check(b.visible,"J to open")
	await snap("letter")
	tap(KEY_TAB)
	await snap("empty")
	tap(KEY_TAB)
	await snap("locked")
	# Ensure controls inside a spread never intercept a top tab's hit box.
	var e=InputEventMouseButton.new()
	e.button_index=MOUSE_BUTTON_LEFT
	e.pressed=true
	e.position=b.origin()+Vector2(215,73)*b.ratio()
	root.push_input(e,true)
	e.pressed=false
	root.push_input(e,true)
	check(b.section==0,"mouse tab")
	var no_bonus="--regular" in OS.get_cmdline_user_args()
	var origin=g.avatar.position
	for n in 4:
		var d=Mail.LETTERS[n]
		tap(KEY_ENTER)
		check(j.active and not b.visible and g.photo.active,"pin")
		if not n:
			await aim(d[2],d[3],d[4],1,12.)
			await g.photo.capture()
			check(j.stage==0 and j.count==1 and j.limited==0,"summer blocks story only")
			await aim(d[2]+Vector3(0,.2,-3.),d[3],d[4],3,16.16,0 if no_bonus else 2)
			await g.photo.capture()
			check(j.stage==0,"wrong spot")
		await aim(d[2],d[3],d[4],d[5],[16.16,7.65,16.4,18.14][n],[0,1,1,0][n] if no_bonus else (2 if n==0 else 0))
		g.photo.duration=0.
		await snap("guide%d"%n)
		await g.photo.capture()
		print("letter ",n,"  stage ",j.stage," count ",j.count," limited ",j.limited," ",g.photo.notice)
		check(j.stage==n+1 and j.count==n+1,"story %d"%n)
		tap(KEY_J)
		check(b.visible and g.photo.suspended,"pause")
		await snap("match%d"%n)
		tap(KEY_ENTER)
		await snap("reply%d"%n)
		if n<3:tap(KEY_RIGHT)
	b._act("page2")
	b.section=1
	await snap("print")
	b._act("page1")
	await snap("tang")
	b._act("page0")
	await snap("east")
	b._act("1")
	await snap("first")
	tap(KEY_ESCAPE)
	check(g.photo.active and not g.photo.suspended and not b.visible,"resume")
	for n in range(3,20):
		if n==3 or not "--short" in OS.get_cmdline_user_args():
			var a=S.SHOTS[n-3]
			await aim(Vector3(a[0],a[1],a[2]),Vector3(a[3],a[4],a[5]),a[6],1,10.,1 if n==3 and not no_bonus else 0)
			await g.photo.capture()
			check(j.pages.has(n),"print %d"%n)
			print("page ",n," ",j.count," ",j.limited," ",g.photo.notice)
	check(g.avatar.position==origin,"avatar moved")
	var reload=Journal.new()
	reload.setup(j.path.get_base_dir())
	check(reload.pages==j.pages and reload.stage==4,"reload")
	if not "--short" in OS.get_cmdline_user_args():
		check(j.complete() and j.finale and j.limited==(0 if no_bonus else 4) and reload.complete(),"finale")
		tap(KEY_J)
		check(b.section==2,"final spread")
		await snap("end")
		await b._keepsake()
		# A fresh load must retain the finale and its snapshots even if
		# the latest JSON file was interrupted during a later save.
		var damaged=FileAccess.open(j.path,FileAccess.WRITE)
		damaged.store_string("{")
		damaged.close()
		reload.setup(j.path.get_base_dir())
		check(reload.complete() and reload.texture(24)!=null,"backup recovery")
		check(FileAccess.file_exists(b.last_export),"keepsake")
		b._act("1")
		await snap("all")
		for n in range(3,24):
			if "--art" in OS.get_cmdline_user_args():
				b._act("page%d"%n)
				await snap("art%02d"%n)
		tap(KEY_J)
		if no_bonus:
			var lake=Mail.LETTERS[0]
			await aim(lake[2],lake[3],lake[4],3,16.1,2)
			await g.photo.capture()
			tap(KEY_J)
			check(b.section==1 and b.detail==20 and not j.finale,"bonus after ending")
			await snap("postgame")
			tap(KEY_J)
	tap(KEY_P)
	check(not g.photo.active and not b.visible and g.hud.visible,"return home")
	print("folio errors ",bad)
	for kind in ["AudioStreamPlayer","AudioStreamPlayer3D"]:
		for player in g.find_children("*",kind,true,false):player.stop()
	await create_timer(.32).timeout
	g.queue_free()
	await create_timer(.32).timeout
	quit(int(bad>0))
