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
	["d6d3c0","3c505f","4c6e71"],
	["b0878b","595b60","806854"],
	["523f50","74757a","365752"],
	["dddeda","89765f","a05243"],
	["38526c","475667","bc8948"],
	["8a98b7","33475a","674952"],
	["e1c8a7","426278","494755"]]
const Visitor=preload("res://actor/visitor.gd")
const Routes=preload("res://actor/routes.gd")
const Props=preload("res://actor/props.gd")
enum { CAMPUS, DINING, HOME, LEISURE, TRACK, COURT, CYCLING, REST }
signal ball_hit(position:Vector3)
# The first four role numbers also index the local sound mix.
var activity:=Vector4.ZERO
var nearest:=[Vector3.INF,Vector3.INF,Vector3.INF,Vector3.INF]

class Walker:
	var student:Visitor
	var center:Vector3
	var forward:Vector3
	var radius:=0.
	var line:=0.
	var speed:=0.
	var offset:=0.
	var size:=1.
	var side:=0.
	var last:=-1.
	var threshold:=0.
	var group:int
	var role:int
	var pin:int
	var index:int
	var member:=0.
	var weight:=0.
	var dye:int
	var style:int
	var seed:float
	var period:=.8
	var hit:=-1
	var detour:=Vector4.ZERO
	var clerk:=Vector3.INF
	# Both people in a pair share a centreline and turn angle. The
	# outside partner takes longer steps around each bend.
	func sample(distance:float)->Transform3D:
		if radius==0.:return Transform3D(Basis.looking_at(forward),center)
		var half:=line+PI*radius
		var section:=fposmod(distance,half)
		var sign_side:=1. if fposmod(distance,half*2.)<half else -1.
		var angle:=maxf(0.,(section-line)/radius)
		var lateral:=forward.cross(Vector3.UP)
		var heading:=sign_side*(forward*cos(angle)-lateral*sin(angle))
		var at:=center+sign_side*(lateral*radius*cos(angle)+forward*(minf(section,line)-line*.5+radius*sin(angle)))
		var right:=heading.cross(Vector3.UP)
		at+=right*member
		if detour.y!=0.:
			# Keep both companions on the same side of a kiosk. Ease into
			# the bypass 5.4 m out and align their shoulders with the path.
			var along:=(at-center).dot(forward)-(detour.x if sign_side>0. else detour.z)
			if absf(along)<5.4:
				var u:=clampf((absf(along)-1.5)/3.9,0.,1.)
				var shift:=detour.y if sign_side>0. else detour.w
				at+=lateral*shift*(1.-u*u*(3.-2.*u))
				heading=(heading-lateral*(heading.dot(forward)*signf(along)*shift*6.*u*(1.-u)/3.9)).normalized()
				right=heading.cross(Vector3.UP)
		return Transform3D(Basis(right,Vector3.UP,-heading),at)
	func distance_walked(distance:float)->float:
		if member==0.:return distance
		var half:=line+PI*radius
		return distance+member*(floorf(distance/half)*PI+maxf(0.,(fposmod(distance,half)-line)/radius))

var _clock:=0.
var _clip:=0.
var _walkers:Array[Walker]=[]
var _models:Array[Mesh]=[]
var _dyes:Array[ShaderMaterial]=[]
var _pool:Array[Visitor]=[]
var _kit:Props
var _hero_mist:MeshInstance3D
var _fitted:=false
var _target:=Vector3.INF
var _game
var _query:=PhysicsShapeQueryParameters3D.new()
var _last_hour:=-1.

