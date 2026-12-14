extends SceneTree
## Walk a capsule along all road centrelines and both cycle lines.
## Run after tools/bake.sh. Coordinates here use Blender XY in metres.
var game
var errors:=0
var probes:=0
var hits:Dictionary={}

func _initialize():
	run.call_deferred()

func foot(p:Vector2)->Vector3:
	var q:=Vector3(p.x,0.,-p.y)
	q.y=game.town.level(q)
	return q

func run():
	var filename:="res://../qa/ribbons17.json"
	var data=JSON.parse_string(FileAccess.get_file_as_string(filename)) if FileAccess.file_exists(filename) else null
	if not data is Array or data.is_empty() or not data[0] is Array or data[0].is_empty():
		push_error("Missing road ribbons. Run tools/bake.sh first.")
		quit(1)
		return
	var layers:Array=data[0]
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
	for row in layers:
		var n:int=row[2].size()/2
		var name:String=row[0]
		for fraction in [.25,.50,.75]:
			var last:Vector3
			for i in n:
				var v=row[2][i]
				var w=row[2][-1-i]
				var pt:=foot(Vector2(v[0],v[1]).lerp(Vector2(w[0],w[1]),fraction))
				if i>0:
					var pieces:=ceili(pt.distance_to(last)/.8)
					for j in pieces:
						var point:=last.lerp(pt,(j+1.)/pieces)
						var begin:=last.lerp(pt,float(j)/pieces)
						var contact:=foot(Vector2(point.x,-point.z))
						var kind:int=game.town.surface(contact)
						var reason:=""
						if kind!=2:reason="pavement"
						elif absf(contact.y-begin.y)>.32:reason="grade"
						elif not game.clear_segment(begin,contact):reason="collision"
						if reason:
							var key=name+" "+str(fraction)+" "+reason
							if not hits.has(key):hits[key]=[]
							hits[key].append(Vector2(point.x,-point.z))
							errors+=1
						probes+=1
				last=pt
	for key in hits:
		var group=hits[key]
		print(key," ",group.size()," ",group[0]," .. ",group[-1])
	print("Routes=",layers.size()," checks=",probes," flagged=",errors)
	game.queue_free()
	await create_timer(.2).timeout
	quit(1 if errors or not probes else 0)
