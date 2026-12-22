extends "res://actor/student.gd"
## Background rig. Reuse the same IK, phone, pedal and pose anchors as the
## player. Additional props attach in skeleton space, including on turns.
const Props=preload("res://actor/props.gd")
const Cycle=preload("res://street/bike.gd")
const Contact=preload("res://world/contact.gd")
enum { WALK, RUN, RIDE, DRIBBLE, READ, PHONE }
var umbrella:MeshInstance3D
var note:MeshInstance3D
var basket:MeshInstance3D
var breath:MeshInstance3D
var hair:MeshInstance3D
var cycle_visual:Cycle
var patch:Contact
var _kit:Props
var _tone:int
var _props:Array[MeshInstance3D]=[]
var _fade:=-1.
var _tyres:Array[GeometryInstance3D]=[]
var outfit_id:=0
var alarm:=0.
var alarm_from:=Vector3.ZERO

func calm():
	alarm=0.
	if is_instance_valid(body):body.material_overlay=null

func _ready():
	super()
	patch=Contact.new(1.22,.916,.413)
	add_child(patch)

func _attach(model:Mesh)->MeshInstance3D:
	var p:=_kit.part(self,model)
	_props.append(p)
	return p

func _bike():
	cycle_visual=Cycle.new()
	add_child(cycle_visual)
	for node in cycle_visual.find_children("*","MeshInstance3D",true,false):
		_tyres.append(node)

func outfit(kit:Props,mesh:Mesh,mat:ShaderMaterial,role:int,tone:int,tail:bool,seed:float):
	# A pooled rig is not the same student when it next comes into view.
	outfit_id+=1
	calm()
	_kit=kit
	_tone=tone
	_fade=-1.
	body.mesh=mesh
	body.material_override=mat
	if role==RIDE and not cycle_visual:_bike()
	if cycle_visual:cycle_visual.visible=role==RIDE
	if role==DRIBBLE and not basket:basket=_attach(kit.ball)
	if basket:basket.visible=role==DRIBBLE
	if role==READ and not note:note=_attach(kit.book)
	if note:note.visible=role==READ
	if tail and not hair:hair=_attach(kit.ponytail)
	if hair:hair.visible=tail
	if not breath:breath=kit.breath(self,seed)
	breath.set_instance_shader_parameter("seed",seed)
	breath.set_instance_shader_parameter("pace",1.84 if role==RUN else 1.)
	breath.hide()
	if umbrella:umbrella.hide()
	patch.visible=role!=READ

func exposure(amount:float):
	if _fade==amount:return
	_fade=amount
	body.set_instance_shader_parameter("coverage",amount)
	for mesh in _props:mesh.transparency=1.-amount
	if cycle_visual and cycle_visual.visible:
		for mesh in _tyres:mesh.transparency=1.-amount
	patch.modulate.a=amount*.417

func _shelter(lift:float,t:float):
	if not umbrella:
		umbrella=_attach(_kit._canopies[_tone])
		umbrella.transparency=1.-maxf(0.,_fade)
	umbrella.mesh=_kit._canopies[_tone]
	umbrella.visible=true
	var sway:=.014*sin(3.47*t)+.022*sin(t)
	var chest:=rig.get_bone_pose(1)
	var shoulder:=chest*Vector3(.195,.443,0)
	var target:=Vector3(.152+sway,chest.origin.y+.246,-.259)
	var wrist:=rig.get_bone_pose(15).origin.lerp(target+Vector3(.061,-.016,.04),lift)
	var handle:=wrist-Vector3(.061,-.016,.04)
	var hold:=Basis(Vector3.BACK,-PI*.5)
	_arm(10,1.,shoulder,wrist,.42,lift,handle,hold,false,0.)
	umbrella.transform=Transform3D(Basis(Vector3.BACK,.158+sway)*Basis(Vector3.RIGHT,.156+sway),handle)
	umbrella.scale=Vector3(maxf(.015,lift),smoothstep(.0,.49,lift),maxf(.015,lift))

