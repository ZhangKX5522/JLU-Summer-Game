extends SceneTree
## Real campus movement, stamina, NPCs, key events and transactions, from
## the chapter's initial spawn through a full broadcast job. Run with
## --fixed-fps 60 --disable-vsync --disable-render-loop --script ../tools/circuit35.gd -- --check
## Add --headless to skip images. Rendering is requested only at four stops.
const Session=preload("res://after/session.gd")
const Keys=preload("res://ui/bindings.gd")
const Book=preload("res://after/contacts.gd")
const OUT="res://../qa/v35/circuit/"
const DT=1./60.
const HOST=2
const GUEST=0
# Survey (X, -Z). Follow the paved walk west of the flag court, making
# the crossing at the corner of the east-west road. Avoid the light poles.
const PATH=[Vector2(9.65,112.55),Vector2(13.25,110.45),Vector2(26.35,110.45),
	Vector2(26.35,97.),Vector2(26.8,35.25),Vector2(26.39,33.48)]
var g
var s:=Session.new()
var d:Dictionary
var failed:=false
var steps:=0
var metres:=0.
var max_step:=0.
var min_energy:=100.
var frames:=0
var headless:=DisplayServer.get_name()=="headless"

func _initialize():
	if "--check" not in OS.get_cmdline_user_args():quit(2)
	else:run.call_deferred()

func here()->Vector2:
	return Vector2(g.avatar.position.x,-g.avatar.position.z)

func check(ok:bool,title:String):
	if ok or failed:return
	failed=true
	push_error(title+" at "+str(here())+" "+str(g.mode)+" "+str(s.actions))

func frame(wanted:Vector3):
	await physics_frame
	var old:=here()
	g.clock+=DT
	g.settle=maxf(0.,g.settle-DT)
	g.update_near()
	g.walk(wanted,DT)
	g.update_pose(DT)
	s.tick(DT)
	g.tracks.record(g.town,g.avatar.position,g.heading,g.gait,g.mode)
	g.follow(DT)
	g.trees.update_view(g.cam.position)
	g.town.meadow.follow(g.cam.position)
	g.extras.update_local(DT,g.avatar.position,g.town)
	var stride:=old.distance_to(here())
	if stride>.0001:steps+=1
	frames+=1
	metres+=stride
	max_step=maxf(max_step,stride)
	min_energy=minf(min_energy,d.energy)
	check(stride<.1 and g.mode=="walk","unexpected non-walking displacement")

func boot():
	s.slot.path=ProjectSettings.globalize_path(OUT+"save-%d/"%OS.get_process_id())
	DirAccess.make_dir_recursive_absolute(s.slot.path)
	s.start(false,false,true)
	g=load("res://campus.tscn").instantiate()
	g.session=s
	g.waiting_for_intro=true
	root.add_child(g)
	while not g.ready_to_play:await physics_frame
	g.set_physics_process(false)
	g.climate.set_process(false)
	g.trip=preload("res://after/ride.gd").new()
	g.trip.setup(g)
	# This is the normal one-time story spawn. From this point onward only
	# main.walk can move the character, including the two return legs.
	check(g.travel_to(s.d.outside,s.d.heading)<.1,"initial landing")
	s.attach(g,"")
	d=s.d.community
	s.panel.show()
	g.climate.apply(0.,true)
	g.waiting_for_intro=false
	for i in 16:await frame(Vector3.ZERO)
	print("SPAWN ",here()," cash ",s.d.cash," energy ",d.energy)

func key(code:Key):
	var press:=InputEventKey.new()
	press.keycode=code
	press.physical_keycode=code
	press.pressed=true
	check(s.panel.handle(press),"key "+OS.get_keycode_string(code))

func choose(id:String):
	s.context()
	check(s.actions.any(func(row):return row.id==id),"missing "+id)
	if failed:return
	for i in s.actions.size():
		if s.panel.selected==id:break
		key(Keys.code("alternate"))
	check(s.panel.selected==id,"cycle "+id)
	key(Keys.code("interact"))
	await frame(Vector3.ZERO)
	print("ACTION %.2fs "%[frames*DT],id," ",here()," job ",d.job," ",d.step,
		" deposit ",d.held_fee," earned ",d.earned," cash ",s.d.cash)