# Contiguous primitive ranges from tools/actor/model.py. Keep the large
# garment shells and grip variants. Only the phone users need electronics.
func _light_mesh(cap:bool,bag:bool,phone:=false)->Mesh:
	var src:Mesh=Student.BODY
	if src.surface_get_array_index_len(0)!=70936*3:return src
	var a:=src.surface_get_arrays(0)
	var indices:PackedInt32Array=a[Mesh.ARRAY_INDEX]
	var keep:=PackedInt32Array()
	var parts:=[[0,1508],[1604,1888],[6824,6890],[7174,8466],
		[15358,15738],[15894,17138],[19726,19842],[20626,21446],[23234,24478],[27066,27182],[27966,28786],
		[30574,32586],[35044,35760],[36176,36892],[37308,37864],[38556,42144]]
	parts.append([12382,13018])
	if cap:
		parts.append_array([[3146,3574],[4002,4062],[4138,4166],[4262,4546],[5804,6232],[6660,6720],[6796,6824],[13698,14234]])
	else:
		parts.append_array([[1888,3146],[4262,5804],[8466,10180]])
		# Fit the rounded crown to the head as a cropped hairline.
		var verts:PackedVector3Array=a[Mesh.ARRAY_VERTEX]
		var colors:PackedColorArray=a[Mesh.ARRAY_COLOR]
		var crown:=indices.slice(12382*3,13018*3)
		crown.sort()
		for j in range(crown[0],crown[-1]+1):
			var p:=verts[j]
			var fringe:=(1.-smoothstep(1.679,1.736,p.y))*(.004*sin(86.*p.x+5.*p.z)+.004*cos(135.*p.x+7.*p.z)-.005)
			verts[j]=Vector3(p.x*.963,p.y+fringe,p.z*.947)
			colors[j]=Color(.021,.011,.008,0.)
		a[Mesh.ARRAY_VERTEX]=verts
		a[Mesh.ARRAY_COLOR]=colors
	if phone:parts.append([42144,44114])
	if bag:parts.append_array([[44114,44378],[45310,45574],[46626,48326],[52284,52712]])
	for block in parts:
		keep.append_array(indices.slice(block[0]*3,block[1]*3))
	a[Mesh.ARRAY_INDEX]=keep
	# Bind-space Z distinguishes sleeves from the backpack in winter.
	var model:=ArrayMesh.new()
	model.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,a)
	if bag:model.set_meta("daypack",true)
	return model

func _ready():
	_game=get_parent()
	_kit=Props.new()
	_models=[_light_mesh(true,true),_light_mesh(false,true),_light_mesh(false,false),_light_mesh(true,false),_light_mesh(false,false,true)]
	for i in CLOTH.size():
		var mat:=ShaderMaterial.new()
		mat.shader=Dye
		mat.set_shader_parameter("shirt",Color(CLOTH[i][0]))
		mat.set_shader_parameter("jeans",Color(CLOTH[i][1]))
		mat.set_shader_parameter("pack",Color(CLOTH[i][2]))
		mat.set_shader_parameter("tone",.8+.37*fposmod(i*.382+.31,1.))
		_dyes.append(mat)
	var body:=CapsuleShape3D.new()
	body.radius=.39
	body.height=1.88
	_query.shape=body
	_query.collision_mask=3
	for i in 8:_pool.append(_new_student())
	_setup_routes()

func _new_student()->Visitor:
	var student:=Visitor.new()
	student.visible=false
	add_child(student)
	return student

func _person(group:int,role:int,pin:int,threshold:float)->Walker:
	var w:=Walker.new()
	w.group=group
	w.role=role
	w.pin=pin
	w.threshold=threshold
	w.index=_walkers.size()
	w.seed=fposmod((w.index+1)*.61803399,1.)*9.416
	w.dye=(w.index*7+pin)%CLOTH.size()
	w.size=.917+.127*fposmod(.61+w.index*.717,1.)
	w.style=0 if w.index%3==0 else 1
	if role==Visitor.READ or role==Visitor.DRIBBLE:w.style=2
	if role==Visitor.RUN:w.style=3 if w.index%4==0 else 2
	if role==Visitor.PHONE:w.style=4
	if role in [Visitor.READ,Visitor.RIDE,Visitor.DRIBBLE]:w.size=1.
	_walkers.append(w)
	return w

