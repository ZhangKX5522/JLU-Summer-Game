extends "check_entrances.gd"
## godot --headless --path game -s "$PWD/tools/check_lv24.gd" -- --check
## Read the baked tile triangles and walk the actual entrance with the avatar.
const CENTRE := Vector2(-629.57,863.48)

func facade():
	var title := [Rect2(),Rect2(),Rect2(),Rect2()]
	var counts := [0,0,0,0]
	var openings: Array[Rect2] = []
	var upper := 0
	var curtain := 0
	var lintel := 0
	var floating := 0
	var pearl := 0
	var bounds := AABB(Vector3(-658.,0.,-901.),Vector3(50.,54.,72.))
	for node in game.town.get_children():
		if not node is MeshInstance3D or not node.name.begins_with("Tile_"):continue
		if not node.mesh.get_aabb().intersects(bounds):continue
		var arr: Array = node.mesh.surface_get_arrays(0)
		var vertices: PackedVector3Array = arr[Mesh.ARRAY_VERTEX]
		var colors: PackedColorArray = arr[Mesh.ARRAY_COLOR]
		for i in range(0,vertices.size(),3):
			var p := vertices[i]
			if not bounds.has_point(p):continue
			var xy := (Vector2(p.x,-p.z)-CENTRE).rotated(-A)
			var tag := roundi(colors[i].a*255.)
			if tag==5 and absf(xy.y+10.277)<.02 and absf(xy.x+16.87)<7.1:
				var face := Rect2(Vector2(xy.x,p.y),Vector2.ZERO)
				for j in [1,2]:
					var q := vertices[i+j]
					var u := (Vector2(q.x,-q.z)-CENTRE).rotated(-A)
					face = face.expand(Vector2(u.x,q.y))
				openings.append(face)
			for j in 3:
				p = vertices[i+j]
				xy = (Vector2(p.x,-p.z)-CENTRE).rotated(-A)
				if tag==16:
					if absf(xy.y+10.31)<.15 and absf(xy.x+12.84)<3.:
						var k := clampi(roundi((30.25-p.y)/4.12),0,3)
						var point2 := Vector2(xy.x,p.y)
						title[k] = title[k].expand(point2) if counts[k] else Rect2(point2,Vector2.ZERO)
						counts[k]+=1
					if absf(xy.y+16.42)<.16 and absf(p.y-6.19)<1.:lintel+=1
				if tag==5:
					if absf(xy.y+10.887)<.02 and p.y>38.:upper+=1
					if absf(xy.x-5.36)<2. and xy.y< -5.85 and xy.y> -6.5 and p.y>8.:curtain+=1
				if absf(xy.x-4.1)<18. and absf(xy.y+5.025)<.35 and p.y>45.3 and p.y<45.69:
					if absf(xy.x-5.36)<14.2:floating+=1
				if tag==0 and absf(xy.y+10.22)<.008 and absf(xy.x+16.87)<7.1 and p.y>44.:
					var c := colors[i]
					if c.r>.74 and c.b>c.r and c.g>=c.r:pearl+=1
	for k in 4:
		var box: Rect2=title[k]
		var mid := box.get_center()
		check(counts[k]>110 and mid.distance_to(Vector2(-12.84,30.25-4.12*k))<.04,
			"centred lettering",Vector3(mid.x,mid.y,counts[k]))
		for pane in openings:
			check(not box.grow(.5).intersects(pane),"letter overlapping glass",Vector3(k,pane.position.x,pane.position.y))
	check(openings.size()==22 and upper==24,"11 narrow and 4 ribbon windows",Vector3(openings.size(),upper,0))
	check(curtain>130 and pearl>0,"curved bay and white panels",Vector3(curtain,pearl,0))
	check(lintel>1800,"entrance motto",Vector3(lintel,0,0))
	check(floating==0,"unsupported original roof flashings",Vector3(floating,0,0))
	print("Lv lettering ",counts," windows ",openings.size()/2," upper ",upper/6," curved ",curtain," lintel ",lintel)

func approach(x:float, sign_y:float, start:float, stop:float):
	# The path must reach the footway without a sliver of grass in between.
	var end := CENTRE+Vector2(x,sign_y*stop).rotated(A)
	var near := CENTRE+Vector2(x,sign_y*start).rotated(A)
	var n := ceili(near.distance_to(end)*2.)
	for i in n+1:
		var q := point(near.lerp(end,float(i)/n))
		check(game.town.surface(q)==3,"Lv paved approach",q)
		samples+=1
	start_at(end,"Lv footway")
	go(near,4.2,"Lv approach")

func run():
	game=load("res://campus.tscn").instantiate()
	root.add_child(game)
	for i in 120:
		await physics_frame
		if game.ready_to_play:break
	if not game.ready_to_play:
		quit(1)
		return
	game.set_physics_process(false)
	await physics_frame
	facade()
	for offset in [-6.58,0.,6.58]:
		var entry := CENTRE+Vector2(5.23+offset,-16.47).rotated(A)
		var out := Vector2.UP.rotated(A)
		for k in 5:
			level("Lv tread",entry+out*(2.94-(k+.5)*.588),.144*(k+1))
		stairs("Lv doors",entry+out*4.3,entry+out*.55,.72)
	approach(5.23,-1.,20.17,51.7)
	approach(4.1,1.,15.81,42.87)
	approach(53.45,-1.,39.,52.6)
	for params in [[4.1,12.195,1.,.6],[53.45,-37.06,-1.,.449]]:
		var entry := CENTRE+Vector2(params[0],params[1]).rotated(A)
		var out := Vector2(0.,params[2]).rotated(A)
		stairs("Lv side entrance",entry+out*4.,entry+out*params[3],.48)
	print("Lv entrance checks ",samples," ticks ",ticks," errors ",errors)
	game.queue_free()
	await create_timer(.2).timeout
	quit(1 if errors else 0)