func leg(to_gate:bool):
	var route:=PATH.duplicate()
	if not to_gate:route.reverse()
	for target in route:
		var stuck:=0
		var arrived:=false
		for i in 3000:
			if failed:return
			var old:=here()
			var diff:Vector2=target-old
			if diff.length()<.12:
				arrived=true
				break
			var velocity:=minf(5.2,sqrt(diff.length()*19.5))
			var direction:=Vector3(diff.x,0.,-diff.y).normalized()
			g.yaw=rotate_toward(g.yaw,atan2(-direction.x,-direction.z),DT*3.)
			await frame(direction*velocity)
			stuck=stuck+1 if old.distance_squared_to(here())<.000001 else 0
			if stuck>44:break
		if not arrived:
			var current:Vector3=g.avatar.position
			print("BLOCK ",current," stride ",g.avatar.velocity," energy ",d.energy)
			for collision in g.avatar.get_slide_collision_count():
				var bump=g.avatar.get_slide_collision(collision)
				print("OBSTACLE ",bump.get_collider().get_path()," ",bump.get_position())
			for k in 8:
				var p:=current+Vector3.BACK*.1*k
				print("GROUND ",p," ",g.town.level(p)," ",g.town.surface(p))
		check(arrived,"blocked walking to "+str(target))
		if failed:return
	var id:=HOST if to_gate else GUEST
	if failed:return
	# Turn toward the person on the final short step around the table.
	# The character controller still respects the stall's collision bounds.
	var stand=s.community.stalls[id]
	var face:Vector3=stand.to_global(stand.foot)-g.avatar.position
	face.y=0.
	for i in 24:await frame(face.normalized()*.4 if i<21 else Vector3.ZERO)
	check(s.community.near==id,"wrong conversation at "+Book.tag(id))
	print("WALK %.2fs %.2fm "%[frames*DT,metres],Book.tag(id)," position ",here()," stamina ",snappedf(d.energy,.01))

func view(name:String,id:int):
	if headless or failed:return
	# Alternate spectator camera only. No writes to player, heading or time.
	var prior:Transform3D=g.cam.global_transform
	var point:Vector3=s.community.points[id]
	var side:=Book.side(id)
	g.cam.look_at_from_position(point+side*Vector3(2.96,1.86,4.34),point+side*Vector3(0,1.04,.63))
	g.cam.reset_physics_interpolation()
	g.trees.update_view(g.cam.position)
	s.community.step(0.)
	s.panel.step(0.)
	for i in 5:
		await process_frame
		RenderingServer.force_draw(false,DT)
	check(root.get_texture().get_image().save_jpg(OUT+name+".jpg",.96)==OK,"save "+name)
	g.cam.global_transform=prior
	g.cam.reset_physics_interpolation()

func circuit():
	var cash:int=s.d.cash
	check(s.community.near==GUEST and cash>=15,"Dingxin start")
	# Use the phone's campus board to find Changqing at the northwest gate.
	for code in [KEY_TAB,KEY_DOWN,KEY_ENTER,KEY_DOWN,KEY_DOWN,KEY_ENTER,KEY_TAB]:key(code)
	check(s.d.target==Book.PEOPLE[HOST].at and not s.phone_open(),"phone map pin")
	if failed:return
	await leg(true)
	await view("01-gate",HOST)
	await choose("life_start")
	check(d.job==HOST and d.step=="interview" and d.held_fee==15 and s.d.cash==cash-15 and
		s.d.target==Book.PEOPLE[GUEST].at,"recorder and interview waypoint")
	if failed:return
	await view("02-loan",HOST)
	await leg(false)
	await choose("life_story")
	check(d.step=="return" and d.completed==0 and s.d.cash==cash-15 and d.held_fee==15 and
		s.d.target==Book.PEOPLE[HOST].at and Book.PEOPLE[GUEST].line in d.bulletin,"interview before payout")
	if failed:return
	await view("03-story",GUEST)
	await leg(true)
	await choose("life_finish")
	check(d.job==-1 and d.held_fee==0 and d.completed==1 and d.earned==40 and
		d.receipts.get(HOST)==s.d.day and s.d.cash==cash+40 and s.alert_level()==0,"settled once")
	if failed:return
	await view("04-return",HOST)
	check(not s.actions.any(func(row):return row.id in ["life_start","life_finish","life_take"]),"no duplicate hand-in")
	check(metres>240. and steps>3000 and min_energy<25.,"distance and stamina")
	check(s.save(),"save")
	var copy:=Session.new()
	copy.slot.path=s.slot.path
	check(copy.restore() and copy.d.cash==cash+40 and copy.d.community==d and
		copy.d.position.distance_to(g.avatar.position)<.01,"persisted receipt and position")
	print("RESULT %.2f m in %.2f s, %d moving ticks, largest step %.4f m, lowest stamina %.1f, earned %d, cash %d"%[
		metres,frames*DT,steps,max_step,min_energy,d.earned,s.d.cash])

func run():
	await boot()
	if not failed:await circuit()
	if not headless:
		for kind in ["AudioStreamPlayer","AudioStreamPlayer3D"]:
			for player in g.find_children("*",kind,true,false):player.stop()
		await create_timer(.32).timeout
	s.detach()
	g.queue_free()
	await process_frame
	print("Circuit35 failures ",int(failed))
	quit(int(failed))
