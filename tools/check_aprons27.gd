extends "check_dorms.gd"
## Check projected apron centrelines in the live ground and movement systems.
## Coordinates span both seams, from the existing platform to the footpath.
const LINKS := [
	["第三教学楼通廊", Vector2(-963.282,1174.904), Vector2(-965.214,1171.985)],
	["东荣大厦北门", Vector2(-1088.515,1141.876), Vector2(-1095.983,1130.593)],
	["鸿鹄餐厅门前", Vector2(-481.471,711.273), Vector2(-486.660,712.132)],
	["北苑三公寓北侧", Vector2(-263.,289.25), Vector2(-263.,294.75)],
	["文苑九公寓南侧", Vector2(-515.140,877.547), Vector2(-514.282,882.412)],
	["中心图书馆东门", Vector2(-955.613,1085.009), Vector2(-958.518,1086.998)],
	["中心图书馆对侧", Vector2(-967.473,1090.681), Vector2(-973.174,1094.585)],
]
var probes := 0

func check_library_trees():
	var sites:PackedFloat32Array=load("res://nature/grove.res").get_meta("sites")
	var origin:=Vector2(-950.943,1081.812)
	var axis:=Vector2(.564967,.825114)
	for spot in [Vector2(-959.773,1079.786),Vector2(-954.717,1087.711)]:
		if game.town.surface(at(spot))!=3:fail("Unpaved library stair foot "+str(spot))
	var sides:=[0,0]
	for i in range(0,sites.size(),8):
		var p:=Vector2(sites[i],-sites[i+2])
		var u:=(p-origin).dot(axis)
		var v:=axis.cross(p-origin)
		if absf(u)>11.5 or v<0. or v>9.:continue
		sides[int(u>0.)]+=1
		if absf(u)<8.5:fail("Tree on stair apron "+str(p))
		for k in 12:
			if game.town.surface(at(p+Vector2.from_angle(k*TAU/12.)))!=1:
				fail("Library tree off grass "+str(p))
				break
	if sides!=[1,1]:fail("Library flanking trees "+str(sides))

func probe(a:Vector2,b:Vector2,label:String):
	var prev:=at(a)
	var n:=ceili(a.distance_to(b)*10.)
	for i in n+1:
		var p:=a.lerp(b,float(i)/n)
		var v:=at(p)
		var kind:int=game.town.surface(v)
		probes+=1
		if kind!=3 or absf(v.y-prev.y)>.17 or not game.clear_segment(prev,v):
			if errors<8:print(label," at ",p," surface=",kind," step=",v.y-prev.y)
			errors+=1
			break
		prev=v
	game.avatar.velocity=Vector3.ZERO
	game.avatar.position=at(a)
	if walk(b,label):walk(a,label)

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
	check_library_trees()
	for row in LINKS:
		var a:Vector2=row[1]
		var b:Vector2=row[2]
		# The existing shared cycle at (-957.485,1085.704) occupies a central
		# bay by the library. Walk on both sides of it, between the rails.
		var offsets:=[-6.1,-3.1,2.9,6.1] if row[0]=="中心图书馆东门" else [-1.5,0.,1.5]
		for u in offsets:
			var offset:Vector2=a.direction_to(b).orthogonal()*u
			probe(a+offset,b+offset,row[0])
	if game.town.surface(at(Vector2(-957.485,1085.704)))!=3:
		fail("Library cycle off paving")
	print("Aprons 2.7 links=",LINKS.size()," probes=",probes," walking ticks=",ticks," errors=",errors)
	game.queue_free()
	await create_timer(.2).timeout
	quit(1 if errors else 0)