func _stream(table:Array,group:int):
	for route in table:
		var a=Vector3(route[1],0,-route[2])
		var b=Vector3(route[3],0,-route[4])
		var length:=a.distance_to(b)
		var bike:=group==CYCLING
		var teams:=clampi(int(length/15.)+2,3,6)
		if bike:teams=2 if length<76. else 3
		if group==LEISURE or route[5]<1.:teams=mini(teams,3)
		var thresholds:=[.075,.29,.485,.677,.795,.919]
		var seed:=fposmod(route[0]*.619+a.x*.071,.91)
		var speed:=lerpf(2.96,3.78,seed) if bike else lerpf(1.14,1.51,seed)
		if group==LEISURE:speed*=.92
		for j in teams:
			var pair:bool=not bike and route[5]>1. and (j==1 or j==4)
			var arrival:=fposmod(seed+(j+.21*sin(4.65*j+seed))/teams,1.)
			for k in (2 if pair else 1):
				var w:=_person(group,Visitor.RIDE if bike else Visitor.WALK,route[0],thresholds[j])
				w.center=(a+b)*.5
				w.forward=a.direction_to(b)
				w.radius=route[5]
				w.line=length
				w.member=(-.606 if k==0 else .606) if pair else 0.
				w.speed=speed
				if _game.session and not bike:_stall_route(w,j)
				w.offset=arrival*2.*(w.line+PI*w.radius)+k*.211

# Survey pin -> contact index, lateral metres on outbound / return legs.
# In roaming there are no desks, so retain every original path and offset.
const KIOSKS={54:[0,-2.07,-1.12],59:[5,1.28,-.53],63:[12,1.08,1.08],
	22:[13,1.51,1.51],14:[27,.36,.36],21:[23,0.,0.],33:[26,0.,0.],
	23:[2,0.,0.],45:[7,0.,0.],70:[15,0.,0.]}

# Keep the turning arcs short of the new fleet's racks. Distances are
# cuts from either tangent centre, in metres on the original path.
const SETBACKS={6:[0.,9.1],28:[3.5,1.25],14:[3.4,0.],12:[0.,5.55],59:[6.85,0.],21:[0.,4.4]}

func _stall_route(w:Walker,team:int):
	if SETBACKS.has(w.pin):
		var ends:Array=SETBACKS[w.pin]
		w.line-=ends[0]+ends[1]
		w.center+=w.forward*((ends[0]-ends[1])*.5)
	if w.pin==12:w.center+=w.forward.cross(Vector3.UP)*.125
	if w.pin==67:
		w.detour=Vector4(2.5,-1.72,2.5,-1.72)
	if not KIOSKS.has(w.pin):return
	const Book=preload("res://after/contacts.gd")
	var rule:Array=KIOSKS[w.pin]
	var stand:=Book.stand(rule[0])
	w.clerk=stand+Book.side(rule[0])*Vector3(.59,0,-.18)
	var along:=(stand-w.center).dot(w.forward)
	if w.pin==33:
		# The narrow lakeside walk is split by the stand. Keep groups on
		# both approaches with the turning arcs entirely on the pavement.
		var first:=along+3.4 if team!=1 else -w.line*.5
		var last:=w.line*.5 if team!=1 else along-3.4
		w.center+=w.forward*((first+last)*.5)
		w.line=last-first
	else:
		# At Dingxin, the return leg runs past a rack 6.56 m from the desk.
		w.detour=Vector4(along,rule[1],along-6.56 if w.pin==54 else along,rule[2])

