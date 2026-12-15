extends SceneTree
## From each residence map pin, walk to the actual door and back.
const Atlas=preload("res://ui/atlas.gd")
var game
var errors:=0
var ticks:=0
var dt:=1./Engine.physics_ticks_per_second

func _initialize():
	run.call_deferred()

func fail(message:String):
	print("Failed ",message," at ",game.avatar.position)
	errors+=1

func at(p:Vector2)->Vector3:
	var v:=Vector3(p.x,0.,-p.y)
	v.y=game.town.level(v)
	return v

func walk(dest:Vector2,label:String)->bool:
	var p:Vector3=game.avatar.position
	var a:=Vector2(p.x,-p.z)
	var n:=ceili(dest.distance_to(a)/(2.3*dt))
	for i in n:
		var q:=a.lerp(dest,(i+1.)/n)
		var v:Vector3=game.avatar.position
		game.walk(Vector3(q.x-v.x,0.,-q.y-v.z)/dt,dt,true)
		ticks+=1
		v=game.avatar.position
		var lag:=absf(v.y-game.town.level(v))
		if Vector2(v.x,-v.z).distance_to(q)>.02 or lag>.175:
			fail(label+" lost contact")
			return false
	return true

func resident_walks():
	# Sample the live return arcs too, not just the centreline on the map.
	var seen:={}
	var samples:=0
	for w in game.extras._walkers:
		if w.pin<61 or w.pin>69 or seen.has(w.pin):continue
		seen[w.pin]=true
		var length:float=2.*(w.line+PI*w.radius)
		var count:=ceili(length/.19)
		var prev:=Vector3.INF
		for j in count+1:
			var p:Vector3=w.sample(length*j/count).origin
			p.y=game.town.level(p)
			samples+=1
			if game.town.surface(p)!=3 or not game.extras._clear(p,game.town) \
					or (prev.is_finite() and absf(p.y-prev.y)>=.11):
				fail("Resident route %d interrupted at %s"%[w.pin,p])
				break
			prev=p
	if seen.size()!=9:fail("Expected nine Nanyuan routes")
	print("Resident routes=",seen.size()," samples=",samples)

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
	var seen:={}
	resident_walks()
	var south_only:=OS.get_cmdline_user_args().has("--south-only")
	for row in Atlas.NAMES:
		var name:String=row[0]
		if not name.ends_with("公寓") or name.length()!=5:continue
		if south_only and not name.begins_with("南苑"):continue
		var a:=Vector2(row[1],row[2])
		var target:=Vector2(row[3],row[4])
		var direction:=a.direction_to(target)
		var zone=game.hud.zone_at(a)
		if zone<0 or game.hud.zones[zone][2]!=name:fail(name+" incorrect HUD address")
		if name.begins_with("南苑"):
			var toward_door:= -1. if name=="南苑七公寓" else 1.
			if direction.y*toward_door<.8:fail(name+" incorrect facade")
			var shift:float=game.travel_to(a,atan2(-direction.x,direction.y))
			if shift<0. or shift>.02:fail(name+" could not arrive at the actual pin")
			# Three treads, checked at centre and either side of the door.
			for side in [-1.8,0.,1.8]:
				var prev:=-INF
				for k in 3:
					var p:=target+direction*(.4*k)+direction.orthogonal()*float(side)
					var tread:Vector2=game.town.paths.sample(at(p))
					if tread.y!=3. or tread.x-prev<.08:fail(name+" missing step at "+str(p))
					prev=tread.x
			# Stop at the start of the flight. The higher steps live in
			# the tread index and are not part of the survey texture.
			for k in range(1,int((a.distance_to(target)-2.5)*4.)):
				if game.town.surface(at(a+direction*k*.25)) not in [2,3]:
					fail(name+" missing path")
					break
		game.avatar.velocity=Vector3.ZERO
		game.avatar.position=at(a)
		if seen.has(name) or not game.clear_segment(at(a),at(a)):
			fail(name+" obstructed or duplicate pin")
			continue
		seen[name]=true
		var top:=target+direction*(.503 if name.begins_with("南苑") else -.25)
		if not walk(top,name):continue
		var beyond:=at(target+direction*2.)
		beyond.y=game.avatar.position.y
		if game.clear_segment(game.avatar.position,beyond):fail(name+" missing door")
		walk(a,name)
	var expected:=9 if south_only else 22
	if seen.size()!=expected:fail("Expected %d unique residence halls"%expected)
	print("Residence pins=",seen.size()," ticks=",ticks," errors=",errors)
	game.queue_free()
	await create_timer(.2).timeout
	quit(1 if errors else 0)
