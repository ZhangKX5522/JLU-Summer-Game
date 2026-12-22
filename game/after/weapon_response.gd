extends Node
## Short-lived, outdoor-only character reactions. Only the resulting
## statement to duty staff is saved. No lasting changes to the cast.
const Visitor=preload("res://actor/visitor.gd")
const TINT=preload("res://after/armory.gd").TINT
const LIMBS=[[3,4,.089],[4,5,.072],[10,11,.089],[11,12,.072],
	[6,7,.066],[7,8,.055],[13,14,.066],[14,15,.055]]
var s
var world
var _people:Array[Dictionary]=[]
var _active:={}
var _counter:=-1
var _ink:Shader
var _frame:=-1

func _exit_tree():
	# The outdoor world can remain loaded across a door transition.
	for data in _active.values():
		if is_instance_valid(data.actor) and data.actor.outfit_id==data.outfit:data.actor.calm()
	_active.clear()
	_people.clear()

func _add(who:String,actor:Visitor):
	if not is_instance_valid(actor) or not actor.is_visible_in_tree() or actor.is_queued_for_deletion():return
	_people.append({"who":who,"actor":actor})

func _cast(prefix:String,cast):
	for key in cast.nodes:_add(prefix+key,cast.nodes[key].actor)

func _actors():
	# A single trigger pull can trace several segments in the same frame.
	# Gather streamed rigs once. Never instantiate a person for a hit.
	var frame:=Engine.get_physics_frames()
	if _frame==frame:return
	_frame=frame
	_people.clear()
	for walker in world.extras._walkers:
		if walker.student and walker.weight>.38:_add("passer_"+str(walker.index),walker.student)
	if s.patrol:
		for id in s.patrol.units._models:
			_add("patrol_"+id,s.patrol.units._models[id].actor)
	if s.community:
		for id in s.community.stalls:
			var actors:Dictionary=s.community.stalls[id].cast.nodes
			if actors.has("partner"):_add("contact_"+str(id),actors.partner.actor)
	if s.stage:_cast("cast_",s.stage.cast)
	if s.supply:
		for booth in s.supply.stands:
			if booth and booth.is_visible_in_tree():_cast("supply_"+str(booth.index)+"_",booth.staff)
	if s.traffic:
		for rider in s.traffic._near:
			if rider.view and not rider.view.cart:_add("courier_"+str(rider.index),rider.view.actor)

# All intersections below use the same segment fraction, including after
# transforming into scaled, articulated bone space. Do not extend a segment
# past the wall/vehicle intersection supplied by the weapon.
static func _sphere(p:Vector3,v:Vector3,r:float)->float:
	var c:=p.length_squared()-r*r
	if c<=0.:return 0.
	var b:=p.dot(v)
	var a:=v.length_squared()
	var q:=b*b-a*c
	if b>=0. or q<0. or a<1.e-10:return INF
	return c/(-b+sqrt(q))

static func _capsule(p:Vector3,v:Vector3,a:Vector3,b:Vector3,r:float)->float:
	var axis:=a.direction_to(b)
	var q:=p-a
	var along:=q.dot(axis)
	var velocity:=v.dot(axis)
	var t:=_sphere(q-axis*along,v-axis*velocity,r)
	if is_finite(t) and along+t*velocity>=0. and along+t*velocity<=a.distance_to(b):return t
	return minf(_sphere(q,v,r),_sphere(p-b,v,r))

static func _body(p:Vector3,v:Vector3,bone:Transform3D,offset:Vector3,radius:Vector3)->float:
	var inverse:=bone.affine_inverse()
	return _sphere((inverse*p-offset)/radius,(inverse.basis*v)/radius,1.)

