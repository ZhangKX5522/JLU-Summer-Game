extends RefCounted
## Portable stage equipment. Local +Z is the front of the projection screen.
const FONT=preload("res://ui/han.ttf")
const CONTACT=preload("res://world/contact.gd")
const Chapter=preload("res://after/qinghu.gd")
const CANVAS=Vector3(Chapter.LAKE.x,.025,-Chapter.LAKE.y)
const AXIS=1.075
const INK="242835"
const BRASS="ffba52"
const KEYS="ebe5cb"
const SEATS=[
	# x, row. Pivots match the desk centre lines in teaching.py.
	[-.87,3],[.29,3],[-5.03,5],[1.45,6],[5.61,2],[-.29,8],
	[4.45,7],[-1.45,6],[.87,9],[5.03,7],[-5.61,5],[-.29,1]]
var fabric:Node3D
var blocking:StaticBody3D
var cloth:CollisionShape3D
var caption:Label3D
var projector:Node3D
var spill:OmniLight3D
var panels:Array[MeshInstance3D]=[]
var film:StandardMaterial3D
var _slides:Array[Texture2D]=[]
var _frame:=-1
var _mats:={}
var _voices:AudioStreamPlayer3D
var _next_voice:=0.

static func lawn(x:float,z:float)->Vector3:
	return CANVAS+Basis(Vector3.UP,AXIS)*Vector3(x,0,z)

func _paint(mesh:Mesh,colour:String,light:=false):
	var key:=colour+str(light)
	if not _mats.has(key):
		var mat:=StandardMaterial3D.new()
		mat.albedo_color=Color(colour)
		mat.roughness=.56
		if light:
			mat.emission_enabled=true
			mat.emission=mat.albedo_color
			mat.emission_energy_multiplier=1.35
		_mats[key]=mat
	mesh.material=_mats[key]

func _part(parent:Node3D,mesh:Mesh,at:Vector3)->MeshInstance3D:
	var m:=MeshInstance3D.new()
	m.mesh=mesh
	m.position=at
	m.visibility_range_end=88.
	parent.add_child(m)
	return m

func _box(parent:Node3D,size:Vector3,at:Vector3,c:String,lit:=false)->MeshInstance3D:
	var mesh:=BoxMesh.new()
	mesh.size=size
	_paint(mesh,c,lit)
	return _part(parent,mesh,at)

func _disk(parent:Node3D,at:Vector3,r:float,c:String):
	var mesh:=CylinderMesh.new()
	mesh.radial_segments=28
	mesh.rings=0
	mesh.height=.005
	mesh.top_radius=r
	mesh.bottom_radius=r
	_paint(mesh,c)
	_part(parent,mesh,at).rotation.x=PI*.5

func _text(parent:Node3D,at:Vector3,words:String,h:float,hex:String)->Label3D:
	var label:=Label3D.new()
	label.font=FONT
	label.font_size=80
	label.outline_size=0
	label.pixel_size=h/80.
	label.text=words
	label.double_sided=false
	label.modulate=Color(hex)
	label.position=at
	label.visibility_range_end=88.
	label.texture_filter=BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	parent.add_child(label)
	return label

func loudspeaker(parent:Node3D)->Node3D:
	# .222 × .162 m base fits the .256 × .206 m tapered bicycle basket.
	var box:=Node3D.new()
	box.name="BandSpeaker"
	parent.add_child(box)
	_box(box,Vector3(.222,.315,.162),Vector3(0,.17,0),"1a1c23")
	_box(box,Vector3(.205,.293,.006),Vector3(0,.17,.083),"353947")
	for x in [-.084,.084]:
		_box(box,Vector3(.034,.023,.139),Vector3(x,.012,0),INK)
		_box(box,Vector3(.016,.041,.027),Vector3(x,.346,0),INK)
	_box(box,Vector3(.181,.018,.029),Vector3(0,.362,0),INK)
	for i in 3:
		_disk(box,Vector3(.046*(i-1),.286,.09),.012,BRASS if i==0 else "d4c293")
	for i in 4:
		_disk(box,Vector3(0,.157,.088+i*.005),[.091,.085,.072,.037][i],[BRASS,INK,"454854","14151c"][i])
	# Stamped band label on the battery lid and a matching tag on the grille.
	_box(box,Vector3(.136,.04,.002),Vector3(0,.211,-.081),"b23130").rotation.z=-.17
	var band:=_text(box,Vector3(0,.211,-.0825),"湖 畔 乐 队",.019,"fff2cf")
	band.rotation=Vector3(0,PI,-.17)
	_text(box,Vector3(0,.044,.089),"湖 畔 乐 队",.017,KEYS)
	return box

