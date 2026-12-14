extends SceneTree
var game
func _initialize():
	run.call_deferred()
func ground(p:Vector2)->Vector3:
	var a=Vector3(p.x,0,-p.y)
	a.y=game.town.level(a)
	return a
func run():
	game=load("res://campus.tscn").instantiate()
	root.add_child(game)
	for i in 12:await physics_frame
	game.set_physics_process(false)
	if not game.ready_to_play:
		quit(1)
		return
	var ring=FileAccess.get_file_as_bytes("res://../qa/sportwalk.xy").to_vector2_array()
	var errors=0
	if ring.size()<500:
		push_error("Bake the district before checking the fields")
		quit(1)
		return
	for offset in [0.,.45,-.45,.59,-.59]:
		var total=0
		var blocked=0
		var bad=0
		var step=0.
		for i in ring.size()-1:
			var d=ring[i+1]-ring[i]
			if d.length()>2.:continue
			var n=d.normalized().orthogonal()
			var start=ring[i]+n*offset
			for j in 6:
				var p=start+d*j/6.
				var a=ground(p)
				var b=ground(p+d/6.)
				step=max(step,abs(a.y-b.y))
				total+=1
				if not game.clear_segment(a,b):
					blocked+=1
					if blocked<=3:print("block ",p)
				var h=a.y-game.town.Grade.at(a)
				if game.town.surface(a)!=3 or abs(h-.225)>.01:
					bad+=1
					if bad<=4:print("height ",p," ",h)
		errors+=blocked+bad
		print(offset," total=",total," blocked=",blocked," floor=",bad," step=",step)
	for rec in [[-116.,620.,115.,40.4,0.,[-99.,0.,99.],[0.]],[-116.,730.,72.,51.5,0.,[-54.,0.,54.],[-17.,17.]],[-447.5,582.4,54.8,33.55,-.165,[-20.,20.],[0.]],[-328.,573.,54.1,18.85,-.10,[0.],[0.]]]:
		var gates=0
		var open=0
		var misses=0
		for axis in [0,1]:
			for side in [-1,1]:
				var u=Vector2.RIGHT.rotated(rec[4]+axis*PI/2)
				var v=Vector2.DOWN.rotated(rec[4]+axis*PI/2)
				var c=Vector2(rec[0],rec[1])+v*side*rec[3-axis]
				for x in rec[5+axis]:
					var pt=c+u*x
					gates+=1
					if game.clear_segment(ground(pt-v*1.1),ground(pt+v*1.1)):open+=1
					else:print("blocked gate ",pt)
				for x in range(-int(rec[2+axis])+1,int(rec[2+axis])):
					var edge=false
					for k in rec[5+axis]:
						if absf(float(x)-k)<2.:edge=true
					if edge:continue
					var pt=c+u*x
					if game.clear_segment(ground(pt),ground(pt)):
						misses+=1
						if misses<3:print("mesh gap ",pt)
		errors+=gates-open+misses
		print(rec[0]," ",rec[1]," open ",open," / ",gates," gaps=",misses)
	for x in [-215.,-17.,-116.,-170.,-62.]:
		for c in [[570.,10.],[670.,9.8],[792.,11.]]:
			if not (x==-116. or (x in [-215.,-17.])==(c[0]==570.)):continue
			var count=0
			var first=Vector2.ZERO
			for i in range(100):
				var pt=Vector2(x,c[0]-c[1]+i*c[1]/50.+.7 if c[0]==670. else c[0]-c[1]+i*c[1]/50.)
				if not game.clear_segment(ground(pt),ground(pt+Vector2.DOWN*c[1]/50.)):
					if count==0:first=pt
					count+=1
			errors+=count
			if count:print("approach blocked ",first," ",count)
	errors+=check_mingzhi()
	game.queue_free()
	await create_timer(.2).timeout
	quit(1 if errors else 0)