func _read(t:float):
	var chest:=rig.get_bone_pose(1)
	var at:=Vector3(.009*sin(t),.806+.01*cos(t*1.5),-.478)
	var angle:=Basis(Vector3.RIGHT,.46+.047*sin(t*.6))*Basis(Vector3.BACK,.03*cos(t))
	note.transform=Transform3D(angle,at)
	var look:=Basis(Vector3.UP,.103*sin(t*.95))*Basis(Vector3.RIGHT,-.633+.037*cos(t))
	_part(2,rig.get_bone_pose(2).origin,look)
	for i in 2:
		var s:=float(i*2-1)
		var joint:=3+i*7
		var shoulder:=chest*Vector3(.195*s,.443,0)
		var wrist:=note.transform*Vector3(.131*s,-.001,.114)
		_arm(joint,s,shoulder,wrist,.93,0.,Vector3.ZERO,Basis.IDENTITY,false,1.)
		_fingers(joint,s,wrist,angle*Basis(Vector3.UP,s*.187)*Basis(Vector3.RIGHT,1.57)*Basis(Vector3.UP,-s*1.57),.19)

func _dribble(t:float,period:float):
	# Between bounces y(t) is a ballistic arc. The palm descends first
	# to meet the ball at the top and follows through after the push.
	var u=fposmod(t,period)
	var phase=u/period
	var bend:=.5+.5*cos(TAU*(phase-.17))
	var hip:=Vector3(.044*sin(t*2.11),.866-.033*bend,.043)
	var thorax:=Basis(Vector3.UP,.063*sin(t*2.3))*Basis(Vector3.RIGHT,-.254-.078*bend)
	_part(0,hip)
	_part(1,hip+thorax*Vector3.UP*.05,thorax)
	_part(2,hip+thorax*Vector3(0,.56,-.023))
	for i in 2:
		var side:=float(i*2-1)
		var ankle:=Vector3(side*.239,.081,.122*side)
		_leg(3+i*7,side,hip+Vector3.RIGHT*.093*side,ankle,Basis(Vector3.UP,-.102*side),.38)
	var centre:=Vector3(.361+.062*cos(2.81*t),.119+4.905*u*(period-u),-.382+.059*sin(t*2.7))
	basket.position=centre
	basket.rotation=Vector3(-2.71*t,.12*t,1.31*t)
	var chest:=rig.get_bone_pose(1)
	var shoulder:=chest*Vector3(.195,.443,0)
	var push:=.5+.5*cos((phase-.525)*TAU)
	var wrist:=Vector3(centre.x,maxf(.85+.195*push,centre.y+.146),centre.z+.074)
	_arm(3,-1.,chest*Vector3(-.195,.443,0),Vector3(-.362,1.04,-.436+.031*bend),.9,0.,Vector3.ZERO,Basis.IDENTITY,false,0.)
	_arm(10,1.,shoulder,wrist,.75,0.,Vector3.ZERO,Basis.IDENTITY,false,0.)
	_fingers(10,1.,wrist,Basis(Vector3.RIGHT,1.58+.22*sin(TAU*phase))*Basis(Vector3.UP,1.57),.27)
	var head:=rig.get_bone_pose(2)
	_part(2,head.origin,Basis(Vector3.UP,-.13)*Basis(Vector3.RIGHT,-.17+.12*cos(t*1.85)))

