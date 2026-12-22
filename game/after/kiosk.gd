extends Node3D
## Folding campus exchange, one per named contact. Local +Z faces the line.
const Book=preload("res://after/contacts.gd")
const Kit=preload("res://after/stage_set.gd")
const Shadow=preload("res://world/contact.gd")
const INK="163545"
const PAPER="fff1d3"
var c
var id:int
var cast=preload("res://after/stage_cast.gd").new()
var foot:=Vector3(.59,0,-.18)
var label:Label3D
var dye:String
var kit:=Kit.new()
var box:Node3D

static func package()->Node3D:
	var group:=Node3D.new()
	var tools:=Kit.new()
	tools._box(group,Vector3(.27,.225,.19),Vector3(0,.114,0),"745990")
	for x in [-.08,.08]:tools._box(group,Vector3(.023,.23,.194),Vector3(x,.115,0),PAPER)
	tools._box(group,Vector3(.28,.024,.202),Vector3(0,.18,0),INK)
	tools._text(group,Vector3(0,.1,.096),"校邮",.046,PAPER)
	return group

func _ready():
	var person:Dictionary=Book.PEOPLE[id]
	dye=Book.COLOR[person.kind]
	var shop:=id in Book.STORE
	var at:=Vector3(-.31,0,0)
	add_child(Shadow.new(2.8,1.77,.45))
	for side in [-1.,1.]:
		for z in [-.225,.225]:
			kit._box(self,Vector3(.034,.766,.034),at+Vector3(.477*side,.388,z),INK)
	kit._box(self,Vector3(1.14,.064,.59),at+Vector3.UP*.782,"d6ab75")
	kit._box(self,Vector3(1.08,.516,.027),at+Vector3(0,.52,.257),dye)
	kit._box(self,Vector3(1.08,.05,.034),at+Vector3(0,.285,.257),PAPER)
	kit._text(self,at+Vector3(0,.56,.274),Book.ROLE[person.kind],.16,PAPER)
	for side in [-1.,1.]:
		kit._box(self,Vector3(.038,1.29,.038),at+Vector3(.49*side,1.44,-.23),INK)
	kit._box(self,Vector3(1.18,.302,.065),at+Vector3(0,1.911,-.23),INK)
	kit._text(self,at+Vector3(0,1.912,-.193),"校园市集" if shop else "校园委托",.167,PAPER)
	if shop:
		kit._box(self,Vector3(1.31,.06,.885),at+Vector3(0,2.105,0),dye).rotation.x=.14
		for j in 7:
			var offset:=Vector3((j-3)*.18,1.992,.417)
			kit._box(self,Vector3(.179,.097,.038),at+offset,PAPER if j%2 else dye)
	for i in 4:
		kit._box(self,Vector3(.29,.041,.225),at+Vector3(-.264,.835+.042*i,.008),[INK,"e5b344","7e9682",PAPER][i]).rotation.y=.086*i
	if person.kind=="box":
		box=package()
		box.position=at+Vector3(.26,.816,0)
		add_child(box)
	elif person.kind=="tape":
		box=Node3D.new()
		add_child(box)
		kit._box(box,Vector3(.39,.238,.146),at+Vector3(.19,.934,0),INK)
		kit._disk(box,at+Vector3(.121,.934,.075),.084,"88a1a0")
		kit._box(box,Vector3(.115,.036,.01),at+Vector3(.294,.98,.076),PAPER,true)
		kit._box(box,Vector3(.011,.354,.011),at+Vector3(.3,1.196,-.052),INK).rotation.z=-.28
	elif person.kind=="photo":
		kit._box(self,Vector3(.221,.15,.105),at+Vector3(.246,.89,.049),INK)
		kit._disk(self,at+Vector3(.232,.89,.104),.061,PAPER)
		kit._disk(self,at+Vector3(.232,.89,.11),.05,"243348")
	else:
		for j in 5:kit._box(self,Vector3(.057,.226+(.031 if j%2 else 0.),.19),at+Vector3(.12+.06*j,.932,0),[INK,PAPER,dye,"dfac53","218878"][j])
	var body:=StaticBody3D.new()
	body.collision_layer=1
	add_child(body)
	for j in 2:
		var shape:=CollisionShape3D.new()
		shape.shape=BoxShape3D.new()
		shape.shape.size=Vector3(1.12,.82,.57) if j==0 else Vector3(1.09,1.32,.06)
		shape.position=at+(Vector3(0,.412,0) if j==0 else Vector3(0,1.45,-.23))
		body.add_child(shape)
	cast.setup(self,c.world,true)
	cast.parent.visible=c.world.extras.visible
	foot.y=c.world.town.level(to_global(foot))-position.y
	label=kit._text(self,Vector3(.49,2.16,0),person.person,.14,PAPER)
	label.billboard=BaseMaterial3D.BILLBOARD_ENABLED
	label.outline_size=20
	label.outline_modulate=Color(INK)

func step(dt:float,t:float,rain:bool):
	var player:=to_local(c.world.avatar.position)
	var eye:=to_local(c.world.cam.global_position)
	var facing:=atan2(foot.x-player.x,foot.z-player.z) if player.length_squared()<25. else PI+.19*sin(.7*t+id)
	cast.place("partner",foot,facing,player,eye,dt,t,rain,false,id+20)
	if box:box.visible=c.d.job!=id

# The camera keeps rendering while the simulation clock is paused.
func _process(_dt:float):
	var dist:=global_position.distance_to(c.world.cam.global_position)
	label.visible=dist<24. and c.world.hud.visible and not c.world.photo.active and not c.world.flight.active and c.world.extras.visible
	if label.visible:
		label.position.y=2.62 if c.s.wet() else 2.31 if id in Book.STORE else 2.23
		label.pixel_size=clampf(dist*.000395,.0015,.0079)
		label.text=Book.PEOPLE[id].person+("  ·  伙伴" if c.bond(id)>=2 else "")
		label.modulate=Color("ffcf6f") if c.d.job==id else Color(PAPER)