# The bake emits alternating centre / miter normal pairs in Blender XY.
# Use the ribbon itself, including the two curves and the stadium junction.
func check_mingzhi()->int:
	var strip=FileAccess.get_file_as_bytes("res://../qa/mingzhi.xy").to_vector2_array()
	if strip.size()<100 or strip.size()%2!=0:
		push_error("Bake the district to generate qa/mingzhi.xy")
		return 1
	var errors=0
	for offset in [0.,-4.35,4.35,-6.47,6.47,-2.575,2.575]:
		var path=PackedVector2Array()
		for j in range(0,strip.size(),2):
			path.append(strip[j]+strip[j+1]*offset)
		# Stay a metre inside the end caps of the rasterized road.
		path[0]+=path[0].direction_to(path[1])
		path[-1]+=path[-1].direction_to(path[-2])
		var bad=0
		var blocked=0
		var samples=0
		var sidewalk=absf(offset)>5.15
		for j in path.size()-1:
			var a=ground(path[j])
			var count=ceili(path[j].distance_to(path[j+1])/.25)
			for i in range(1,count+1):
				var pt=path[j].lerp(path[j+1],float(i)/count)
				var b=ground(pt)
				var kind=game.town.surface(b)
				# The south sidewalk crosses the stadium entrance and Wen Yuan Road.
				var crossing=offset<0 and (pt.distance_to(Vector2(-418.,624.5))<10. or pt.distance_to(Vector2(-504.,641.8))<10.)
				var expected=3 if sidewalk and not crossing else 2
				var height=b.y-game.town.rise(b)
				var paved=kind==expected or (sidewalk and crossing and kind==3)
				# The granite lip and the dropped kerb at a crossing have
				# different profiles. On ordinary spans test the full rise.
				var correct:bool=absf(height-.057)<.01 if kind==2 else height>=.073 and height<=.202
				if not paved or not correct:
					bad+=1
					if bad==1:print("Mingzhi surface ",pt," kind ",kind," height ",height)
				if not game.clear_segment(a,b):
					blocked+=1
					if blocked==1:print("Mingzhi collision ",pt)
				a=b
				samples+=1
		print("Mingzhi ",offset," samples=",samples," floor=",bad," blocked=",blocked)
		errors+=blocked+bad
		if sidewalk or absf(offset)==2.575:
			if offset<0:path.reverse()
			errors+=traverse(path,not sidewalk)
	return errors

# Run the live CharacterBody3D through each carriageway and both sidewalks.
# The curve provides steering targets, never position corrections during transit.
func traverse(path:PackedVector2Array,cycling:bool,label:="Mingzhi")->int:
	if cycling and game.mode!="ride":
		game.selected=game.street.intro_bike
		game.selected.active(false)
		game.begin("ride")
	var d=path[1]-path[0]
	var landing=game.travel_to(path[0],atan2(-d.x,d.y))
	if landing<0 or landing>.05 or game.front_wheel.disabled==cycling:
		print(label," failed start ",path[0]," landing=",landing)
		return 1
	var dt=1./Engine.physics_ticks_per_second
	var distance=0.
	for i in range(1,path.size()):
		var target=ground(path[i])
		var ticks=0
		while true:
			var a=game.avatar.position
			var delta=target-a
			delta.y=0.
			if delta.length()<.18:break
			if cycling:
				game.heading=atan2(-delta.x,-delta.z)
				game.ride(Vector2(0.,-1.),dt)
			else:
				game.walk(delta.normalized()*1.78,dt,true)
			ticks+=1
			if game.avatar.get_slide_collision_count()>0 or ticks>500:
				print(label," blocked ",game.mode," ",a," target ",target)
				return 1
			distance+=a.distance_to(game.avatar.position)
		game.yaw=game.heading
		game.follow(1.)
	print(label," ",game.mode," ",path[0]," to ",path[-1]," travelled=",snappedf(distance,.01)," m")
	return 0 if distance>265. else 1
