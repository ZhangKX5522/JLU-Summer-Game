extends "check_fields.gd"
## Walk the diagonal to the library, including the old overlap at the bend.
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
	var route:=PackedVector2Array([Vector2(-824.07,604.56),Vector2(-770.14,636.97),
		Vector2(-749.5,649.37),Vector2(-737.,656.9),Vector2(-727.,657.),Vector2(-708.,654.)])
	var errors:=0
	var samples:=0
	for i in range(1,route.size()):
		var a:=route[i-1]
		var b:=route[i]
		var count:=ceili(a.distance_to(b)*4.)
		for offset in [-2.6,0.,2.6]:
			var delta:Vector2=(b-a).normalized().orthogonal()*offset
			var previous:=ground(a+delta)
			for j in range(1,count+1):
				var q:=ground(a.lerp(b,float(j)/count)+delta)
				samples+=1
				if game.town.surface(q)!=2 or not game.clear_segment(previous,q):
					errors+=1
					if errors<=3:print("Blocked or unpaved ",q)
				previous=q
	var old_pole:=Vector2(-740.895,654.584)
	var lights:=FileAccess.get_file_as_bytes("res://world/lamps.jlu").to_vector3_array()
	if lights.is_empty() or game.town.surface(ground(old_pole))!=2:errors+=1
	for lamp in lights:
		if Vector2(lamp.x,-lamp.z).distance_to(old_pole)<3.:errors+=1
	var sites:PackedFloat32Array=load("res://nature/grove.res").get_meta("sites")
	var closest:=INF
	for j in range(0,sites.size(),8):
		var tree:=Vector2(sites[j],-sites[j+2])
		var sight:=Geometry2D.get_closest_point_to_segment(tree,Vector2(-785.,628.),Vector2(-694.74,693.88))
		closest=minf(closest,tree.distance_to(sight))
	if closest<7.99 or sites.is_empty():errors+=1
	print("North Gate to Yifu / road checks ",samples," nearest trunk ",closest," m errors ",errors)
	quit(int(errors!=0))
