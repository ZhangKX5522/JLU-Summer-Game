extends Node3D
## Free-running local scenery. No colliders, input handlers or gameplay state.
const Student=preload("res://actor/student.gd")
const Dye=preload("res://actor/walker.gdshader")
const CLOTH=[
	["638d9a","b5a685","334554"],
	["e0bb7b","3d484f","4b6046"],
	["b66450","445565","403936"],
	["4c7469","686258","b7863d"],
	["49597a","99836b","443a34"],
	["d6d3c0","3c505f","4c6e71"]]
class Walker:
	var student:Node3D
	var start:Vector3
	var finish:Vector3
	var speed:float
	var offset:float
	var size:float
	var side:=0.
	var last:=-1.
	var lane:=0.
var _clock:=0.
var _walkers:Array[Walker]=[]
var _models:Array[Mesh]=[]

# Contiguous primitive ranges from tools/actor/model.py. Keep the large
# garment shells but drop seams, electronics, grip variants and fine details.
func _light_mesh(cap:bool,bag:bool)->Mesh:
	var src:Mesh=Student.BODY
	if src.surface_get_array_index_len(0)!=70936*3:return src
	var a:=src.surface_get_arrays(0)
	var indices:PackedInt32Array=a[Mesh.ARRAY_INDEX]
	var keep:=PackedInt32Array()
	var parts:=[[0,1508],[1604,1888],[3146,3574],[4002,4062],[4138,4166],[4262,4546],[5804,6232],[6660,6720],[6796,6890],[7174,8466],
		[15358,15738],[15894,17138],[19726,19842],[20626,21446],[23234,24478],[27066,27182],[27966,28786],
		[30574,32586],[35044,35760],[36176,36892],[37308,37864],[38556,39396],[40072,41468]]
	parts.append([12382,13018])
	if cap:
		parts.append([13698,14234])
	else:
		# Fit the rounded crown to the head as a cropped hairline.
		var verts:PackedVector3Array=a[Mesh.ARRAY_VERTEX]
		var colors:PackedColorArray=a[Mesh.ARRAY_COLOR]
		var crown:=indices.slice(12382*3,13018*3)
		crown.sort()
		for j in range(crown[0],crown[-1]+1):
			var p:=verts[j]
			verts[j]=Vector3(p.x*.956,p.y-.015+.005*sin(86.*p.x+5.*p.z),p.z*.963)
			colors[j]=Color(.021,.011,.008,0.)
		a[Mesh.ARRAY_VERTEX]=verts
		a[Mesh.ARRAY_COLOR]=colors
	if bag:parts.append_array([[44114,44378],[45310,45574],[46626,48326],[52284,52712]])
	for block in parts:
		keep.append_array(indices.slice(block[0]*3,block[1]*3))
	a[Mesh.ARRAY_INDEX]=keep
	# Bind-space Z distinguishes sleeves from the backpack in winter.
	var model:=ArrayMesh.new()
	model.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,a)
	return model

func _spawn(a:Vector2,b:Vector2,fraction:float,pace:float,dye:int,height:float,kind:int,lane:=0.)->void:
	var w:=Walker.new()
	w.start=Vector3(a.x,0.,-a.y)
	w.finish=Vector3(b.x,0.,-b.y)
	w.size=height
	w.offset=fraction
	w.speed=pace
	w.lane=lane
	var student=Student.new()
	student.visible=false
	add_child(student)
	student.pose("walk",0.,0.,0.,0.,0.,0.)
	student.scale=Vector3(height,height,height)
	student.body.mesh=_models[kind]
	var mat:=ShaderMaterial.new()
	mat.shader=Dye
	mat.set_shader_parameter("shirt",Color(CLOTH[dye][0]))
	mat.set_shader_parameter("jeans",Color(CLOTH[dye][1]))
	mat.set_shader_parameter("pack",Color(CLOTH[dye][2]))
	student.body.material_override=mat
	student.body.visibility_range_end=89.
	student.body.visibility_range_end_margin=3.
	w.student=student
	_walkers.append(w)