func trace(from:Vector3,to:Vector3)->Dictionary:
	if not s or s.site!="" or world.session!=s or not from.is_finite() or not to.is_finite():return {}
	var delta:=to-from
	var extent:=delta.length_squared()
	if extent<1.e-8:return {}
	var best:=INF
	var hit:={}
	_actors()
	for item in _people:
		if not is_instance_valid(item.actor) or not item.actor.is_visible_in_tree():continue
		var actor:Visitor=item.actor
		var middle:=actor.global_position+Vector3.UP*.93
		var closest:=clampf(delta.dot(middle-from)/extent,0.,1.)
		if middle.distance_squared_to(from+delta*closest)>1.65:continue
		var inverse:=actor.global_transform.affine_inverse()
		var p:=inverse*from
		var v:=inverse.basis*delta
		var rig:=actor.rig
		var part:=1
		var t:=_body(p,v,rig.get_bone_pose(1),Vector3(0,.257,0),Vector3(.205,.312,.151))
		var u:=_body(p,v,rig.get_bone_pose(2),Vector3(0,.105,-.015),Vector3(.117,.157,.128))
		if u<t:
			t=u
			part=2
		u=_body(p,v,rig.get_bone_pose(0),Vector3.ZERO,Vector3(.17,.116,.125))
		if u<t:
			t=u
			part=0
		if actor.body.mesh.has_meta("daypack"):
			u=_body(p,v,rig.get_bone_pose(20),Vector3(0,-.162,.08),Vector3(.162,.225,.099))
			if u<t:
				t=u
				part=20
		for limb in LIMBS:
			u=_capsule(p,v,rig.get_bone_pose(limb[0]).origin,rig.get_bone_pose(limb[1]).origin,limb[2])
			if u<t:
				t=u
				part=limb[0]
		for joint in [5,12]:
			u=_body(p,v,rig.get_bone_pose(joint),Vector3(0,-.032,-.051),Vector3(.064,.061,.138))
			if u<t:
				t=u
				part=joint
		if t<=1. and t<best:
			best=t
			hit={"point":from+delta*t,"actor":actor,"who":item.who,"part":part}
	return hit

func respond(slot:int,origin:Vector3,point:Vector3,person:Dictionary):
	if slot<1 or slot>4 or not s or world.session!=s or s.site!="":return
	if not origin.is_finite() or not point.is_finite():return
	if slot==4 and person.is_empty():return
	_react(slot,origin,point,person)

func step(dt:float):
	_frame=-1
	if _active.is_empty():return
	var settled:bool=s.patrol and s.patrol.a.counter!=_counter
	for key in _active.keys():
		var data:Dictionary=_active[key]
		if not is_instance_valid(data.actor) or data.actor.outfit_id!=data.outfit:
			_active.erase(key)
			continue
		var actor:Visitor=data.actor
		data.age+=dt
		var age:float=data.age
		if settled or not actor.is_visible_in_tree() or age>=data.end:
			actor.calm()
			_active.erase(key)
			continue
		actor.alarm=data.force*(.31+.69*smoothstep(0.,.115,age))*(1.-smoothstep(.18,data.duration,age))
		if data.ink:
			var fade:=1.-smoothstep(data.end*.72,data.end,age)
			data.ink.set_shader_parameter("amount",fade)

func _react(slot:int,origin:Vector3,point:Vector3,person:Dictionary):
	_actors()
	var direct:bool=not person.is_empty() and is_instance_valid(person.get("actor"))
	if slot==4 and not direct:return
	var witness:=""
	var disturbed:=false
	var duty:=false
	for item in _people:
		if not is_instance_valid(item.actor) or not item.actor.is_visible_in_tree():continue
		var actor:Visitor=item.actor
		var touched:bool=direct and actor==person.actor
		if not touched and slot==4:continue
		var eye:=actor.to_global(actor.rig.get_bone_pose(2).origin+Vector3.UP*.08)
		var centre:=actor.to_global(actor.rig.get_bone_pose(1)*Vector3(0,.22,0))
		var close:=Geometry3D.get_closest_point_to_segment(centre,origin,point)
		var gap:=centre.distance_to(close)
		# No global sound alarm. A distant impact counts only for someone
		# very close to the passing shot, with an unobstructed sight line.
		if not touched:
			if gap>.80 or origin.distance_to(close)<.42:continue
			if not _line(eye,close):continue
		var officer:bool=item.who.begins_with("patrol_")
		# At close range the startled person can turn to see who was nearby.
		# At a distance, a shot coming from behind needs another witness.
		var distance_sq:=eye.distance_squared_to(origin)
		var facing:=distance_sq<100. or actor.global_basis.z.dot(eye.direction_to(origin))<.12
		var can_report:=facing and distance_sq<(961. if officer else 576.) and _line(eye,origin)
		if not touched and not can_report:continue
		_start(actor,origin,slot,person if touched else {},officer)
		disturbed=true
		if officer and touched:duty=true
		if can_report and (witness=="" or touched):witness=item.who
	if not disturbed:return
	if witness=="" and direct:witness=s.patrol._witness(world.avatar.position)
	if witness!="":s.patrol.report_impact(witness,direct,duty)
	elif direct:s.say("有人被碰到了，请收好器材")
	_counter=s.patrol.a.counter

