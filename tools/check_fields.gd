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
	for rec in [[-116.,620.,115.,40.4,0.,[-99.,0.,99.],[0.]],[-116.,730.,72.,51.5,0.,[-54.,0.,54.],[-17.,17.]],[-447.5,591.5,54.8,33.55,-.13,[-20.,20.],[0.]],[-328.,578.,53.6,18.2,-.10,[0.],[0.]]]:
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
	game.queue_free()
	await create_timer(.2).timeout
	quit(1 if errors else 0)
