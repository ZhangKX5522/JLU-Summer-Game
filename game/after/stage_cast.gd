extends RefCounted
## Visitors reuse the campus rig. Stable character ids live in the session;
## rendered bodies have the lifetime of an interior or campus scene.
const Visitor=preload("res://actor/visitor.gd")
const Crowd=preload("res://actor/ambience.gd")
const Props=preload("res://actor/props.gd")
const FONT=preload("res://ui/han.ttf")
const ROLES={
	"man":["小满",1,"c35042","4c515c","554238",.951],
	"yuan":["阿沅",0,"e3ab50","38475b","357c68",.981],
	"cheng":["程川",2,"47827e","445162","b47843",1.024]}
var nodes:={}
var _kit:Props
var _bodies:={}
var parent:Node3D
var _outdoor:bool
var _extras:Crowd

func setup(host:Node3D,world,outdoor:bool):
	parent=Node3D.new()
	parent.name="NamedCast"
	host.add_child(parent)
	_outdoor=outdoor
	if _outdoor:
		_extras=world.extras
		_kit=_extras._kit
	world.avatar.collision_mask|=8

func _mesh(style:int)->Mesh:
	if _outdoor:return _extras._models[style]
	if not _bodies.has(style):
		var source:=Crowd.new()
		_bodies[style]=source._light_mesh(style in [0,3],style in [0,1])
		source.free()
	return _bodies[style]

func _make(id:String,index:int):
	if not _kit:_kit=Props.new()
	var named:=ROLES.has(id)
	var cloth=ROLES[id].slice(2,5) if named else Crowd.CLOTH[(7*index+1)%12]
	var style:int=ROLES[id][1] if named else (index%4 if _outdoor else 2+index%2)
	var actor:=Visitor.new()
	parent.add_child(actor)
	var mat:=ShaderMaterial.new()
	mat.shader=Crowd.Dye
	for i in 3:mat.set_shader_parameter(["shirt","jeans","pack"][i],Color(cloth[i]))
	mat.set_shader_parameter("tone",.88+.21*fposmod(index*.371,.97))
	actor.outfit(_kit,_mesh(style),mat,Visitor.WALK,index%6,id=="man" or (not named and style==2 and index%3!=0),index)
	actor.body.set_instance_shader_parameter("straps",style in [0,1])
	actor.body.set_instance_shader_parameter("fit",.25+.5*fposmod(index*.381,1.))
	actor.exposure(1.)
	var scale_factor:float=ROLES[id][5] if named else .934+.079*fposmod(index*.232,1.)
	actor.scale=Vector3.ONE*scale_factor
	var label:Label3D
	if named:
		label=Label3D.new()
		label.font=FONT
		label.font_size=64
		label.outline_size=21
		label.outline_modulate=Color("14202b")
		label.modulate=Color("ffeba6")
		label.billboard=BaseMaterial3D.BILLBOARD_ENABLED
		label.text=ROLES[id][0]
		label.position.y=1.925
		actor.add_child(label)
	var collider:StaticBody3D
	if named or _outdoor:
		collider=StaticBody3D.new()
		collider.collision_layer=8
		collider.collision_mask=0
		var shape:=CollisionShape3D.new()
		shape.shape=CapsuleShape3D.new()
		shape.shape.height=1.55
		shape.shape.radius=.205
		shape.position.y=.89
		collider.add_child(shape)
		parent.add_child(collider)
	nodes[id]={"actor":actor,"label":label,"collider":collider,"gait":0.,"next":-1.}

func hide(id:String):
	if not nodes.has(id):return
	var model:Dictionary=nodes[id]
	model.actor.hide()
	if model.collider:model.collider.collision_layer=0

func place(id:String,p:Vector3,angle:float,player:Vector3,eye:Vector3,dt:float,
		time:float,rain:bool,labels:bool,index:int,sit:=false)->Visitor:
	var dist:=p.distance_to(eye)
	if dist>85.:
		hide(id)
		return null
	if not nodes.has(id):_make(id,index)
	var model:Dictionary=nodes[id]
	var actor:Visitor=model.actor
	var snap:bool=not actor.visible or model.next<0. or dt<=0. or p.distance_to(actor.position)>.85
	var speed:=0. if snap else minf(4.,p.distance_to(actor.position)/dt)
	actor.show()
	actor.position=p
	actor.rotation.y=angle if snap else lerp_angle(actor.rotation.y,angle,1.-exp(-dt*13.))
	if model.collider:
		# A fresh spawn may overlap a restored player position. Let them
		# walk clear before enabling the new contact.
		model.collider.position=p
		if snap:model.collider.collision_layer=0
		if p.distance_squared_to(player)>.27:model.collider.collision_layer=8
	if model.label:
		model.label.visible=labels and dist<17.
		model.label.pixel_size=clampf(dist*.000435,.00083,.0052)
		model.label.position.y=2.51 if rain else 1.93
	model.gait=fposmod(model.gait+speed*dt*TAU/lerpf(1.4,2.7,smoothstep(2.25,4.35,speed)),TAU)
	if not snap and time<model.next:return actor
	model.next=time+(.12 if dist>33. else (.041 if dist>15. or sit else 0.))
	if sit:
		actor.pose("sit",1.,0.,0.,0.,0.,time+index)
		actor.patch.hide()
	else:
		actor.animate(Visitor.RUN if speed>2.25 else Visitor.WALK,speed,model.gait,0.,0.,time+index,
			0.,float(rain),false,.8,false)
	return actor

static func carry(actor)->Transform3D:
	# Both wrists meet the sides of the case. Apply after the walk pose so
	# the feet keep their planted anchors while the load bobs with the chest.
	var chest:Transform3D=actor.rig.get_bone_pose(1)
	var base:=chest.origin+Vector3(0,.008,-.379)
	for i in 2:
		var side:=float(i*2-1)
		var joint:=3+i*7
		var wrist:=base+Vector3(side*.131,.102,.063)
		actor._arm(joint,side,chest*Vector3(.195*side,.443,0.),wrist,.6,0.,Vector3.ZERO,Basis.IDENTITY,false,0.)
		actor._fingers(joint,side,wrist,Basis(Vector3.RIGHT,1.58)*Basis(Vector3.UP,side*1.54),.35)
	return Transform3D(actor.basis.orthonormalized()*Basis(Vector3.UP,PI),actor.transform*base)
