extends "check_entrances.gd"
## Run in a Godot game checkout. Inherit the 1.7 avatar test harness.
## godot --headless --path game -s "$PWD/tools/check_portals.gd" -- --check

func emba(x:float, depth:float)->Vector2:
	return Vector2(157.8,881.7)+Vector2(.85*x,-.917*depth).rotated(deg_to_rad(-35.3))

func east(x:float, depth:float)->Vector2:
	return Vector2(-702.51,1172.05)+Vector2(x,-depth).rotated(deg_to_rad(-100.))

func run():
	game=load("res://campus.tscn").instantiate()
	root.add_child(game)
	for i in 120:
		await physics_frame
		if game.ready_to_play: break
	if not game.ready_to_play:
		quit(1)
		return
	game.set_physics_process(false)
	await physics_frame
	for x in [19.1,20.0,21.2,22.3,23.4]:
		for i in 4:
			level("EMBA",emba(x,78.60+.36*i),.762-.151*i)
		stairs("EMBA",emba(x,86.),emba(x,73.78),.762)
	for x in [-2.4,-1.2,0.,1.2,2.4]:
		for i in 4:
			level("Wang east",east(x,33.76+.36*i),.616-.128*i)
		stairs("Wang east",east(x,62.),east(x,31.66),.616)
	for row in [[emba(20.,86.),emba(20.,73.)],[east(0.,45.),east(0.,31.)]]:
		var start:Vector2=row[0]
		var end:Vector2=row[1]
		start_at(start,"Entry")
		if go(end,4.2,"Run up"):go(start,4.2,"Run down")
	print("Portals samples=",samples," ticks=",ticks," max lag=",snappedf(lag,.001)," failures=",errors)
	game.queue_free()
	await create_timer(.2).timeout
	quit(1 if errors else 0)
