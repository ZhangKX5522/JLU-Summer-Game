extends SceneTree
## Audit all static routes against the actual exported collision and height
## survey. Use the same frame calculation as the live crowd.
const V=preload("res://actor/visitor.gd")
var game
var errors:=0
var probes:=0
var catches:=0
func _initialize():run.call_deferred()
func check(ok:bool,description:String):
	if not ok:errors+=1;print("FAIL ",description)

func audit(w):
	if w.role==V.READ:
		var feet=w.center+w.forward*.42
		check(absf(feet.y-game.town.level(feet))<.048,"Reader feet "+str(w.center))
		return
	var length=2.*(w.line+PI*w.radius)
	var count=maxi(1,ceili(length/.38))
	var prev=Vector3.INF
	var worst=0.
	var blocked=0
	var dry=0
	var first=Vector3.INF
	for j in count+1:
		var pose=w.sample(length*j/count)
		var p=pose.origin
		p.y=game.town.level(p)
		var ok=game.extras._clear(p,game.town) and Vector2(p.x,p.z).distance_to(Vector2(-1067.797,-1023.844))>13.
		var kind=game.town.surface(p)
		if kind not in [2,3] and w.role not in [V.DRIBBLE,V.RUN]:
			dry+=1
			if not first.is_finite():first=p
		if w.role==V.RIDE:
			for offset in [-.68,.68]:
				var q=p+pose.basis.z*offset
				if not game.extras._clear(q,game.town) or absf(game.town.level(q)-p.y)>.07:ok=false
		if not ok:
			blocked+=1
			if not first.is_finite():first=p
		if prev.is_finite():worst=maxf(worst,absf(p.y-prev.y))
		prev=p
		probes+=1
	check(blocked==0 and dry==0 and worst<.11,
			"route %d role %d origin %s shift %.2f blocked %d ground %d step %.3f first %s"%
			[w.pin,w.role,str(w.center)+" r="+str(w.radius),w.member,blocked,dry,worst,str(first)])

func seek(x:float,y:float,h:float,season:=1,weather:=0):
	var p=Vector3(x,0,-y)
	p.y=game.town.level(p)
	game.climate.hour=h
	game.climate.season=season
	game.climate.weather=weather
	game.climate.apply(0.,true)
	game.extras._target=Vector3.INF
	game.extras.update_local(1./60.,p,game.town)
	var roles=[0,0,0,0,0,0]
	for w in game.extras._walkers:
		if w.student and w.student.visible:
			roles[w.role]+=1
			if w.role==V.WALK and weather==1:
				check(w.student.umbrella and w.student.umbrella.visible,"Rain shelter")
			if season==3 and w.student.position.distance_to(p)<15.:
				check(w.student.breath.visible,"Frost breath")
			if w.role==V.RIDE:check(w.student.cycle_visual.visible,"Pedal cycle")
			if w.role==V.READ:
				check(w.student.note.visible,"Reader book")
				for bone in [8,15]:
					var palm=w.student.rig.get_bone_pose(bone)*Vector3(0,-.07,0)
					var page=w.student.note.transform.affine_inverse()*palm
					check(absf(page.x)<.156 and absf(page.z)<.105 and absf(page.y)<.042,"Palm below book")
			if w.role==V.WALK and weather==1:
				var grip=w.student.rig.get_bone_pose(16).origin
				check(grip.distance_to(w.student.umbrella.position)<.001,"Umbrella grip")
	print("time %.2f season %d weather %d eye (%d,%d) roles "%[h,season,weather,x,y],roles)
	return roles

func studio():
	var extras=game.extras
	game.cam.position=Vector3(20.,9.,-117.)
	game.climate.hour=9.81
	game.climate.apply(0.,true)
	game.photo.active=true
	extras.studio_time(0.)
	var start=extras._clock
	var person
	for w in extras._walkers:
		if w.role==V.WALK and w.pin==54 and w.student:person=w;break
	if person==null:
		check(false,"Studio attendee")
		return
	var before=person.student.transform
	extras.studio_time(1.5)
	check(before.origin.distance_to(person.student.position)>1.,"Movie motion")
	extras.studio_time(0.)
	check(before.is_equal_approx(person.student.transform) and extras._clock==start,"Movie rewind")
	game.photo.active=false

func run():
	game=load("res://campus.tscn").instantiate()
	root.add_child(game)
	while not game.ready_to_play:await physics_frame
	game.set_physics_process(false)
	await physics_frame
	var extras=game.extras
	extras.update_local(.1,game.HOME,game.town)
	var seen:={}
	for w in extras._walkers:
		var id=[w.center,w.radius,w.member]
		if id in seen:continue
		seen[id]=1
		audit(w)
	print("profiles ",extras._walkers.size()," distinct tracks ",seen.size()," clearance samples ",probes)
	check(seek(-325,717,6.45)[V.RUN]>=6,"Morning run")
	var normal=seek(111,805,10.61)
	var peak=seek(111,805,9.84)
	check(peak[V.WALK]>normal[V.WALK] and peak[V.RIDE]>0,"Class change")
	check(seek(-89,917,11.92)[V.WALK]>seek(-89,917,14.5)[V.WALK],"Lunch")
	check(seek(-290,262,21.56)[V.WALK]>seek(-290,262,3.)[V.WALK],"Return")
	var books=seek(25,115,14.)
	check(books[V.READ]>0 and books[V.PHONE]>0,"Reading and mobile")
	var rain=seek(25,115,14.,1,1)
	check(rain[V.WALK]>0 and rain[V.READ]==0,"Rain")
	var snow=seek(25,115,9.8,3,2)
	check(snow[V.WALK]>0 and snow[V.READ]==0,"Snow")
	var hoop=seek(-124,701,18.)
	check(hoop[V.DRIBBLE]>0,"Evening exercise")
	extras.ball_hit.connect(func(_v):catches+=1)
	for i in 180:extras.update_local(1./60.,Vector3(-124,1,-701),game.town)
	check(catches>1,"Basketball contact")
	check(seek(-124,701,18.,3,0)[V.DRIBBLE]==0,"No basketball on snow")
	studio()
	var start=Time.get_ticks_usec()
	for i in 360:extras.update_local(1./60.,Vector3(15,8,-105),game.town)
	print("mean local update %.3f ms, contacts %d, failures %d"%[(Time.get_ticks_usec()-start)/360000.,catches,errors])
	quit(int(errors!=0))
