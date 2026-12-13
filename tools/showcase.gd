extends SceneTree
## Capture driver only. Travel between the three locations is cut in the reel.
## All interactions run through the release scene and its real input handling.
var g
var held={}
var start
var total:=0
var tick_times:PackedFloat32Array
var last_time:=0
func _initialize():run.call_deferred()
func button(k:int,down:bool):
	if held.get(k,false)==down:return
	held[k]=down
	var e=InputEventKey.new()
	e.physical_keycode=k
	e.keycode=k
	e.pressed=down
	Input.parse_input_event(e)
func frames(n):
	for i in n:
		await process_frame
		total+=1
		var now=Time.get_ticks_usec()
		if total>35:tick_times.append((now-last_time)/1000.)
		last_time=now
func interact():
	button(KEY_E,true)
	await frames(2)
	button(KEY_E,false)
func jump(x,z,yaw,pitch):
	g.avatar.position=Vector3(x,0,z)
	g.avatar.position.y=g.town.level(g.avatar.position)
	g.focus=g.avatar.position
	g.yaw=yaw
	g.heading=yaw
	g.pitch=pitch
	g.look_delay=0.
	g.hero.position=g.avatar.position
	g.avatar.velocity=Vector3.ZERO
	g.trees.update_view(g.focus)
	g.follow(.5)
func state(label):
	print(label," ",g.mode," ",g.phase," speed ",g.speed," heading ",g.heading," ",g.avatar.position," t ",total)
func run():
	g=load("res://campus.tscn").instantiate()
	root.add_child(g)
	while not g.ready_to_play:await process_frame
	start=Time.get_ticks_usec()
	var slow=OS.get_cmdline_user_args().has("--live")
	var mult=2 if slow else 1
	await frames(42*mult)
	await interact()
	for i in 360:
		await frames(1)
		if g.mode=="ride":break
	state("riding")
	if g.mode!="ride":quit(1);return
	await frames(8*mult)
	button(KEY_W,true)
	for i in 185*mult:
		var target=clampf((g.avatar.position.x-18.)*.137,-.24,.36) if g.avatar.position.z> -107. else .065
		var prediction=g.heading+g.speed*tan(g.steer)/1.08*.121
		var delta=angle_difference(prediction,target)
		button(KEY_A,delta>.026)
		button(KEY_D,delta<-.026)
		if i%(30*mult)==0:state("cycling")
		await frames(1)
	button(KEY_W,false)
	button(KEY_A,false)
	button(KEY_D,false)
	state("before stop")
	await interact()
	for i in 208*mult:
		await frames(1)
		if g.mode=="walk":break
	state("parked")
	if g.mode!="walk":quit(2);return
	await frames(18*mult)
	jump(-1101.06,-1047.19,-2.115,-.129)
	button(KEY_W,true)
	await frames(82*mult)
	button(KEY_W,false)
	state("east")
	await frames(6*mult)
	jump(55.63,-785.74,1.16,-.215)
	await frames(24*mult)
	state("beside pier")
	print("selected ",g.near.pos() if g.near else null)
	await interact()
	for i in 168*mult:
		await frames(1)
		if g.mode=="sit" and g.phase>=.99:break
	if g.mode!="sit":state("not sitting");quit(3);return
	state("resting")
	var old=g.yaw
	for i in 132*mult:
		g.look_delay=1.
		g.yaw=lerp_angle(old,-2.51,smoothstep(.0,1.,i/(125.*mult)))
		g.pitch=lerpf(-.115,-.164,smoothstep(.0,1.,i/(126.*mult)))
		await frames(1)
	await interact()
	await frames(57*mult)
	state("stood")
	tick_times.sort()
	print("Stats: ",total," frames  ",snappedf(total/((Time.get_ticks_usec()-start)*.000001),.1)," fps, median ",tick_times[tick_times.size()/2]," ms, p95 ",tick_times[int(tick_times.size()*.95)]," ms")
	if g.audio:
		for track in g.audio.get_children():track.stop()
		g.audio.queue_free()
		g.audio=null
		await frames(16)
	quit(0 if g.mode=="walk" else 4)