func _flinch(role:int,cover:float):
	var toward:=to_local(alarm_from)
	var side:=-1. if toward.x>=0. else 1.
	var head:=rig.get_bone_pose(2)
	var dip:=alarm*.28
	var turn:=Basis(Vector3.UP,side*dip)*Basis(Vector3.RIGHT,-dip)
	# Keep the rider's grip, reading material and ball attached.
	if role in [RIDE,READ,DRIBBLE]:
		_part(2,head.origin,turn*head.basis)
		return
	var hip:=rig.get_bone_pose(0)
	var chest:=rig.get_bone_pose(1)
	var tilt:=Basis(Vector3.BACK,-side*dip*.57)*Basis(Vector3.RIGHT,-dip*.48)
	var shift:=Vector3(side*.041,-.103,.05)*alarm
	hip.origin+=shift
	chest.origin+=shift
	chest.basis=tilt*chest.basis
	_part(0,hip.origin,hip.basis)
	_part(1,chest.origin,chest.basis)
	_part(2,chest*Vector3(0,.51,-.023),turn*head.basis)
	_part(20,chest*Vector3(0,.405,.11),chest.basis)
	for i in 2:
		var limb:=3+7*i
		var sign_side:=float(2*i-1)
		var foot:=rig.get_bone_pose(limb+2)
		_leg(limb,sign_side,hip*Vector3(.093*sign_side,0,0),foot.origin,foot.basis,.28)
		# The right hand may already be holding an umbrella or phone.
		if i==1 and (cover>.001 or role==PHONE):continue
		var palm:=rig.get_bone_pose(limb+5).origin
		var elbow_up:=.62 if side!=sign_side else .48
		var guard:=chest*Vector3(.174*sign_side,elbow_up,-.291)
		var wrist:=palm.lerp(guard,alarm)
		_arm(limb,sign_side,chest*Vector3(.195*sign_side,.443,0),wrist,.9,0.,Vector3.ZERO,Basis.IDENTITY,false,0.)

func animate(role:int,speed:float,gait:float,distance:float,curve:float,t:float,company:float,
		cover:float,cold:bool,period:float,nearby:bool):
	match role:
		READ:
			pose("sit",1.,0.,0.,0.,0.,t)
			_read(t)
		PHONE:
			pose("scan",.5+.078*sin(t*.85),0.,0.,0.,0.,t)
		RIDE:
			var steer:=atan(curve*1.08)
			pose("ride",1.,gait,speed,steer,rotation.z,t)
			cycle_visual.roll(distance/.34,gait,steer,false)
		DRIBBLE:
			pose("walk",0.,0.,0.,0.,0.,t)
			_dribble(t,period)
		_:
			pose("walk",0.,gait,speed,0.,0.,t)
			if company!=0.:
				var glance:=smoothstep(-.19,.57,sin(.943*t+.54*sin(.33*t)))
				var head:=rig.get_bone_pose(2)
				_part(2,head.origin,Basis(Vector3.UP,company*.51*glance)*head.basis)
			if cover>.001:_shelter(cover,t)
			elif umbrella:umbrella.hide()
	if role==RUN:
		# The player's sprint blend starts at 4.35 m/s. Maintain a real
		# elbow bend at the lower speeds used during daily track runs.
		var chest:=rig.get_bone_pose(1)
		for i in 2:
			var side:=float(i*2-1)
			var swing:=-side*cos(gait-.17)*.61-.18
			var s:=chest*Vector3(.195*side,.443,0.)
			var e:=s+Basis(Vector3.BACK,.148*side)*Basis(Vector3.RIGHT,swing)*Vector3.DOWN*.293
			var wr:=e+Basis(Vector3.RIGHT,swing+1.39)*Vector3.DOWN*.261
			var b:=3+7*i
			_part(b+3,s,_align(e-s))
			_part(b+4,e,_align(wr-e))
			_fingers(b,side,wr,_align(wr-e),.91)
	if alarm>.001:_flinch(role,cover)
	if hair and hair.visible:
		hair.transform=rig.get_bone_pose(2)*Transform3D(
			Basis(Vector3.BACK,.079*sin(gait-.84))*Basis(Vector3.RIGHT,-.047*sin(2.*gait)),Vector3.ZERO)
	breath.visible=cold and nearby
	if breath.visible:breath.transform=rig.get_bone_pose(2)*Transform3D(Basis.IDENTITY,Vector3(0,.073,-.134))