func _line(eye:Vector3,to:Vector3)->bool:
	var ray:=PhysicsRayQueryParameters3D.create(eye,to,1|2|16)
	return world.get_world_3d().direct_space_state.intersect_ray(ray).is_empty()

func _start(actor:Visitor,origin:Vector3,slot:int,hit:Dictionary,duty:bool):
	var key:=actor.get_instance_id()
	var direct:=not hit.is_empty()
	var duration:=.62 if duty else (1.32 if direct else .87)
	var amount:=1. if direct else .63
	var data:={"actor":actor,"outfit":actor.outfit_id,"age":0.,"duration":duration,
		"force":amount,"ink":null,"end":duration}
	if direct:
		data.ink=_mark(actor,hit,slot)
		data.end=duration if slot==4 else 7.5
	elif _active.has(key) and _active[key].outfit==actor.outfit_id and _active[key].ink:
		# A subsequent near miss cannot remove the first colour.
		data.ink=_active[key].ink
		data.end=maxf(duration,_active[key].end-_active[key].age)
	actor.alarm_from=origin
	actor.alarm=maxf(actor.alarm,.31*amount)
	_active[key]=data

func _mark(actor:Visitor,hit:Dictionary,slot:int)->ShaderMaterial:
	if not _ink:
		_ink=Shader.new()
		_ink.code=INK_SHADER
	var material:=ShaderMaterial.new()
	material.shader=_ink
	var part:int=hit.part
	# Mesh UV/UV2 encode the rest position. Project into the corresponding
	# bone's rest frame once, so the patch stays on the moving fabric.
	var pose:=actor.rig.get_bone_pose(part)
	var rest:Vector3=actor.anchors[part]+pose.affine_inverse()*actor.to_local(hit.point)
	if part==2:rest=Vector3(.052,1.36,-.112)
	material.set_shader_parameter("spot",rest)
	material.set_shader_parameter("paint",TINT[slot])
	var radius:=.124 if slot==3 else .105
	if part in [6,7,13,14]:radius*=.78
	material.set_shader_parameter("width",radius)
	material.set_shader_parameter("ring",slot==4)
	actor.body.material_overlay=material
	return material

const INK_SHADER="""
shader_type spatial;
render_mode blend_mix,depth_draw_never,shadows_disabled;
uniform vec3 spot;
uniform vec3 paint : source_color;
uniform float amount = 1.;
uniform float width;
uniform bool ring;
#include "res://actor/outerwear.gdshaderinc"
void vertex() {
	vec3 at=vec3(UV,UV2.x);
	jacket=dress_student(at,COLOR,paint,NORMAL,VERTEX);
	VERTEX+=NORMAL*.005;
}
void fragment() {
	vec3 local=(vec3(UV,UV2.x)-spot)/width;
	float r=length(local);
	if (r>1.5) discard;
	float edge=.77+.13*sin(local.x*9.+local.z*7.)*cos(10.*local.y)+.08*cos(13.*local.z-8.*local.y);
	float dots=sin(local.x*15.+11.*local.z)*cos(local.y*14.-8.*local.z);
	float mask=ring ? 1.-smoothstep(.08,.16,abs(r-.74)) :
		max(1.-smoothstep(edge,edge+.065,r),smoothstep(.81,.95,dots)*(1.-smoothstep(1.,1.38,r)));
	if (mask<.01) discard;
	ALBEDO=paint;
	EMISSION=paint*.41;
	ROUGHNESS=.31;
	ALPHA=mask*amount;
}
"""
