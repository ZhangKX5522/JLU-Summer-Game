extends "check_dorms.gd"
## Check the live Nanyuan ground and collisions, including the east-west
## lane between the two pedestrian courts. Coordinates in map metres.
var probes := 0

func axis(u:float, v:float) -> Vector2:
	var tangent := Vector2(44.9,202.).normalized()
	return Vector2(-256.6,941.) + tangent*v + Vector2(tangent.y,-tangent.x)*u

func beds():
	# Each bed has a raised soil centre and two 19 cm coping stones.
	# The 50 cm survey rounds the narrow edges, so sample a short section.
	var plots:=[
		Vector3(-12.7,30.,4.9),Vector3(3.9,31.,3.75),
		Vector3(-12.3,56.,4.3),Vector3(4.35,55.,4.5),
		Vector3(-13.1,81.,5.5),Vector3(4.75,84.,4.6),
		Vector3(-12.6,134.,4.9),Vector3(4.65,133.,4.8),
		Vector3(-12.45,160.,4.2),Vector3(6.3,161.,7.6),
		Vector3(-12.9,186.,5.1),Vector3(4.55,187.,4.8),
	]
	for plot:Vector3 in plots:
		var centre:=at(axis(plot.x,plot.y))
		if game.town.surface(centre)!=1 or absf(centre.y-game.town.rise(centre)-.143)>.01:
			fail("Bed centre at "+str(centre))
		for side in [-1.,1.]:
			var rail:=false
			for k in range(-4,5):
				var rim:=at(axis(plot.x+side*(plot.z*.5-.1),plot.y+k*.25))
				if absf(rim.y-game.town.rise(rim)-.274)<.01:rail=true
			if not rail:fail("Missing bed edge at "+str(centre))
	print("Nanyuan 2.7 low flower beds=",plots.size())

func trees():
	var sites:PackedFloat32Array=load("res://nature/grove.res").get_meta("sites")
	var grove:=PackedVector2Array([Vector2(-29,911),Vector2(-12,904),Vector2(17,898),
			Vector2(38,894),Vector2(73,941),Vector2(56,942),Vector2(29,951),Vector2(-15,960)])
	var tangent:=Vector2(44.9,202.).normalized()
	var counts:=[0,0,0]
	for i in range(0,sites.size(),8):
		var p:=Vector2(sites[i],-sites[i+2])
		var delta:=p-Vector2(-256.6,941.)
		var u:=delta.cross(tangent)
		var v:=delta.dot(tangent)
		if Geometry2D.is_point_in_polygon(p,grove):
			counts[2]+=1
		elif u> -21. and u<14. and ((v>18. and v<102.) or (v>115. and v<201.)):
			counts[int(v>108.)]+=1
			if sites[i+4]>.51:fail("Full-size avenue tree on court at "+str(p))
		else:continue
		for k in 12:
			if game.town.surface(at(p+Vector2.from_angle(k*TAU/12.)*.85))!=1:
				fail("Roots on paving at "+str(p))
				break
	print("Nanyuan 2.7 trees, two courts and north grove ",counts)
	if counts[0]!=5 or counts[1]!=5 or counts[2]<61:fail("Check Nanyuan plantings")

func path_check(line:Array, label:String, cross_streets:bool=false):
	for j in range(1,line.size()):
		var a:Vector2=line[j-1]
		var b:Vector2=line[j]
		var count:=ceili(a.distance_to(b)*5.)
		var prev:=at(a)
		for i in count+1:
			var p:=a.lerp(b,float(i)/count)
			var v:=at(p)
			var kind:int=game.town.surface(v)
			probes+=1
			if (kind!=3 and not (cross_streets and kind==2)) or absf(v.y-prev.y)>.172 or not game.clear_segment(prev,v):
				fail("%s interrupted at %s (kind %d, delta %.3f)"%[label,p,kind,v.y-prev.y])
				break
			prev=v
	# Use the same CharacterBody3D and movement as residence access.
	for _pass in 2:
		game.avatar.velocity=Vector3.ZERO
		game.avatar.position=at(line.front())
		for j in range(1,line.size()):
			if not walk(line[j],label):break
		line.reverse()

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
	game.set_wheels(false)
	await physics_frame
	beds()
	trees()
	# Five unobstructed walking lines across both squares. Stop clear of
	# the three real cross streets, then check the full route across them.
	for span in [Vector2(19.,101.),Vector2(115.,202.)]:
		for u in [-8.,-6.,-4.,-2.,0.]:
			path_check([axis(u,span.x),axis(u,span.y)],"Grey courts")
	# Four 2.56 m links pass between the flowerbeds to the dorm aprons.
	for v in [43.,67.,148.,172.]:
		for offset in [-.65,0.,.65]:
			var end_u:=12. if v<108. else 23.
			path_check([axis(-29.,v+offset),axis(end_u,v+offset)],"Bed crossings")
	path_check([axis(-4.,11.),axis(-4.,108.),axis(-4.,209.)],"Cross streets",true)
	for v in [11.,108.5,209.]:
		if game.town.surface(at(axis(-4.,v)))!=2:fail("Missing cross street "+str(v))
	# Two paths in the northern grove converge at the door of No. 9.
	path_check([Vector2(-21,956.92),Vector2(-3,949),Vector2(11,939),
			Vector2(19,961),Vector2(20.82,972.11)],"No. 9 approach")
	path_check([Vector2(11,939),Vector2(19,932),Vector2(28,943),
			Vector2(39,958),Vector2(53,967)],"Grove fork")
	path_check([Vector2(69,975),Vector2(106,1031),Vector2(102,1104),
			Vector2(95,1115.3),Vector2(34,1113.5)],"No. 9 outer apron")
	print("Nanyuan 2.7 ground probes=",probes," walking ticks=",ticks," errors=",errors)
	game.queue_free()
	await create_timer(.2).timeout
	quit(1 if errors else 0)
