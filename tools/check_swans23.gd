extends SceneTree
## godot --path game -s "$PWD/tools/check_swans23.gd" -- --check
const Swans=preload("res://world/swans.gd")
const BANK:=Vector3(101.4,1.68,-627.55)
const TARGET:=Vector3(101.4,1.35,-625.13)
const SHOTS:=[
	[4.,Vector3(104.,1.7,-613.6),Vector3(102.25,1.27,-608.2),21.],
	[9.7,Vector3(104.8,1.24,-611.6),Vector3(105.16,1.22,-608.64),21.],
	[39.,Vector3(99.13,1.42,-625.),Vector3(101.38,1.39,-624.),31.],
	[48.,BANK,TARGET,34.],
	[52.,BANK,TARGET,34.],
	[52.,Vector3(101.48,1.18,-626.85),Vector3(100.94,1.69,-625.12),18.],
	[61.,Vector3(102.98,1.41,-622.2),Vector3(101.38,1.35,-623.86),34.],
	[51.6,Vector3(103.35,1.73,-627.75),Vector3(101.48,1.45,-625.12),22.],
	[2.,Vector3(103.,1.32,-614.6),Vector3(101.88,1.29,-608.3),17.],
	[4.,Vector3(104.,1.54,-614.6),Vector3(102.2,1.18,-608.3),19.]
]
var errors:=0
func _initialize():run.call_deferred()

func expect(value:bool,label:String):
	if value:return
	if errors<8:push_error(label)
	errors+=1

func run():
	var g=load("res://campus.tscn").instantiate()
	root.add_child(g)
	for i in 240:
		if g.ready_to_play:break
		await physics_frame
	g.set_physics_process(false)
	g.hud.hide()
	g.climate.season=1
	g.climate.weather=0
	g.climate.hour=14.8
	g.climate.rate=0.
	g.climate.apply(0.,true)
	var pair=g.town.swans
	pair.set_process(false)
	var gap:=INF
	var land:=0.
	var speed:=0.
	var spin:=0.
	var last:=Vector2.ZERO
	for j in range(0,ceili(Swans.PERIOD*20.)):
		var t:=j*.05
		pair.seek(t)
		var a:Vector3=pair.birds[0].position
		var b:Vector3=pair.birds[1].position
		gap=minf(gap,a.distance_to(b))
		for i in 2:
			var bird:Node3D=pair.birds[i]
			var p:=bird.position
			if g.town.surface(p)!=6:
				land+=.05
				expect(i==0 and absf(p.x-101.38)<.04 and p.z< -623.5 and p.z> -625.2,"Unexpected shore at %s"%p)
			speed=maxf(speed,p.distance_to(Swans.journey(t-.05,i))*20.)
			if j>0:spin=maxf(spin,absf(angle_difference(last[i],bird.rotation.y))*20.)
			last[i]=bird.rotation.y
	print("Minimum gap ",gap," m; shore visit ",land," s; max speed ",speed," m/s; max turn ",spin," rad/s")
	expect(gap>1.5 and speed<1.6 and spin<2.,"Discontinuity or collision")
	expect(land>8. and land<.16*Swans.PERIOD,"Unexpected time on shore")
	pair.seek(4.)
	g.cam.position=BANK
	g.cam.look_at(pair.birds[0].position+Vector3.UP*.38)
	expect(pair.can_greet(BANK,g.cam),"Cannot greet swimming bird")
	g.avatar.position=Vector3(101.4,1.06,-627.55)
	g.mode="walk"
	g.update_near()
	expect(not g.near,"Competing interaction at boardwalk")
	g.interact()
	expect(pair._attention>0.,"Walk action did not greet swimmer")
	pair._process(.65)
	expect(pair.birds[pair._greeted].jaw.rotation.x<-.04,"Bill did not open on reply")
	pair._process(6.)
	g.avatar.position=Vector3.ZERO
	pair.seek(48.)
	g.cam.position=BANK
	g.cam.look_at(TARGET)
	expect(pair.can_greet(BANK,g.cam),"Missing greeting at bridge")
	expect(not pair.can_greet(Vector3.ZERO,g.cam),"Greeting out of range")
	g.cam.look_at(BANK+Vector3.FORWARD)
	expect(not pair.greet(BANK,g.cam),"Greeting behind player")
	g.cam.look_at(TARGET)
	expect(pair.greet(BANK,g.cam) and not pair.greet(BANK,g.cam),"Greeting cooldown")
	for i in 6:pair._process(1.)
	expect(pair.can_greet(BANK,g.cam),"Cooldown did not expire")
	pair.set_climate(Vector4.ZERO,Vector4(0.,0.,.285,0.))
	expect(pair.visible and is_equal_approx(pair.birds[0].body.transparency,.5),"Twilight transition")
	g.climate.season=3
	g.climate.apply(0.,true)
	expect(not pair.visible and not pair.greet(BANK,g.cam),"Frozen pond greeting")
	g.climate.season=1
	g.climate.apply(0.,true)
	if DisplayServer.get_name()!="headless":
		g.photo.enter()
		g.photo.clean=true
		g.photo.hide()
		g.photo.set_process(false)
		g.hero.hide()
		g.extras.hide()
		g.hud.hide()
		var folder:=ProjectSettings.globalize_path("res://../qa/v23/swans/")
		DirAccess.make_dir_recursive_absolute(folder)
		for i in SHOTS.size():
			pair.seek(SHOTS[i][0])
			g.cam.position=SHOTS[i][1]
			g.cam.look_at(SHOTS[i][2])
			g.cam.fov=SHOTS[i][3]
			if i==7:
				expect(pair.greet(g.cam.position,g.cam),"Shore response")
				pair._process(.69)
			if i==8:
				pair._process(6.)
				pair.seek(2.)
				g.climate.season=2
				g.climate.hour=15.8
				g.climate.apply(0.,true)
			if i==9:
				g.climate.season=0
				g.climate.hour=10.1
				g.climate.apply(0.,true)
			g.trees.update_view(g.cam.position)
			g.town.meadow.follow(g.cam.position)
			for j in 7:await RenderingServer.frame_post_draw
			root.get_texture().get_image().save_png(folder+"shot-%d.png"%i)
		for stream in g.find_children("*","AudioStreamPlayer",true,false):stream.stop()
		await create_timer(.22).timeout
	print("Swan interaction errors ",errors)
	g.queue_free()
	await create_timer(.25).timeout
	quit(1 if errors else 0)
