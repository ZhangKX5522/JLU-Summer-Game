extends SceneTree
## Compare the campaign crowd to contact geometry, with and without
## player avoidance. Run --headless --fixed-fps 60 ... -- --check.
const Book=preload("res://after/contacts.gd")
var game
var e
var failed:=0
var checks:=0
var samples:=0

func _initialize():
	if not "--check" in OS.get_cmdline_user_args():quit(2)
	else:run.call_deferred()

func run():
	game=load("res://campus.tscn").instantiate()
	game.waiting_for_intro=true
	game.session=preload("res://after/session.gd").new()
	game.session.start(false,false,true)
	root.add_child(game)
	while not game.ready_to_play:await physics_frame
	game.set_physics_process(false)
	game.trip=preload("res://after/ride.gd").new()
	game.trip.setup(game)
	game.session.attach(game,"")
	await physics_frame
	e=game.extras
	survey()
	for j in Book.PEOPLE.size():
		await inspect(j)
	print("checks ",checks," samples ",samples," failures ",failed)
	game.session.detach()
	game.queue_free()
	await process_frame
	quit(int(failed>0))

func inspect(j:int):
	var origin:=Book.stand(j)
	var axis:=Book.side(j).inverse()
	var seen:={}
	game.avatar.position=game.session.community.points[j]+Book.side(j).z*1.6
	game.session.community.step(0.)
	await physics_frame
	for w in e._walkers:
		if w.group==e.CYCLING or w.role!=e.Visitor.WALK or w.center.distance_to(origin)>w.line*.5+w.radius+4.:continue
		var key=str(w.pin)+"_"+str(w.member)+"_"+str(w.center)
		if seen.has(key):continue
		seen[key]=true
		var closest:=INF
		var closest_at:=Vector3.ZERO
		var issues:={}
		for i in ceili(24.*(w.line+PI*w.radius)):
			var frame:Transform3D=w.sample(i/12.)
			var p:=frame.origin
			frame.origin.y=game.town.level(p)
			if p.distance_squared_to(origin)>8.*8.:continue
			if not e._clear(frame.origin,game.town) and not issues.has("body"):issues.body=frame.origin
			if game.town.surface(frame.origin)!=3 and not issues.has("surface"):issues.surface=frame.origin
			for mode in 4:
				var pos:=frame.origin
				if mode:
					var player:Vector3=frame.origin+frame.basis.x*(mode-2)*.45
					w.last=-1.
					pos=e._avoid(w,frame,player,game.town,.016).origin
				var at:Vector3=axis*(pos-origin)
				var side:=Vector2(maxf(0.,absf(at.x+.31)-.57),maxf(0.,absf(at.z)-.3)).length()
				var person:=Vector2(at.x-.59,at.z+.18).length()-.33
				if closest>minf(side,person):
					closest=minf(side,person)
					closest_at=pos
				samples+=1
			w.side=0.
		if not is_finite(closest):continue
		checks+=1
		print("stand ",j," path ",w.pin," member ",w.member," clearance ",snappedf(closest,.01),"m")
		if closest<.32 or not issues.is_empty():
			failed+=1
			push_error("Clearance issue at %s: %s"%[closest_at,issues])

func survey():
	var seen:={}
	for w in e._walkers:
		if w.group==e.CYCLING or w.role!=e.Visitor.WALK:continue
		var key=str(w.pin)+"_"+str(w.member)+"_"+str(w.center)
		if seen.has(key):continue
		seen[key]=true
		if not (e.KIOSKS.has(w.pin) or e.SETBACKS.has(w.pin) or w.pin==67):continue
		var last:=Vector3.INF
		checks+=1
		for i in ceili(24.*(w.line+PI*w.radius)):
			var p:Vector3=w.sample(i/12.).origin
			p.y=game.town.level(p)
			samples+=1
			# The survey includes individual curb rises of up to 12 cm.
			if game.town.surface(p)!=3 or (last.is_finite() and absf(last.y-p.y)>.125) or not e._clear(p,game.town):
				failed+=1
				push_error("Interrupted pavement on path %s at %s"%[w.pin,p])
				break
			last=p
