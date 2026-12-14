extends Node3D
## 北清湖，父节点坐标和全局坐标一致。鸟朝 -Z，时间以秒为单位。
const CENTER:=Vector3(102.,.948,-598.)
const PERIOD:=TAU/.031
const Model=preload("res://world/swans_mesh.gd")
const Contact=preload("res://world/contact.gd")
# The open-water loop is also used by the 2.0 reference cameras. Splice in
# a detour with matching position and velocity at both ends. Knots are
# [time, x, z, dx/dt, dz/dt]. The companion stays outside the reed bed.
const VISIT:=[
	[[20.,104.,-614.,-.4,-.65],[32.,101.38,-621.,0.,-.52],
	 [38.,101.38,-623.7,0.,-.29],[43.,101.38,-625.12,0.,0.],
	 [57.,101.38,-625.12,0.,0.],[62.,101.38,-623.7,0.,.35],
	 [76.,106.,-617.,.6,.5],[101.,109.,-598.,-.05,.8],
	 [120.,99.,-588.3,-.74,-.09]],
	[[20.,100.8,-612.,-.46,-.59],[32.,97.25,-618.,-.17,-.43],
	 [41.,96.9,-620.95,.28,-.04],[48.,98.4,-620.,.08,.32],
	 [62.,99.3,-616.,.23,.24],[76.,103.,-614.,.55,.41],
	 [101.,106.,-602.,.08,.64],[120.,102.8,-589.,-.64,.08]]
]
class Swan extends Node3D:
	var body:MeshInstance3D
	var neck:MeshInstance3D
	var head:MeshInstance3D
	var jaw:MeshInstance3D
	var feet:Array[MeshInstance3D]=[]
	var wings:Array[MeshInstance3D]=[]
	var wake:MeshInstance3D
	var contact:Decal

var birds:Array[Swan]=[]
var _parts:Array[MeshInstance3D]=[]
var elapsed:=0.
var _greeted:=-1
var _attention:=0.
var _gaze:=0.
var _listener:=Vector3.ZERO
var _voice:=AudioStreamPlayer3D.new()
var _fade:=0.

func _ready():
	var model:=Model.new()
	var wake:=PlaneMesh.new()
	wake.size=Vector2(2.62,3.8)
	wake.subdivide_width=12
	wake.subdivide_depth=18
	var surface:=ShaderMaterial.new()
	surface.shader=preload("res://world/swans.gdshader")
	wake.material=surface
	for i in 2:
		var bird:=Swan.new()
		add_child(bird)
		birds.append(bird)
		var body:=_part(bird,"Body",model.body)
		bird.body=body
		if i==1:body.scale=Vector3.ONE*.927
		var neck:=_part(body,"Neck",model.neck)
		neck.position=Vector3(0,.117,-.281)
		bird.neck=neck
		bird.head=_part(neck,"Head",model.head)
		bird.jaw=_part(bird.head,"LowerBill",model.jaw)
		bird.jaw.position=Vector3(0.,-.036,-.077)
		for j in 2:
			var wing:=_part(body,"Wing%d"%j,model.wings[j])
			bird.wings.append(wing)
			wing.position=Vector3((2*j-1)*.111,.114,-.108)
			var foot:=_part(body,"Foot%d"%j,model.foot)
			bird.feet.append(foot)
			foot.position.x=(2*j-1)*.081
		var trail:=_part(bird,"Trail",wake)
		bird.wake=trail
		trail.position.z=.56
		trail.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		trail.visibility_range_end=68.
		var contact:=Contact.new(.97,1.45,.0)
		bird.contact=contact
		contact.name="Contact"
		bird.add_child(contact)
	_voice.stream=preload("res://sound/swan.wav")
	_voice.unit_size=6.
	_voice.volume_db=-8.
	_voice.max_distance=28.
	add_child(_voice)
	seek(0.)

func _part(parent:Node3D,label:String,mesh:Mesh)->MeshInstance3D:
	var part:=MeshInstance3D.new()
	part.name=label
	part.mesh=mesh
	part.visibility_range_end=171.
	part.visibility_range_end_margin=31.
	part.visibility_range_fade_mode=GeometryInstance3D.VISIBILITY_RANGE_FADE_SELF
	_parts.append(part)
	parent.add_child(part)
	return part

func set_climate(weights:Vector4,air:Vector4):
	var fade:=maxf(smoothstep(.055,.18,weights.w),smoothstep(.21,.36,air.z))
	if is_equal_approx(fade,_fade):return
	_fade=fade
	visible=fade<1.
	for part in _parts:part.transparency=fade
	if not visible:
		_voice.stop()
		_attention=0.

static func route(t:float,i:int)->Vector3:
	var a:=t*.031-.215*i
	var radius:=11.-i*1.47+.37*sin(3.*a)
	return CENTER+Vector3(radius*sin(a),0,-radius*cos(a))

static func _join(t:float,i:int)->Array:
	var p:=route(t,i)
	var v:=(route(t+.1,i)-route(t-.1,i))*5.
	return [t,p.x,p.z,v.x,v.z]

static func journey(t:float,i:int)->Vector3:
	t=fposmod(t,PERIOD)
	if t<=11. or t>=134.:return route(t,i)
	var knots:Array=VISIT[i]
	var k:=0
	while k<knots.size() and t>knots[k][0]:k+=1
	var a:Array=_join(11.,i) if not k else knots[k-1]
	var b:Array=_join(134.,i) if k==knots.size() else knots[k]
	var duration:float=b[0]-a[0]
	var u:float=(t-a[0])/duration
	var step:=u*u*(3.-2.*u)
	var p:=Vector3(a[1],CENTER.y,a[2]).lerp(Vector3(b[1],CENTER.y,b[2]),step)
	return p+duration*u*(1.-u)*(Vector3(a[3],0,a[4])*(1.-u)-Vector3(b[3],0,b[4])*u)

