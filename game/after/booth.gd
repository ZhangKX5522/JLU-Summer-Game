extends Node3D
## Portable desks sit outside the running track. Local +Z faces the queue.
const Kit=preload("res://after/stage_set.gd")
const Cast=preload("res://after/stage_cast.gd")
const SHADOW=preload("res://world/contact.gd")
const GATES=[Vector2(-248.71,791.38),Vector2(-362.81,812.32),Vector2(-394.22,641.18),Vector2(-280.12,620.24)]
const PAPER="fff3d5"
const NAVY="163752"
const ORANGE="fa9d37"
const MINT="2d918a"
var world
var index:int
var order:Dictionary
var kit:=Kit.new()
var staff:=Cast.new()
var boxes:Array[Node3D]=[]
var foot:=Vector3(0,0,-.84)
var sign:Label3D

static func case_mesh(kind:int)->Node3D:
	var body:=Node3D.new()
	var tools:=Kit.new()
	var dye:=ORANGE if kind==0 else MINT
	tools._box(body,Vector3(.26,.19,.165),Vector3(0,.095,0),dye)
	for y in [.022,.173]:
		tools._box(body,Vector3(.268,.021,.174),Vector3(0,y,0),NAVY)
	for x in [-.084,.084]:
		tools._box(body,Vector3(.021,.192,.178),Vector3(x,.098,0),PAPER)
	for side in [-1.,1.]:
		var label:=tools._text(body,Vector3(0,.092,.085*side),"接力" if kind==0 else "饮水",.044,NAVY if kind==0 else PAPER)
		if side<0.:label.rotation.y=PI
	return body

func _ready():
	rotation.y=-.195
	if index>=2:
		var v:Vector2=GATES[index-2]-Vector2(position.x,-position.z)
		rotation.y=atan2(v.x,-v.y)
	var colour:=ORANGE if index==0 else MINT if index==1 else NAVY
	add_child(SHADOW.new(3.65,1.95,.55))
	for x in [-.71,.71]:
		for z in [-.27,.27]:
			kit._box(self,Vector3(.045,.755,.045),Vector3(x,.365,z),"556579")
		kit._box(self,Vector3(.04,.045,.59),Vector3(x,.14,0),"556579")
	kit._box(self,Vector3(1.86,.057,.76),Vector3(0,.762,0),PAPER)
	kit._box(self,Vector3(1.78,.49,.022),Vector3(0,.485,.373),NAVY)
	kit._box(self,Vector3(1.78,.05,.027),Vector3(0,.263,.373),ORANGE)
	sign=kit._text(self,Vector3(0,.51,.387),["日新   /   器材领取","莘子园   /   取水"][index] if index<2 else "运动场   /   "+supply_name(),.155,PAPER)
	# Keep the banner on the far side of the canteen door's camera path.
	var edge:=1. if index==1 else -1.
	var flag:=.525*edge
	kit._box(self,Vector3(.045,2.86,.045),Vector3(.83*edge,1.43,-.28),NAVY)
	kit._box(self,Vector3(.58,1.68,.03),Vector3(flag,1.99,-.28),colour)
	kit._box(self,Vector3(.58,.26,.036),Vector3(flag,2.69,-.28),PAPER)
	for side in [-1.,1.]:
		var tag:=kit._text(self,Vector3(flag,2.69,-.256 if side>0 else -.304),"4 × 100",.115,NAVY)
		var title:=kit._text(self,Vector3(flag,1.89,-.256 if side>0 else -.304),"赛\n前\n补\n给",.222,NAVY if index==0 else PAPER)
		if side<0.:
			tag.rotation.y=PI
			title.rotation.y=PI
	for i in 2:
		var box:=case_mesh(i)
		box.position=Vector3(.42+i*.29,.791,.09)
		add_child(box)
		boxes.append(box)
	# Sample batons, bottle rack and the scorekeeper's clipboard.
	kit._box(self,Vector3(.28,.012,.34),Vector3(-.22,.8,.12),NAVY)
	kit._box(self,Vector3(.25,.008,.30),Vector3(-.22,.81,.12),PAPER)
	for j in 4:
		kit._box(self,Vector3(.19,.004,.008),Vector3(-.22,.816,.04+.043*j),NAVY)
	if index<2:
		for j in 4:
			var p:=Vector3(.02+.072*j,.914,-.13)
			var tube:=CylinderMesh.new()
			tube.radial_segments=10
			tube.height=.249
			tube.bottom_radius=.021 if index==0 else .034
			tube.top_radius=.021 if index==0 else .029
			kit._paint(tube,("ef633b" if j%2 else "ffcc64") if index==0 else "9dd8ed")
			kit._part(self,tube,p)
			kit._box(self,Vector3(.037,.025,.037),p+Vector3.UP*.132,NAVY)
		kit._box(self,Vector3(.32,.094,.111),Vector3(.13,.84,-.13),colour)
	var body:=StaticBody3D.new()
	body.collision_layer=1
	add_child(body)
	for i in 2:
		var shape:=CollisionShape3D.new()
		shape.shape=BoxShape3D.new()
		shape.shape.size=Vector3(1.84,.78,.72) if i==0 else Vector3(.58,1.99,.041)
		shape.position=Vector3(0,.39,0) if i==0 else Vector3(flag,1.8,-.28)
		body.add_child(shape)
	staff.setup(self,world,true)
	foot.y=world.town.level(to_global(foot))-position.y

func supply_name()->String:
	return world.session.Supply.NAMES[index-2]

func step(dt:float,time:float,rain:bool):
	for j in 2:
		boxes[j].visible=(index==j and order.items[j]=="source") or (index==order.gate+2 and order.items[j]=="done")
	var player:=to_local(world.avatar.position)
	var v:=player-foot
	var yaw:=atan2(-v.x,-v.z) if v.length_squared()<25. else PI
	staff.place("desk",foot,yaw,player,to_local(world.cam.global_position),dt,time,rain,false,index+7)
