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
	for row in Atlas.NAMES:
		var name:String=row[0]
		if not name.ends_with("公寓") or name.length()!=5:continue
		var a:=Vector2(row[1],row[2])
		var target:=Vector2(row[3],row[4])
		var direction:=a.direction_to(target)
		var zone=game.hud.zone_at(a)
		if zone<0 or game.hud.zones[zone][2]!=name:fail(name+" incorrect HUD address")
		if name in ["南苑四公寓","南苑七公寓","南苑八公寓"]:
			# Stop at the start of the flight. The higher steps live in
			# the tread index and are not part of the survey texture.
			for k in range(1,int((a.distance_to(target)-2.5)*4.)):
				if game.town.surface(at(a+direction*k*.25))==1:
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
	if seen.size()!=22:fail("Expected 22 unique residence halls")
	print("Residence pins=",seen.size()," ticks=",ticks," errors=",errors)
	game.queue_free()
	await create_timer(.2).timeout
	quit(1 if errors else 0)
