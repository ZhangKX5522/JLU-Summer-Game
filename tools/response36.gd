extends SceneTree
## Isolated outdoor contact, response and patrol checks on the live campus.
## Use -- --check. Session saves and pictures only go to qa/v36/response.
const OUT="res://../qa/v36/response/"
const Session=preload("res://after/session.gd")
const Visitor=preload("res://actor/visitor.gd")
var s=Session.new()
var g
var r
var bad:=0
var checked:=0
var headless:=DisplayServer.get_name()=="headless"

func _initialize():
	if not "--check" in OS.get_cmdline_user_args():quit(2)
	else:run.call_deferred()

func check(ok:bool,desc:String):
	print("CHECK ",desc," ",ok)
	checked+=1
	if not ok:
		push_error(desc)
		bad+=1

func tick(n:int):
	for i in n:
		s.tick(1./60.)
		g.extras.update_local(1./60.,g.avatar.position,g.town)

func view(tag:String,actor:Visitor,offset:Vector3):
	if headless:return
	var eye:=actor.global_position+offset
	g.cam.look_at_from_position(eye,actor.global_position+Vector3.UP*1.09)
	g.cam.reset_physics_interpolation()
	g.trees.update_view(eye)
	s.panel.step(0.)
	for frame in 5:await RenderingServer.frame_post_draw
	check(root.get_texture().get_image().save_jpg(OUT+tag+".jpg",.96)==OK,"image "+tag)

func eye()->Vector3:
	return g.avatar.position+Vector3.UP*1.36

func centre(actor:Visitor)->Vector3:
	return actor.to_global(actor.rig.get_bone_pose(1)*Vector3(0,.22,0))

func settle():
	s.context()
	check(s.actions.any(func(o):return o.id=="patrol_register"),"registration offered")
	s.act("patrol_register")
	tick(2)
	check(s.alert_level()==0 and r._active.is_empty(),"settled")

func contact():
	var actor:Visitor=s.community.stalls[0].cast.nodes.partner.actor
	var p:=centre(actor)
	var o:=eye()
	var hit:Dictionary=s.weapons.cast(o,p).person
	print("STAND ",o," -> ",p," ",hit)
	check(hit.get("who")=="contact_0","contact torso")
	check(r.trace(o,o.lerp(p,.5)).is_empty(),"segment clipped before actor")
	check(r.trace(o,o).is_empty(),"empty segment")
	g.session=null
	check(r.trace(o,p).is_empty(),"roaming disabled")
	g.session=s
	r.respond(4,o,p,{})
	r.respond(1,o,o+Vector3.UP*32,{})
	check(r._active.is_empty() and s.alert_level()==0,"empty swing and distant impact")
	# A wall only a few steps from a stall must also occlude near misses.
	var wall:=StaticBody3D.new()
	var block:=CollisionShape3D.new()
	var shape:=BoxShape3D.new()
	shape.size=Vector3(1.4,2.,.14)
	block.shape=shape
	wall.add_child(block)
	wall.position=o.lerp(p,.84)
	wall.rotation.y=atan2(o.x-p.x,o.z-p.z)
	g.add_child(wall)
	await physics_frame
	var path:Dictionary=s.weapons.cast(o,p)
	r.respond(1,o,path.point,path.person)
	check(path.person.is_empty() and path.solid and s.alert_level()==0 and actor.alarm==0.,"wall shields nearby contact")
	wall.free()
	await physics_frame
	var close:=p+actor.global_basis.x*.65
	var miss:Dictionary=r.trace(o,close)
	print("MISS ",close," ",miss)
	check(miss.is_empty(),"near miss")
	r.respond(3,o,close,miss)
	tick(9)
	check(s.alert_level()==1 and actor.alarm>.44 and not actor.body.material_overlay,"duck and warn")
	tick(331)
	check(s.alert_level()==0 and actor.alarm==0. and s.d.alert.claims.is_empty(),"warning expired")
	hit=s.weapons.cast(o,centre(actor)).person
	if hit.is_empty():return
	var wrist:=actor.rig.get_bone_pose(8).origin
	r.respond(1,o,hit.point,hit)
	tick(11)
	check(s.alert_level()==2 and s.d.alert.witness=="contact_0","local report")
	check(actor.alarm>.7 and actor.body.material_overlay!=null and actor.rig.get_bone_pose(8).origin.y>wrist.y+.22,"guard and paint")
	await view("contact",actor,Vector3(-1.84,1.55,2.26))
	var copy:=Session.new()
	copy.slot.path=s.slot.path
	check(s.save() and copy.restore() and copy.d.alert==s.d.alert,"active report restored")
	var count:int=s.d.alert.log.size()
	r.respond(2,o,hit.point,hit)
	check(s.alert_level()==2 and count==s.d.alert.log.size(),"burst produces one notice")
	g.speed=2.
	s.act("patrol_register")
	check(s.alert_level()==2,"must stop first")
	g.speed=0.
	settle()
	check(not actor.body.material_overlay and actor.alarm==0.,"clean clothing after apology")

func place(pos:Vector2):
	g.travel_to(pos,0.)
	g.update_pose(.1)
	tick(3)

