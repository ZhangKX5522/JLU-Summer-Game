extends SceneTree
## Run with --headless --fixed-fps 60. Drive the real Jolt capsule along an
## aisle, up/down any steps, then reverse all the way to the exit.
const Doors=preload("res://interiors/doors.gd")
const ROUTES={
	"dingxin":[[0.,-2.],[29.,-2.]],
	"central":[[-1.1,7.7],[-1.1,-7.8]],
	"law":[[-2.,8.43],[-2.,-8.85]],
	"hupan":[[-2.95,11.2],[-2.95,-12.]],
	"shenzi":[[-4.55,10.97],[-4.55,-10.66]],
	"jingxin":[[2.93,8.44],[2.93,-7.7],[6.8,-7.7]],
	"lisiguang":[[2.35,7.45],[2.35,-7.],[6.,-7.]],
	"yifu":[[-2.98,-7.06],[-2.98,7.75],[-4.68,7.75]],
	"third":[[0.,-4.86],[0.,5.28]],
	"cuiwen":[[-2.87,-3.66],[0.,-3.66],[0.,2.66]],
}
var failures:=0
var room
func _initialize():
	run.call_deferred()

func check(ok:bool,why:String):
	if not ok:
		failures+=1
		push_error(room.site[0]+" "+why)

func drive(x:float,z:float)->bool:
	for tick in 1700:
		var p:Vector3=room.avatar.position
		var dir:=Vector3(x,p.y,z)-p
		if dir.length()<.026:return true
		room.walk(dir.normalized()*2.7,1./60.)
		var q:Vector3=room.avatar.position
		if p.distance_to(q)<.0001 or absf(p.y-q.y)>.21:
			check(false,"blocked %s to %s at %s"%[p,Vector2(x,z),q])
			return false
	check(false,"cannot reach "+str(Vector2(x,z)))
	return false

func run():
	for title in Doors.SITES:
		room=load("res://interiors/room.tscn").instantiate()
		var settings=preload("res://ui/preferences.gd").new()
		settings.values[4]=0
		var state={"title":title,"hour":13.5,"season":1,"weather":0,"ev":0.,"hud":false}
		if not room.prepare(state,settings):
			push_error(title+" failed to load")
			quit(1)
			return
		root.add_child(room)
		await physics_frame
		await physics_frame
		var p:Vector3=room.avatar.position
		var query:=PhysicsShapeQueryParameters3D.new()
		query.shape=room.avatar.get_child(0).shape
		query.collision_mask=1
		var space=root.world_3d.direct_space_state
		for q in [p]+room.exits:
			query.transform=Transform3D(Basis.IDENTITY,q+room.avatar.get_child(0).position)
			check(space.intersect_shape(query).is_empty(),"insufficient clearance "+str(q))
			var ray=PhysicsRayQueryParameters3D.create(q+Vector3.UP*.08,q-Vector3.UP*.1,1)
			var hit=space.intersect_ray(ray)
			check(hit and absf(hit.position.y-q.y)<.02,"off ground "+str(q))
		var path=ROUTES[room.site[0]].duplicate()
		check(room.at_door(),"initial exit")
		for to in path:
			if not drive(to[0],to[1]):break
		var end:Vector3=room.avatar.position
		if room.site[0] in ["jingxin","yifu","lisiguang"]:check(room.at_door(),"far exit")
		path.reverse()
		for to in path:
			if not drive(to[0],to[1]):break
		drive(p.x,p.z)
		check(room.at_door() and room.avatar.position.distance_to(p)<.06,"return")
		check(room.avatar.test_move(room.avatar.transform,Vector3.RIGHT*60.),"missing right boundary")
		check(room.avatar.test_move(room.avatar.transform,Vector3.LEFT*60.),"missing left boundary")
		state.merge({"hour":23.999,"season":3,"weather":2,"rate":1.,"auto_season":true},true)
		room.active=true
		room._physics_process(.12)
		check(state.season==0 and state.weather==0 and state.hour<.01,"winter rollover")
		print(room.site[0]," ",p," via ",end," return ",room.avatar.position," exits=",room.exits.size())
		room.free()
	print("Walks ",ROUTES.size()," failures ",failures)
	quit(int(failures!=0))