func _setup_routes():
	_stream(Routes.CAMPUS,CAMPUS)
	_stream(Routes.DINING,DINING)
	_stream(Routes.HOME,HOME)
	_stream(Routes.LEISURE,LEISURE)
	_stream(Routes.BIKE,CYCLING)
	# The blue track's inner edge is 36.5 m from the arc centre.
	for j in 8:
		var w:=_person(TRACK,Visitor.RUN,8,.072+j*.113)
		# The grandstand extension intersects the outer three lanes.
		# Follow the five inner lanes with staggered starts.
		w.radius=37.11+1.22*(j%5)
		w.line=84.4
		w.center=Vector3(-325.4,0.,-717.)
		w.forward=Vector3.FORWARD.rotated(Vector3.UP,deg_to_rad(-10.4))
		w.speed=3.06+.97*fposmod(.317*(j%5),1.)
		w.offset=[19.,224.,31.,271.,353.,158.,47.,275.][j]
	# Keep each ball on a marked half court. They never move onto paths.
	for court in [[3,0,1,.071],[4,0,-1,.237],[2,1,-1,.34],[2,2,1,.548],[6,0,1,.68],[5,2,-1,.81]]:
		var w:=_person(COURT,Visitor.DRIBBLE,10,court[3])
		w.center=Vector3(-177.25+17.5*court[0]-1.21,0.,-697.-court[1]*33.-5.37*court[2])
		w.forward=Vector3.FORWARD.rotated(Vector3.UP,-.15*float(court[2]))*float(court[2])
		w.period=.782+w.seed*.005
	# Stationary phone users are on the margins, outside the walking lanes.
	for item in [[0,14.4,99.5,-.91],[6,115.5,805.5,-.89],[12,-88.5,912.,-.67],[13,-1083.3,1032.28,.85],[41,-13.,280.,2.34],[1,160.,470.,1.73]]:
		var w:=_person(CAMPUS,Visitor.PHONE,item[0],.167)
		w.center=Vector3(item[1],0,-item[2])
		w.forward=Vector3.FORWARD.rotated(Vector3.UP,item[3])

func _seat_readers():
	_fitted=true
	_hero_mist=_kit.breath(_game.hero,.37)
	# Address a real bench by its coordinates and sit at the right-hand
	# end. The centre slot and the entire approach remain interactive.
	for stop in _game.street.all:
		if stop.is_ring or stop.is_bike:continue
		var p:Vector3=stop.pos()
		for xy in [Vector2(27.53,78.),Vector2(25,121),Vector2(-30,275),Vector2(55.01,788.),Vector2(88.,642.),
				Vector2(97,767),Vector2(-290.62,345.14),Vector2(-876.75,951.16),Vector2(-323.47,844.75),
				Vector2(-1117.67,1066.33),Vector2(-1247.94,1132.09),Vector2(-707.17,808.01),Vector2(-277.5,949.06)]:
			if Vector2(p.x,-p.z).distance_squared_to(xy)>.1:continue
			var w:=_person(REST,Visitor.READ,-1,.21)
			w.center=p+stop.visual.basis.x*.827
			w.forward=-stop.visual.basis.z
			break

func _interval(h:float,a:float,b:float,edge:float)->float:
	return smoothstep(a-edge,a,h)*(1.-smoothstep(b,b+edge,h))

func _schedule(hour:float,rain:float,snow:float,winter:float)->PackedFloat32Array:
	# JLU undergraduate timetable. The shoulders lead each bell so people
	# are already on the road when the next period begins.
	var day:=_interval(hour,6.9,21.55,1.12)
	var change:=0.
	for bell in [7.833,9.667,11.667,13.333,15.167,17.167,18.333,19.833,21.5]:
		change=maxf(change,_interval(hour,bell-.138,bell+.21,.288))
	var meals:=maxf(_interval(hour,6.98,7.63,.41),maxf(_interval(hour,11.64,12.45,.39),_interval(hour,17.15,18.03,.49)))
	var back:=maxf(_interval(hour,20.91,22.2,.61),_interval(hour,11.97,12.31,.467))
	var morning:=_interval(hour,5.96,7.59,.58)
	var evening:=_interval(hour,16.83,20.37,.942)
	var active:=maxf(morning,evening)
	var outside:=(1.-rain)*(1.-snow*.94)
	var traffic:=day*.347+.16*evening+.656*change
	return PackedFloat32Array([
		traffic*(1.-.29*rain-.21*snow),(.109*day+.9*meals)*(1.-.17*rain-.19*snow),
		(.204*day+.396*change+.83*back+.29*meals)*(1.-.22*rain-.17*snow),
		(.402*day+.43*evening+.21*morning)*(1.-.36*rain-.43*snow),
		(.137*day+.882*active)*outside*(1.-.52*winter),
		(.195*day+.786*evening+.134*morning)*outside*(1.-winter),
		traffic*outside*(1.-.91*winter),
		_interval(hour,7.74,18.3-2.14*winter,.48)*outside*(1.-winter)
	])