func _candidate(player:Vector3,cam:Camera3D)->int:
	if _attention>0. or _fade>.25 or not is_visible_in_tree():return -1
	if player.distance_squared_to(CENTER)>52.*52.:return -1
	var best:=-1
	var score:=.87
	for i in birds.size():
		var target:=birds[i].position+Vector3.UP*.38
		if player.distance_squared_to(target)>23.*23.:continue
		var facing:=-cam.global_basis.z.dot(cam.global_position.direction_to(target))
		if facing>score and cam.is_position_in_frustum(target):
			var ray:=PhysicsRayQueryParameters3D.create(cam.global_position,target,1)
			var hit:=get_world_3d().direct_space_state.intersect_ray(ray)
			# The walk mesh includes an invisible vertical barrier around
			# the lake. It blocks avatars, but a swimmer beyond is visible.
			if not hit.is_empty():
				var bank:Vector3=hit.position
				var beyond:=bank+bank.direction_to(target)*.8
				if get_parent().surface(beyond)!=6:continue
			best=i
			score=facing
	return best

func can_greet(player:Vector3,cam:Camera3D)->bool:
	return _candidate(player,cam)>=0

func greet(player:Vector3,cam:Camera3D)->bool:
	var index:=_candidate(player,cam)
	if index<0:return false
	_greeted=index
	_listener=player
	var local:=birds[index].to_local(player)
	_gaze=clampf(atan2(-local.x,-local.z),-1.31,1.31)
	_attention=6.
	_voice.pitch_scale=1.-.09*index
	_voice.position=birds[index].head.global_position
	_voice.play()
	return true

func seek(t:float):
	elapsed=t
	var cycle:=fposmod(t,PERIOD)
	for i in 2:
		var bird:=birds[i]
		var p:=journey(t,i)
		var v:=(journey(t+.12,i)-journey(t-.12,i))/.24
		bird.position=p
		var turning:=i==0 and cycle>42.87 and cycle<57.13
		bird.rotation.y=PI*smoothstep(49.,55.,cycle) if turning else atan2(-v.x,-v.z)
		var land:=smoothstep(623.42,624.4,-p.z)
		var moving:=smoothstep(.01,.24,v.length()) if not turning else sin(PI*smoothstep(49.,55.,cycle))
		var walk:=land*moving
		var phase:=t*6.76
		var body:=bird.body
		body.position.y=lerpf(.008*sin(t*1.29+2.*i),.195,land)+.011*walk*absf(sin(phase))
		body.rotation.x=.017*sin(.98*t+i)-.075*land
		body.rotation.z=.058*walk*sin(phase)
		var wake:=bird.wake
		wake.set_instance_shader_parameter("foam",(1.-_fade)*(1.-land))
		bird.contact.modulate.a=.61*land*(1.-_fade)
		var reply:=6.-_attention
		var alert:=smoothstep(0.,.55,reply)*(1.-smoothstep(2.8,4.5,reply)) if _greeted==i else 0.
		for side in 2:
			var foot:=bird.feet[side]
			var wing:=bird.wings[side]
			var leg:=phase+PI*side
			foot.position.y=-.24+.046*walk*maxf(0.,sin(leg))
			foot.position.z=.047+lerpf(.14+.037*sin(leg*.5),.064*moving*cos(leg),land)
			foot.rotation.x=lerpf(-.37,.075,land)
			var shake:=pow(maxf(0.,cos(t*.43+2.*i)),20.)+alert*.32
			wing.rotation.x=-.04-.024*sin(t*1.88+i)-.21*shake
			wing.rotation.y=(2*side-1)*(.02+.14*shake)
		var neck:=bird.neck
		var head:=bird.head
		var yaw:=.28*sin(t*.47+3.2*i)+.14*sin(t*.89)
		if alert>0.:
			yaw=lerpf(yaw,_gaze,alert)
		var nod:=pow(maxf(0.,sin(reply*2.7-1.18)),4.)*alert
		var drink:=pow(maxf(0.,sin(t*.23+1.17*i-.66)),8.)*(1.-land)*(1.-alert)
		var bend:=clampf(drink+.29*nod+.055*(1.+sin(.75*t+i)),0.,1.)
		neck.rotation.y=yaw
		neck.set_blend_shape_value(0,bend)
		head.position=Model.UPRIGHT.lerp(Model.DRINK,bend)
		head.rotation.x=-.09+.08*sin(t*.52+i)-.62*bend-.23*nod
		head.rotation.y=.13*sin(t*.83+i)+.36*alert*yaw
		var call:=0.
		if _greeted==i:
			for note in [Vector2(.13,.36),Vector2(.58,.26)]:
				call+=sin(PI*clampf((reply-note.x)/note.y,0.,1.))
		bird.jaw.rotation.x=-.17*call-.066*drink
		var bill:=bird.to_local(head.to_global(Vector3(0.,-.05,-.181)))
		wake.set_instance_shader_parameter("beak",bill)
		if _greeted==i and _voice.playing:_voice.position=head.global_position

func _process(dt:float):
	_attention=maxf(0.,_attention-dt)
	if not visible:return
	var cam:=get_viewport().get_camera_3d()
	if cam and cam.global_position.distance_squared_to(CENTER)>205.*205.:return
	if _attention>0.:
		var local:=birds[_greeted].to_local(_listener)
		_gaze=clampf(_gaze+clampf(angle_difference(_gaze,atan2(-local.x,-local.z)),-dt,dt),-1.31,1.31)
	seek(elapsed+dt)