func _ready()->void:
	_models=[_light_mesh(true,true),_light_mesh(false,true),_light_mesh(false,false)]
	_spawn(Vector2(25.7,26),Vector2(25.7,91),.32,1.28,3,.955,0)
	_spawn(Vector2(-25.7,26),Vector2(-25.7,91),.77,1.39,2,1.023,1)
	_spawn(Vector2(16,119),Vector2(16,164),.12,1.16,0,.976,0)
	_spawn(Vector2(17.18,119),Vector2(17.18,164),.125,1.16,1,.927,1)
	_spawn(Vector2(-16,114),Vector2(-16,164),.83,1.35,4,1.041,0)
	_spawn(Vector2(-12,115),Vector2(12,115),.59,1.32,5,.981,1)
	var may:=Vector2(-1067.797,1023.844)
	var axis:=deg_to_rad(146.762)
	for s in [-1.,1.]:
		_spawn(may+Vector2(48.,4.3*s).rotated(axis),may+Vector2(156.,4.3*s).rotated(axis),.41+s*.3,1.28,1 if s>0 else 0,.97+.044*s,1 if s>0 else 0)
		_spawn(may+Vector2(-43.,16.*s).rotated(axis),may+Vector2(-24.,16.*s).rotated(axis),.34+s*.21,1.14,4 if s>0 else 2,.96-.03*s,0)
	_spawn(Vector2.ZERO,Vector2.ZERO,.08,3.82,5,.994,2,38.45)
	_spawn(Vector2.ZERO,Vector2.ZERO,.54,4.23,2,.96,2,41.01)

# Two straights connected by tangent half-circles. Field lanes use the
# stadium's radius. Walkers turn at each path end in a narrow parallel lane.
func _place(w:Walker,eye:Vector3,dt:float,town:Node3D)->void:
	var runner:=w.lane>0.
	var r:=w.lane if runner else .32
	var length:=84.4 if runner else w.start.distance_to(w.finish)
	var half:=length+PI*r
	var distance:=_clock*w.speed+2.*half*w.offset
	var section:=fposmod(distance,half*2.)
	var side:=1. if section<half else -1.
	var along:=fposmod(section,half)
	var angle:=maxf(0.,(along-length)/r)
	var forward:=Vector3.FORWARD.rotated(Vector3.UP,deg_to_rad(-10.4)) if runner else w.start.direction_to(w.finish)
	var across:=forward.cross(Vector3.UP)
	var origin:=Vector3(-325.4,0.,-717.) if runner else (w.start+w.finish)*.5
	var p:=origin+side*(across*r*cos(angle)+forward*(minf(along,length)-length*.5+r*sin(angle)))
	var diff:=eye-p
	diff.y=0.
	var d:=diff.length()
	if d>89.:
		w.student.visible=false
		w.last=-1.
		return
	var heading:=side*(forward*cos(angle)-across*sin(angle))
	var lateral:=heading.cross(Vector3.UP)
	var sign_side:=1. if diff.dot(lateral)<0. else -1.
	if absf(w.side)>.12:sign_side=signf(w.side)
	w.side=move_toward(w.side,sign_side*.87*(1.-smoothstep(.65,3.25,d)),dt*1.63)
	p+=lateral*w.side
	p.y=town.call("level",p)
	w.student.position=p
	w.student.rotation.y=atan2(-heading.x,-heading.z)
	w.student.visible=true
	if _clock-w.last>=(0. if d<16. else (.038 if d<39. else .073)):
		var stride:=lerpf(1.4,2.7,smoothstep(2.25,4.35,w.speed))
		w.student.call("pose","walk",0.,fposmod(distance/(stride*w.size),1.)*TAU,w.speed,0.,0.,_clock+w.offset*18.)
		w.student.get_node("StudentRig/Summer Student").cast_shadow=1 if d<36. else 0
		w.last=_clock

func update_local(dt:float,eye:Vector3,town:Node3D)->void:
	_clock+=dt
	for w in _walkers:_place(w,eye,dt,town)
