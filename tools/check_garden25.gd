extends "check_fields.gd"
## Exercise the whole turnoff from the law faculty to the Mayflower junction.
## Check both the new asphalt and the pedestrian axis it replaced.
const CENTRE := Vector2(-685.,874.)
const AXIS := deg_to_rad(170.4)

func run():
	game=load("res://campus.tscn").instantiate()
	root.add_child(game)
	for i in 150:
		await physics_frame
		if game.ready_to_play:break
	if not game.ready_to_play:
		quit(1)
		return
	game.set_physics_process(false)
	await physics_frame
	var points=PackedVector2Array([
		Vector2(-574.,898.), Vector2(-677.,916.),
		Vector2(-772.,934.2), Vector2(-870.,953.)])
	var targets:=PackedVector2Array()
	var tests:=0
	var errors:=0
	for i in range(1,points.size()):
		var count:=ceili(points[i-1].distance_to(points[i])/.25)
		for j in count:
			var p:=points[i-1].lerp(points[i],float(j)/count)
			if j%20==0:targets.append(p)
			if game.town.surface(ground(p))!=2:
				errors+=1
				if errors<=3:print("Qiushi East gap ",p)
			tests+=1
	targets.append(points[-1])
	# The planting bed splits the walk. Test the main path and both diagonal
	# paths where they meet the round paving at the west end of the square.
	var plaza:=Vector2(226.5,-6.9)
	var walks:Array[PackedVector2Array]=[
		PackedVector2Array([Vector2(5.,0.),Vector2(93.,0.),Vector2(102.,14.),Vector2(124.,14.),
			Vector2(136.,0.),Vector2(178.,0.),Vector2(209.,-5.),plaza]),
		PackedVector2Array([Vector2(162.,7.6),Vector2(171.,22.),Vector2(214.,5.),plaza]),
		PackedVector2Array([Vector2(179.,-7.),Vector2(191.,-33.),Vector2(208.,-12.),plaza])]
	for walk in walks:
		var previous:=ground(CENTRE+walk[0].rotated(AXIS))
		for i in range(1,walk.size()):
			var count:=ceili(walk[i-1].distance_to(walk[i])/.25)
			for j in count:
				var p:=CENTRE+walk[i-1].lerp(walk[i],float(j+1)/count).rotated(AXIS)
				var q:=ground(p)
				if game.town.surface(q)!=3 or not game.clear_segment(previous,q):
					errors+=1
					if errors<=3:print("North garden obstruction or missing paving ",p," type ",game.town.surface(q))
				previous=q
				tests+=1
	for cycling in [false,true]:
		for direction in 2:
			errors+=traverse(targets,cycling,"Qiushi East")
			targets.reverse()
	print("Qiushi East and garden samples ",tests," errors ",errors)
	game.queue_free()
	quit(1 if errors else 0)
