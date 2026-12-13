extends SceneTree
## Sample the baked floor and sweep the game's actual walking capsule.
## No player input, rendering or state transitions are required.
func _initialize():
	run.call_deferred()

func track(label:String) -> PackedVector2Array:
	return FileAccess.get_file_as_bytes("res://../qa/"+label+".xy").to_vector2_array()

func run():
	var game=load("res://campus.tscn").instantiate()
	root.add_child(game)
	await physics_frame
	await physics_frame
	await physics_frame
	game.set_physics_process(false)
	var errors=0
	for label in ["boardwalk","southwalk"]:
		var ring=track(label)
		if ring.size()<200 or not game.ready_to_play:
			push_error("Bake the district before checking the lakes.")
			quit(1)
			return
		var length=0.
		var blocked=0
		var bad_floor=0
		var samples=0
		var offsets=[-.66,-.48,0.,.48,.66] if label=="boardwalk" else [0.]
		for i in ring.size():
			var d=ring[(i+1)%ring.size()]-ring[i]
			length+=d.length()
			for offset in offsets:
				var edge=ring[i]+d.normalized().orthogonal()*offset
				for j in 6:
					var p=edge+d*j/6.
					var a=Vector3(p.x,0,-p.y)
					a.y=game.town.level(a)
					if game.town.surface(a)==6 or (label=="boardwalk" and (game.town.surface(a)!=3 or absf(a.y-game.town.Grade.at(a)-.24)>.003)):
						if bad_floor<4:print(label," floor ",a," ",game.town.surface(a))
						bad_floor+=1
					var b=a+Vector3(d.x,0,-d.y)/6.
					b.y=game.town.level(b)
					if not game.clear_segment(a,b):
						if blocked<6:print(label," blocked ",a)
						blocked+=1
					samples+=1
		print(label," length ",snappedf(length,.01)," m, ",samples," checks, floor errors ",bad_floor,", obstructed ",blocked)
		errors+=bad_floor+blocked
	# Cross the cambered bridge in both directions and check the channel.
	for offset in [-1.25,0.,1.25]:
		for i in range(84):
			var a=Vector3(50.5+i*.25,0.,-643.+offset)
			a.y=game.town.level(a)
			var b=a+Vector3.RIGHT*.25
			b.y=game.town.level(b)
			if game.town.surface(a)==6 or not game.clear_segment(a,b):
				print("Bridge blocked at ",a)
				errors+=1
	for y in [628.,632.,637.,640.,648.,650.]:
		if game.town.surface(Vector3(61.,0.,-y))!=6:errors+=1
	print("Lake and bridge errors ",errors)
	game.queue_free()
	await create_timer(.2).timeout
	quit(1 if errors else 0)