func _project(parent:Node3D,at:Vector3,w:float):
	if not film:
		film=StandardMaterial3D.new()
		film.shading_mode=BaseMaterial3D.SHADING_MODE_UNSHADED
		film.albedo_color=Color(1.14,1.11,1.08)
		var folder:="res://ui/folio/art/"
		for file in ["11-pavilion.jpg","13-willow.jpg","20-bridgeside.jpg","19-honghu.jpg"]:
			_slides.append(load(folder+file))
	var mesh:=QuadMesh.new()
	mesh.size=Vector2(w,w*.5625)
	mesh.material=film
	var panel:=_part(parent,mesh,at)
	panel.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	panel.hide()
	panels.append(panel)

func lecture(parent:Node3D):
	for x in [-4.14,4.14]:
		_project(parent,Vector3(x,2.738,-8.953),3.414)

func _short_throw(base:Node3D):
	# The projector sits on its shipping case in front of the screen.
	# The case stays closed in rain and doubles as a seat-height barrier.
	var plinth:=Vector3(0,.242,1.29)
	_box(base,Vector3(.64,.59,.439),plinth,"243641")
	for y in [.079,.435,.54]:
		_box(base,Vector3(.651,.025,.452),Vector3(0,y,1.29),"9098a1")
	for x in [-.24,.24]:
		_box(base,Vector3(.041,.135,.022),Vector3(x,.425,1.516),BRASS)
	_text(base,Vector3(0,.279,1.513),"放映设备",.065,"d8dcde")
	_solid(plinth,Vector3(.65,.6,.45))
	projector=Node3D.new()
	base.add_child(projector)
	projector.position=Vector3(0,.555,1.29)
	_box(projector,Vector3(.46,.113,.319),Vector3(0,.062,0),"d8d7d3")
	_box(projector,Vector3(.403,.058,.01),Vector3(0,.062,.159),"38404a")
	_box(projector,Vector3(.029,.012,.01),Vector3(.154,.061,.169),"5cedb7",true)
	_disk(projector,Vector3(0,.065,-.16),.047,"74adec")
	_box(projector,Vector3(.184,.004,.095),Vector3(0,.121,0),"414149")
	spill=OmniLight3D.new()
	spill.light_color=Color("ffe8ba")
	spill.light_energy=1.3
	spill.light_specular=.1
	spill.omni_range=4.85
	spill.position=Vector3(0,1.89,.98)
	base.add_child(spill)