func _clear(p:Vector3,town:Node3D)->bool:
	if town.surface(p) not in [1,2,3]:return false
	_query.transform=Transform3D(Basis.IDENTITY,p+Vector3.UP*.98)
	return get_world_3d().direct_space_state.intersect_shape(_query,1).is_empty()

func _avoid(w:Walker,frame:Transform3D,player:Vector3,town:Node3D,dt:float)->Transform3D:
	if _game.session and _game.session.traffic:
		player=_game.session.traffic.closest(frame.origin,player)
	var startled:=w.student.alarm if w.student and w.role==Visitor.WALK else 0.
	var toward:=player-frame.origin
	toward.y=0.
	var gap:=toward.length()
	if gap>5.5 and absf(w.side)<.001 and startled<=0. or w.role==Visitor.READ:return frame
	var right:=frame.basis.x
	if startled>0. and gap>2.:
		toward=w.student.alarm_from-frame.origin
		toward.y=0.
	var side:=signf(w.side) if absf(w.side)>.13 and not _game.photo.active else (-1. if toward.dot(right)>0. else 1.)
	if w.member!=0. and absf(toward.dot(right))<.31:side=signf(w.member)
	var avoid:=side*maxf(1.05*(1.-smoothstep(.79,4.78,gap)),1.21*startled)
	# Look ahead before committing to a side, especially beside parked
	# bicycles. A teleport or an offline camera sample has no lead time.
	var direct:bool=_game.photo.active or w.last<0.
	for option:float in [avoid,-avoid,avoid*.72,-avoid*.72]:
		var shift:=option if direct else move_toward(w.side,option,dt*2.62)
		var p:=frame.origin+right*shift
		if w.clerk!=Vector3.INF and Vector2(p.x-w.clerk.x,p.z-w.clerk.z).length_squared()<.81:continue
		p.y=town.level(p)
		if not _clear(p,town) or absf(frame.origin.y-p.y)>.092:continue
		if w.speed>0.:
			var ahead:=frame.origin+right*option-frame.basis.z*minf(.89,w.speed*.41)
			ahead.y=town.level(ahead)
			if not _clear(ahead,town) or absf(frame.origin.y-ahead.y)>.092:continue
		w.side=shift
		frame.origin=p
		return frame
	w.side=0.
	return frame

func _release(w:Walker):
	if not w.student:return
	if w.student.alarm>0. or w.student.body.material_overlay:w.student.calm()
	w.student.hide()
	_pool.append(w.student)
	w.student=null
	w.weight=0.
	w.last=-1.
	w.side=0.
	w.hit=-1

