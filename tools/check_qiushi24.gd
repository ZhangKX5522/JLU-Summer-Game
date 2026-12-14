extends "check_fields.gd"
## The east-west journey must work as one continuous ride across the old seam.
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
		Vector2(-199,826),Vector2(-335,853.5),Vector2(-379.2,863),
		Vector2(-460.5,878),Vector2(-574,898),Vector2(-677,916)])
	var errors:=0
	var tests:=0
	var targets:=PackedVector2Array()
	for i in range(1,points.size()):
		var count:=ceili(points[i].distance_to(points[i-1])/.25)
		for j in count:
			var p:=points[i-1].lerp(points[i],float(j)/count)
			if j%20==0:targets.append(p)
			if game.town.surface(ground(p))!=2:
				errors+=1
				if errors<=3:print("Gap in asphalt ",p)
			tests+=1
	targets.append(points[-1])
	for cycling in [false,true]:
		for direction in 2:
			errors+=traverse(targets,cycling,"Qiushi")
			targets.reverse()
	print("Qiushi surface points ",tests," errors ",errors)
	game.queue_free()
	quit(1 if errors else 0)