func lake(parent:Node3D):
	var base:=Node3D.new()
	base.name="LawnCinema"
	parent.add_child(base)
	base.position=CANVAS
	base.rotation.y=AXIS
	# Retractable outdoor screen, weighted legs and lamp strip.
	for x in [-1.84,1.84]:
		_box(base,Vector3(.19,.156,.81),Vector3(x,.031,0),INK)
		_box(base,Vector3(.045,3.04,.045),Vector3(x,1.596,0),"424754")
		_box(base,Vector3(.065,.13,.065),Vector3(x,1.006,0),BRASS)
		var shadow:=CONTACT.new(.95,1.86,.47)
		base.add_child(shadow)
		shadow.position.x=x
	_box(base,Vector3(3.93,.1,.106),Vector3(0,3.08,0),INK)
	for i in 12:
		_box(base,Vector3(.061,.044,.055),Vector3((i-5.5)*.305,3.076,.061),"ffd791",true)
	fabric=Node3D.new()
	base.add_child(fabric)
	fabric.position.y=3.04
	_box(fabric,Vector3(3.68,2.13,.034),Vector3(0,-1.065,0),INK)
	_box(fabric,Vector3(3.55,2.,.01),Vector3(0,-1.065,.02),KEYS)
	_box(fabric,Vector3(3.8,.053,.056),Vector3(0,-2.13,0),"464454")
	var title:=_box(fabric,Vector3(3.17,1.79,.01),Vector3(0,-1.065,.03),"184050")
	title.mesh.material.shading_mode=BaseMaterial3D.SHADING_MODE_UNSHADED
	_text(fabric,Vector3(0,-.945,.039),"清 湖 七 点 见",.302,"fff4d8")
	_text(fabric,Vector3(0,-1.435,.039),"19:00    /    湖 畔 放 映 社",.111,"ffd280")
	_project(fabric,Vector3(0,-1.065,.044),3.54)
	# Low equipment case beside the screen stays out when the cloth rolls up.
	_box(base,Vector3(.91,.53,.48),Vector3(-1.43,.215,.77),"263748")
	for y in [.055,.364,.48]:
		_box(base,Vector3(.916,.027,.49),Vector3(-1.43,y,.77),"a8a7a1")
	caption=_text(base,Vector3(-1.43,.225,1.017),"放 映 社",.093,"fff4d8")
	blocking=StaticBody3D.new()
	base.add_child(blocking)
	for x in [-1.84,1.84]:
		_solid(Vector3(x,1.53,0),Vector3(.13,3.06,.28))
	_solid(Vector3(-1.43,.24,.77),Vector3(.91,.48,.48))
	cloth=_solid(Vector3(0,1.975,0),Vector3(3.68,2.13,.034))
	_short_throw(base)

func _solid(at:Vector3,span:Vector3)->CollisionShape3D:
	var col:=CollisionShape3D.new()
	col.shape=BoxShape3D.new()
	col.shape.size=span
	col.position=at
	blocking.add_child(col)
	return col

func chatter(parent:Node3D,at:Vector3,t:float,improv:bool):
	if t<_next_voice or DisplayServer.get_name()=="headless":return
	if not _voices:
		_voices=AudioStreamPlayer3D.new()
		_voices.stream=preload("res://sound/murmur.wav")
		_voices.unit_size=5.
		_voices.max_distance=19.
		parent.add_child(_voices)
	_voices.position=at
	_voices.volume_db=-13. if improv else -20.
	_voices.pitch_scale=1.+.135*sin(t*2.83)
	_voices.play()
	_next_voice=t+(3.4 if improv else 7.8)+sin(t*3.7)

func update(d:Dictionary,raining:bool):
	var live:bool=d.day==1 and d.minute<Chapter.RETURN
	var rolling:=false
	if fabric:
		var shut:float=1. if not live else (smoothstep(Chapter.DEPART,Chapter.DEPART+.5,d.minute) if raining else 0.)
		fabric.scale.y=1.-.976*shut
		projector.visible=shut<.5
		spill.visible=live and shut<.5
		if cloth.disabled!=(shut>.57):cloth.set_deferred("disabled",shut>.57)
		rolling=live and d.result in ["lake","silent"]
		caption.text="放 映 社" if d.day==1 else {"silent":"配音招募","delay":"择日补映"}.get(d.result,"感谢到场")
	else:
		rolling=live and d.result in ["preview","room"]
	if not panels:return
	var frame:=floori(d.minute*1.8)%_slides.size() if rolling else -1
	if frame==_frame:return
	_frame=frame
	if rolling:film.albedo_texture=_slides[frame]
	for p in panels:p.visible=rolling