func _place(w:Walker,eye:Vector3,player:Vector3,dt:float,town:Node3D,density:float,snap:bool,rain:float,cold:bool):
	var limit:=98.+w.line*.5+w.radius
	var diff:=Vector2(w.center.x-eye.x,w.center.z-eye.z)
	if diff.length_squared()>limit*limit:
		_release(w)
		return
	if w.role==Visitor.PHONE:density*=1.-rain
	var intended:=density>=w.threshold
	if not intended and not w.student:return
	var rush:=0.
	# A startled pedestrian briefly hurries along the surveyed walkway.
	# Carry the extra distance forward so they never snap back into place.
	if w.student and w.role==Visitor.WALK and w.student.alarm>0. and not _game.photo.active:
		rush=w.student.alarm*1.74
		w.offset+=dt*rush
	var distance:=(_clock+_clip)*w.speed+w.offset
	var frame:=w.sample(distance)
	frame.origin.y=town.level(frame.origin) if w.role!=Visitor.READ else w.center.y
	var d:=eye.distance_to(frame.origin)
	if d>97.:
		_release(w)
		return
	var target:=1. if intended else 0.
	w.weight=target if snap else move_toward(w.weight,target,dt*.84)
	if w.weight<.001:
		_release(w)
		return
	frame=_avoid(w,frame,player,town,dt)
	var at:=frame.origin
	at.y=town.level(at) if w.role!=Visitor.READ else w.center.y
	var coverage:=smoothstep(0.,1.,w.weight)*(1.-smoothstep(79.,96.,d))
	if not w.student:
		w.student=_pool.pop_back() if not _pool.is_empty() else _new_student()
		var tail:=w.style in [1,2,4] and (w.index%4==1 or w.index%7==0)
		w.student.body.set_instance_shader_parameter("athlete",w.role==Visitor.RUN or w.role==Visitor.DRIBBLE)
		w.student.body.set_instance_shader_parameter("straps",w.style in [0,1])
		w.student.body.set_instance_shader_parameter("fit",w.seed/9.416)
		w.student.outfit(_kit,_models[w.style],_dyes[w.dye],w.role,w.index%6,tail,w.seed)
		w.student.visible=true
	var student:=w.student
	student.exposure(coverage)
	var steer:=0.
	if w.role==Visitor.RIDE:
		var section:=fposmod(distance,w.line+PI*w.radius)
		steer=_interval(section,w.line+.14,w.line+PI*w.radius-.13,.61)/w.radius
	var lean:=atan(steer*w.speed*w.speed/9.81)*.67
	student.transform=Transform3D((frame.basis*Basis(Vector3.BACK,lean)).scaled_local(Vector3.ONE*w.size),at)
	if snap:student.reset_physics_interpolation()
	if w.role<=Visitor.DRIBBLE:
		var value:=coverage*(1.-smoothstep(2.4,31.,d))
		if value>activity[w.role]:
			activity[w.role]=value
			nearest[w.role]=at
	var t:=_clock+_clip+w.seed
	if w.role==Visitor.DRIBBLE:
		var hit:=floori(t/w.period)
		if w.hit>=0 and hit!=w.hit and d<32. and coverage>.52 and not snap:ball_hit.emit(at)
		w.hit=hit
	if w.last<0. or snap or _clock-w.last>=(0. if d<16. else (.037 if d<41. else .074)):
		var length:=w.distance_walked(distance)
		var stride:=lerpf(1.4,2.7,smoothstep(2.25,4.35,w.speed))*w.size
		var gait:=fposmod(length/stride,1.)*TAU
		if w.role==Visitor.RIDE:gait=fposmod(length/(.34*2.3),TAU)
		var speed:=w.speed+rush
		if w.member!=0. and fposmod(distance,w.line+PI*w.radius)>w.line:speed*=1.+w.member/w.radius
		student.animate(w.role,speed,gait,length,steer,t,signf(w.member),smoothstep(.08,.94,rain),cold,w.period,d<22.)
		if cold and d<22.:student.breath.set_instance_shader_parameter("elapsed",_clock+_clip)
		student.body.cast_shadow=1 if d<42. else 0
		w.last=_clock

# Every shutter subsample is addressed absolutely. Seeking backwards or
# cancelling an export never advances the live simulation.
func studio_time(seconds:float)->void:
	_clip=seconds
	if visible and _game.photo.active:update_local(0.,_game.cam.position,_game.town)

func _process(dt:float):
	if _game.ready_to_play and visible and _game.photo.active:
		update_local(dt,_game.cam.position,_game.town)

func update_local(dt:float,eye:Vector3,town:Node3D)->void:
	if not _fitted:_seat_readers()
	var photo:bool=_game.photo.active
	if not photo:
		_clock+=dt
		_clip=0.
	var climate=_game.climate
	var snap:=eye.distance_squared_to(_target)>625. or absf(climate.hour-_last_hour)>.47
	_target=eye
	_last_hour=climate.hour
	var rain:float=climate.air.x
	var winter:float=climate.weights.w
	var traffic:=_schedule(climate.hour,rain,climate.air.y,winter)
	var cold:=winter>.001
	_hero_mist.visible=cold
	if cold:
		_hero_mist.transform=_game.hero.rig.get_bone_pose(2)*Transform3D(Basis.IDENTITY,Vector3(0,.073,-.134))
		_hero_mist.set_instance_shader_parameter("elapsed",_clock+_clip)
	activity=Vector4.ZERO
	nearest.fill(Vector3.INF)
	for w in _walkers:
		# On Qiushi Road the interactive couriers replace the scenery loop.
		if _game.session and w.group==CYCLING and w.pin==22:continue
		_place(w,eye,_game.avatar.position,dt,town,traffic[w.group],snap or photo,rain,cold)