func officer():
	place(Vector2(16,116.8))
	var actor:Visitor=s.patrol.units._models.desk_dingxin.actor
	var hit:Dictionary=s.weapons.cast(eye(),centre(actor)).person
	print("DUTY ",eye()," -> ",centre(actor)," ",hit)
	check(hit.get("who")=="patrol_desk_dingxin","duty contact")
	if hit.is_empty():return
	r.respond(2,eye(),hit.point,hit)
	tick(10)
	check(s.alert_level()==3 and s.patrol.positions(true).size()>=2,"duty response")
	await view("officer",actor,actor.global_basis*Vector3(1.73,1.55,-2.35))
	tick(490)
	check(s.alert_level()==0 and actor.alarm==0. and not actor.body.material_overlay,"auto-register after stopping")
	if s.alert_level()>0:settle()

func passer():
	var person
	var hit:Dictionary
	for pos in [Vector2(8,111.85),Vector2(-336,855),Vector2(-94,912)]:
		place(pos)
		for w in g.extras._walkers:
			if not w.student or w.weight<.5 or w.role!=Visitor.WALK or w.speed<=0.:continue
			var gap:=eye().distance_to(centre(w.student))
			if gap>16. or gap<1.8:continue
			hit=s.weapons.cast(eye(),centre(w.student)).person
			if hit.get("actor")==w.student:
				person=w
				break
		if person:break
	check(person!=null,"passer in sight")
	if not person:return
	var actor:Visitor=person.student
	var old:=actor.outfit_id
	print("PASSER ",eye()," -> ",centre(actor)," ",hit)
	var offset:float=person.offset
	r.respond(3,eye(),hit.point,hit)
	tick(14)
	check(person.offset>offset and actor.alarm>.7 and s.alert_level()==2,"passer quickens step")
	var front:=actor.global_position.direction_to(eye())
	front.y=0.
	await view("passer",actor,front.rotated(Vector3.UP,.24)*2.8+Vector3.UP*1.54)
	place(Vector2(-936,1048))
	tick(55)
	check(not actor.body.material_overlay and actor.alarm==0. and (actor.outfit_id!=old or not actor.visible),"no pooled paint")
	settle()

func route_cast():
	place(Vector2(-335.1,862.1))
	var desk:Visitor=s.supply.stands[0].staff.nodes.desk.actor
	var hit:Dictionary=s.weapons.cast(eye(),centre(desk)).person
	print("DESK ",eye()," -> ",centre(desk)," ",hit)
	check(hit.get("who")=="supply_0_desk","Rixin staff")
	var p:Vector3=s.stage.person("yuan")
	place(Vector2(p.x+.71,-p.z-1.03))
	var actor:Visitor=s.stage.cast.nodes.yuan.actor
	var target:=centre(actor)
	g.yaw=atan2(eye().x-target.x,eye().z-target.z)
	s.weapons.equip(4)
	s.weapons._request=true
	tick(25)
	print("CAST ",eye()," -> ",target," ",s.d.alert.witness)
	check(s.d.alert.witness=="cast_yuan" and actor.alarm>.7,"close contact")
	check(actor.body.material_overlay!=null and actor.body.material_overlay.get_shader_parameter("ring"),"brief training mark")
	await view("training",actor,Vector3(2.65,1.57,.19))
	tick(88)
	check(not actor.body.material_overlay,"training mark faded")
	s.weapons.equip(0)
	s.incident("unauthorized",g.avatar.position)
	settle()
	check(s.d.alert.claims.has("unauthorized") and not s.d.alert.claims.has("tagged"),"independent loan")
	s.resolve("unauthorized")

func quiet():
	# On the lawn, out of sight of nearby duty staff.
	place(Vector2(107.4064,759.561))
	var actor:Visitor=s.stage.cast.nodes.yuan.actor
	var hit:Dictionary=s.weapons.cast(eye(),centre(actor)).person
	check(s.patrol._witness(g.avatar.position)=="" and hit.get("actor")==actor,"unobserved lawn")
	if hit.get("actor")!=actor:return
	r.respond(3,eye(),hit.point,hit)
	check(actor.alarm>0. and s.alert_level()==0,"no identification beyond sight")

func run():
	s.slot.path=ProjectSettings.globalize_path(OUT+"save-%d/"%OS.get_process_id())
	s.start(false,false,true)
	g=load("res://campus.tscn").instantiate()
	g.waiting_for_intro=true
	g.session=s
	root.add_child(g)
	while not g.ready_to_play:await physics_frame
	g.set_physics_process(false)
	g.climate.set_process(false)
	g.trip=preload("res://after/ride.gd").new()
	g.trip.setup(g)
	g.travel_to(s.d.outside,s.d.heading)
	s.attach(g,"")
	g.climate.apply(0.,true)
	s.panel.show()
	g.waiting_for_intro=false
	r=s.weapons.response
	await physics_frame
	tick(3)
	await contact()
	await officer()
	await passer()
	await route_cast()
	quiet()
	var actor:Visitor=s.stage.cast.nodes.yuan.actor
	s.detach()
	await process_frame
	check(actor.alarm==0. and not actor.body.material_overlay,"detach cleans painted actors")
	g.free()
	await process_frame
	print("RESPONSE36 ",checked," checks, ",bad," failures")
	quit(int(bad>0))
