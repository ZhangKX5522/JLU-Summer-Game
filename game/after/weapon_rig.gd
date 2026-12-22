extends Node3D
## Local -Z points out of a prop tip. Each assembly pivots
## at the right palm. The models have no collision or game-state logic.
const Parts=preload("res://after/fleet_mesh.gd")
const TIPS=[Vector3.ZERO,Vector3(0,.079,-.214),Vector3(0,.092,-.615),
	Vector3(0,.098,-.854),Vector3(0,.282,.006)]
const SUPPORT=[Vector3.ZERO,Vector3(-.038,-.021,-.032),
	Vector3(-.003,.066,-.231),Vector3(-.003,.06,-.217)]
const PODS=[Vector3.ZERO,Vector3(0,-.063,.011),
	Vector3(0,.04,-.111),Vector3(0,.032,-.1)]
var world
var _active:=0
var _models:Array[Node3D]=[null]
var _pods:Array[Node3D]=[null]
var _moving:Array[Node3D]=[null]

class Builder extends Parts:
	# Chamfered shells extruded across the grip. A small flat rim
	# across each bevel catches daylight without depending on a normal map.
	func shell(p:Vector3,size:Vector3,bevel:float,dye:Color):
		var a:=size*.5
		var edge:=minf(bevel,minf(a.y,a.z)*.92)
		var radius:=minf(edge*.43,a.x*.35)
		var outline:=[Vector3(0,a.y,a.z-edge),Vector3(0,a.y-edge,a.z),
			Vector3(0,-a.y+edge,a.z),Vector3(0,-a.y,a.z-edge),
			Vector3(0,-a.y,-a.z+edge),Vector3(0,-a.y+edge,-a.z),
			Vector3(0,a.y-edge,-a.z),Vector3(0,a.y,-a.z+edge)]
		var mid:=Vector3.RIGHT*(a.x-radius)
		for j in outline.size():
			var b:Vector3=outline[j-1]
			var c:Vector3=outline[j]
			quad(p+b-mid,p+c-mid,p+c+mid,p+b+mid,dye)
			for sign_x in [-1.,1.]:
				var u:=b if sign_x>0. else c
				var w:=c if sign_x>0. else b
				var face:Vector3=p+Vector3.RIGHT*a.x*sign_x
				var zoom:=Vector3(1.,1.-radius/a.y,1.-radius/a.z)
				quad(p+u+sign_x*mid,p+w+sign_x*mid,face+w*zoom,face+u*zoom,dye)
				quad(face,face+u*zoom,face+u*zoom,face+w*zoom,dye)

	func cap(p:Vector3,r:float,thick:float,dye:Color):
		tube(p+Vector3.BACK*thick*.5,p+Vector3.FORWARD*thick*.5,r,dye,24)

	const ORANGE=Color("f58028")
	const AZURE=Color("1bc1cf")
	const VIOLET=Color("a088ee")
	const BLACK=Color("13191d")
	const BLUED=Color("394451")
	const EDGE=Color("606c75")
	const BAKELITE=Color("583326")
	const WALNUT=Color("9d522d")
	const MAPLE=Color("bd6b37")

	# A changing bevel and end profile keep the silhouette readable from
	# either shoulder. The wood grain follows each tapered cheek piece.
	func profile(rows:Array,dye:Color):
		var last:=[]
		for j in rows.size():
			var row:Vector4=rows[j] # longitudinal station, lower and upper edges, half-width
			var z:=row.x
			var h:=row.z
			var l:=row.y
			var w:=row.w
			var bevel:=minf(w*.38,(h-l)*.2)
			var hoop:=[Vector3(w,h-bevel,z),Vector3(w-bevel,h,z),Vector3(-w+bevel,h,z),
				Vector3(-w,h-bevel,z),Vector3(-w,l+bevel,z),Vector3(-w+bevel,l,z),
				Vector3(w-bevel,l,z),Vector3(w,l+bevel,z)]
			for i in 8:
				var k:=(i+1)%8
				var a:Vector3=hoop[i]
				var b:Vector3=hoop[k]
				if j==0 or j==rows.size()-1:
					var mid:=Vector3(0,(l+h)*.5,z)
					if j==0:quad(mid,b,b,a,dye.darkened(.21))
					else:quad(mid,a,a,b,dye.darkened(.21))
				if j==0:continue
				quad(last[i],last[k],b,a,dye.lightened(.045) if i%2==0 else dye)
			last=hoop

	func pin(y:float,z:float,w:float,r:=.004):
		tube(Vector3(-w,y,z),Vector3(w,y,z),r,EDGE)
		tube(Vector3(-w-.0006,y,z),Vector3(w+.0006,y,z),r*.54,INK,6)

	func handle(dye:Color):
		var slope:=Basis(Vector3.RIGHT,-.16)
		box(Vector3(0,-.008,0),Vector3(.034,.127,.044),dye,slope)
		for i in 12:
			box(Vector3(0,-.063+.008*i,.009-.0013*i),Vector3(.036,.003,.045),dye.darkened(.17),slope)
		pin(-.049,.008,.019)
		bar(Vector3(0,.045,-.063),Vector3(0,.001,-.056),.011,.006,INK)
		bar(Vector3(0,.001,-.056),Vector3(0,-.002,-.017),.011,.006,INK)
		bar(Vector3(0,.045,-.034),Vector3(0,.021,-.042),.012,.006,BLUED)
		bar(Vector3(0,.021,-.042),Vector3(0,.014,-.039),.012,.005,EDGE)

	func muzzle_ring(slot:int,r:float,dye:Color):
		var tip:Vector3=TIPS[slot]
		cap(tip+Vector3.BACK*.019,r,.037,INK)
		cap(tip+Vector3.BACK*.029,r*1.04,.009,dye)
		cap(tip+Vector3.BACK*.004,r*1.04,.007,EDGE)
		cap(tip,r*.72,.001,BLACK)

	# Average the side normals around each cylinder, keeping flat end caps.
	func tube(a:Vector3,b:Vector3,radius:float,color:Color,sides:=12):
		var offset:=v.size()
		super.tube(a,b,radius,color,sides)
		for i in sides:
			var k:=offset+12*i
			for j in 4:n[k+j]=(v[k+j]-(a if j<2 else b)).normalized()

	func chassis(parent:Node3D,wood:=false,blade:=false,at:=Vector3.ZERO)->MeshInstance3D:
		var paint:=ShaderMaterial.new()
		paint.shader=preload("res://after/weapon_finish.gdshader")
		paint.set_shader_parameter("hardwood",wood)
		paint.set_shader_parameter("blade",blade)
		var body:=part(parent,at)
		body.mesh.surface_set_material(0,paint)
		return body

	func pistol(parent:Node3D):
		handle(TYRE)
		shell(Vector3(0,.047,-.058),Vector3(.041,.028,.195),.008,INK)
		box(Vector3(0,.033,-.114),Vector3(.03,.007,.074),RUBBER)
		for j in 5:box(Vector3(0,.03,-.087-j*.013),Vector3(.035,.004,.007),BLACK)
		pin(.045,-.022,.023)
		for side in [-1.,1.]:
			box(Vector3(side*.022,.047,.005),Vector3(.005,.008,.025),EDGE)
		cap(Vector3(0,.079,-.14),.014,.105,INK)
		muzzle_ring(1,.016,ORANGE)
		chassis(parent)
		# One moving upper shell with a brushed rim, inset windows and sights.
		shell(Vector3(0,.079,-.067),Vector3(.043,.042,.228),.006,BLUED)
		box(Vector3(0,.083,-.028),Vector3(.044,.023,.044),EDGE)
		box(Vector3(0,.101,-.165),Vector3(.005,.012,.013),INK)
		box(Vector3(0,.105,-.158),Vector3(.003,.005,.002),ORANGE)
		for side in [-1.,1.]:
			box(Vector3(side*.01,.103,.03),Vector3(.012,.012,.019),TYRE)
			box(Vector3(side*.01,.105,.04),Vector3(.003,.003,.001),CREAM)
			box(Vector3(side*.0217,.096,-.067),Vector3(.001,.002,.212),EDGE)
			for j in 8:
				box(Vector3(side*.0217,.078,.035-j*.005),Vector3(.0015,.032,.002),INK,Basis(Vector3.RIGHT,.27))
			for j in 5:
				box(Vector3(side*.0217,.078,-.158+j*.006),Vector3(.0015,.032,.002),INK,Basis(Vector3.RIGHT,.27))

	func carbine(parent:Node3D):
		# Separate wood from the reflective metal so the grain stays matte.
		handle(BAKELITE)
		profile([Vector4(.041,.044,.097,.017),Vector4(.078,.043,.096,.018),
			Vector4(.111,.027,.095,.019),Vector4(.142,.004,.093,.021),
			Vector4(.198,-.017,.089,.022),Vector4(.248,-.029,.086,.023)],WALNUT)
		profile([Vector4(-.38,.063,.09,.022),Vector4(-.344,.05,.09,.025),
			Vector4(-.291,.045,.09,.027),Vector4(-.228,.048,.09,.026),
			Vector4(-.197,.053,.09,.022)],MAPLE)
		profile([Vector4(-.362,.098,.124,.018),Vector4(-.344,.098,.132,.021),
			Vector4(-.263,.098,.134,.022),Vector4(-.22,.098,.125,.02)],WALNUT)
		chassis(parent,true)
		shell(Vector3(0,.029,.253),Vector3(.049,.12,.014),.006,INK)
		shell(Vector3(0,.066,-.074),Vector3(.047,.061,.263),.009,INK)
		cap(Vector3(0,.095,-.067),.023,.245,BLUED)
		box(Vector3(0,.092,-.179),Vector3(.051,.074,.044),BLUED)
		bar(Vector3(0,.132,-.184),Vector3(0,.143,-.099),.028,.008,INK)
		box(Vector3(0,.144,-.102),Vector3(.036,.012,.018),BLACK)
		for point in [Vector2(.052,.036),Vector2(.082,.036),Vector2(.063,-.01),
				Vector2(.053,-.073),Vector2(.071,-.138),Vector2(.064,-.173)]:pin(point.x,point.y,.027)
		for side in [-1.,1.]:
			shell(Vector3(side*.024,.056,-.109),Vector3(.003,.016,.046),.006,BLUED)
			box(Vector3(side*.024,.086,-.05),Vector3(.003,.01,.192),BLACK)
		bar(Vector3(.027,.066,.008),Vector3(.027,.092,-.111),.004,.012,BLUED)
		box(Vector3(.03,.093,-.111),Vector3(.011,.009,.018),EDGE)
		cap(Vector3(0,.092,-.394),.013,.413,BLUED)
		cap(Vector3(0,.113,-.382),.015,.073,INK)
		bar(Vector3(0,.116,-.405),Vector3(0,.085,-.445),.026,.024,INK)
		cap(Vector3(0,.096,-.429),.021,.032,INK)
		for j in 5:cap(Vector3(0,.113,-.367-j*.008),.017,.003,EDGE)
		for z in [-.366,-.21]:box(Vector3(0,.088,z),Vector3(.051,.076,.011),INK)
		for j in 3:box(Vector3(0,.092,-.337+j*.046),Vector3(.044,.014,.012),BAKELITE)
		cap(Vector3(0,.092,-.54),.019,.03,INK)
		bar(Vector3(0,.146,-.535),Vector3(0,.086,-.554),.014,.024,INK)
		box(Vector3(0,.144,-.534),Vector3(.004,.021,.006),INK)
		for side in [-1.,1.]:
			bar(Vector3(.008*side,.134,-.535),Vector3(.015*side,.155,-.535),.005,.012,BLUED)
		muzzle_ring(2,.016,AZURE)
		chassis(parent)
		box(Vector3(.034,.095,-.046),Vector3(.029,.012,.017),EDGE)
		box(Vector3(.048,.095,-.046),Vector3(.012,.016,.022),INK)

	func optic():
		var y:=.186
		cap(Vector3(0,y,-.098),.019,.288,BLUED)
		for z in [-.043,-.159]:
			box(Vector3(0,.145,z),Vector3(.038,.062,.031),INK)
			cap(Vector3(0,y,z),.024,.024,INK)
			pin(.17,z,.025)
		for i in 9:
			cap(Vector3(0,y,-.204-i*.006),.02+i*.002,.007,INK)
		cap(Vector3(0,y,-.28),.037,.06,INK)
		cap(Vector3(0,y,-.302),.038,.007,EDGE)
		cap(Vector3(0,y,-.311),.032,.003,Color("213740"))
		cap(Vector3(0,y,-.313),.027,.003,Color("395f72"))
		cap(Vector3(-.011,y+.012,-.315),.008,.002,STEEL)
		cap(Vector3(0,y,.037),.027,.092,INK)
		cap(Vector3(0,y,.006),.028,.008,VIOLET)
		cap(Vector3(0,y,.074),.029,.023,BLACK)
		cap(Vector3(0,y,.086),.023,.002,Color("193c52"))
		cap(Vector3(0,y,.088),.017,.003,Color("36778a"))
		cap(Vector3(.007,y+.006,.09),.006,.002,STEEL)
		for i in 9:cap(Vector3(0,y,.02+i*.005),.029,.002,BLUED)
		var hub:=Vector3(0,y,-.097)
		for axis in [Vector3.UP,Vector3.RIGHT,Vector3.LEFT]:
			tube(hub,hub+axis*.034,.015,BLUED,16)
			tube(hub+axis*.026,hub+axis*.036,.018,BLACK,16)
			tube(hub+axis*.033,hub+axis*.035,.019,EDGE,16)

	func marksman(parent:Node3D):
		handle(BLACK)
		profile([Vector4(.043,.038,.102,.024),Vector4(.099,.018,.097,.021),
			Vector4(.157,-.004,.094,.024),Vector4(.235,-.028,.091,.025)],BLUED)
		shell(Vector3(0,.034,.248),Vector3(.056,.134,.031),.012,RUBBER)
		shell(Vector3(0,.099,.154),Vector3(.057,.026,.145),.011,INK)
		for i in 8:box(Vector3(0,-.017+.015*i,.264),Vector3(.049,.005,.004),INK)
		pin(.077,.093,.024,.008)
		pin(.077,.209,.026,.008)
		box(Vector3(0,.065,-.202),Vector3(.052,.051,.532),BLUED)
		shell(Vector3(0,.056,-.1),Vector3(.058,.059,.094),.011,INK)
		cap(Vector3(0,.098,-.061),.026,.275,INK)
		shell(Vector3(0,.124,-.095),Vector3(.044,.017,.198),.006,INK)
		for i in 13:box(Vector3(0,.133,-.003-i*.015),Vector3(.049,.005,.009),EDGE)
		cap(Vector3(0,.098,-.294),.021,.238,INK)
		cap(Vector3(0,.098,-.617),.015,.504,BLUED)
		for side in [-1.,1.]:
			for i in 10:
				shell(Vector3(side*.026,.069,-.165-i*.03),Vector3(.003,.015,.023),.006,INK)
			# Folded supports with pinned pivots and rubber shoes.
			var a:=Vector3(side*.018,.047,-.444)
			var b:=Vector3(side*.035,.023,-.652)
			var link:=a.lerp(b,.6)
			tube(a,link,.013,INK)
			tube(link,b,.009,EDGE)
			tube(link,link.lerp(b,.18),.014,BLUED)
			tube(b,b+Vector3.FORWARD*.027,.016,RUBBER)
		pin(.047,-.444,.035,.014)
		for z in [-.437,-.47,-.761]:cap(Vector3(0,.098,z),.019,.012,INK)
		for i in 6:cap(Vector3(0,.098,-.772-.011*i),.021,.009,INK)
		muzzle_ring(3,.022,VIOLET)
		var first:=v.size()
		optic()
		for i in range(first,v.size()):v[i].z-=.026
		chassis(parent)
		cap(Vector3(0,.098,.038),.028,.064,EDGE)
		bar(Vector3(.012,.097,.009),Vector3(.064,.072,.037),.011,.011,EDGE)
		tube(Vector3(.059,.074,.033),Vector3(.068,.068,.04),.015,INK,16)

	func knife(parent:Node3D):
		tube(Vector3.DOWN*.076,Vector3.UP*.075,.018,BLACK,18)
		for i in 12:
			var angle:=Basis(Vector3.RIGHT,.19)
			var p:=Vector3.UP*(-.064+i*.011)
			tube(p-angle.y*.0048,p+angle.y*.0048,.02,RUBBER if i%2 else INK,16)
		tube(Vector3.DOWN*.083,Vector3.DOWN*.068,.021,BLUED,16)
		tube(Vector3.DOWN*.074,Vector3.DOWN*.068,.0215,GOLD,16)
		shell(Vector3(0,.071,0),Vector3(.035,.016,.09),.006,BLUED)
		bar(Vector3(0,.07,-.041),Vector3(0,.081,-.055),.028,.011,RUBBER)
		tube(Vector3.UP*.078,Vector3.UP*.088,.022,INK,16)
		tube(Vector3.UP*.082,Vector3.UP*.087,.023,GOLD,16)
		part(parent)
		# A blunt, rounded trainer. Double bevels reflect the sky during a cut.
		var last:=[]
		for row in [Vector3(.086,-.022,.018),Vector3(.118,-.024,.018),
				Vector3(.212,-.023,.018),Vector3(.236,-.019,.017),
				Vector3(.26,-.011,.012),Vector3(.279,.001,.01),Vector3(TIPS[4].y,.004,.008)]:
			var y:float=row.x
			var a:float=row.y
			var b:float=row.z
			var w:=.0045 if y<.237 else lerpf(.0045,.0015,(y-.237)/.045)
			var hoop:=[Vector3(w*.26,y,a),Vector3(w,y,lerpf(a,b,.31)),
				Vector3(w,y,lerpf(a,b,.83)),Vector3(w*.6,y,b),
				Vector3(-w*.6,y,b),Vector3(-w,y,lerpf(a,b,.83)),
				Vector3(-w,y,lerpf(a,b,.31)),Vector3(-w*.26,y,a)]
			if not last.is_empty():
				for i in 8:
					var j:=(i+1)%8
					var tint:Color=[BRIGHT,STEEL,EDGE,BRIGHT,EDGE,STEEL,BRIGHT,CREAM][i]
					quad(last[i],hoop[i],hoop[j],last[j],tint)
			last=hoop
		quad(last[0],last[7],last[4],last[3],STEEL)
		for side in [-1.,1.]:
			shell(Vector3(side*.0046,.169,.005),Vector3(.0006,.091,.006),.003,BLUED)
		pin(.103,.002,.005,.004)
		chassis(parent,false,true)

	func pod(slot:int):
		if slot==1:
			shell(Vector3(0,.023,0),Vector3(.031,.063,.039),.004,RUBBER)
			shell(Vector3(0,-.01,0),Vector3(.042,.014,.052),.004,BLACK)
			box(Vector3(0,-.015,0),Vector3(.043,.004,.042),ORANGE)
			return
		if slot==3:
			shell(Vector3(0,-.041,0),Vector3(.046,.098,.081),.006,TYRE)
			for i in 3:box(Vector3(0,-.043,.02-i*.02),Vector3(.049,.077,.009),BLUED)
			box(Vector3(0,-.091,0),Vector3(.051,.009,.082),INK)
			box(Vector3(0,-.084,0),Vector3(.05,.004,.078),VIOLET)
			return
		# Curved paint magazine. Its three embossed ribs follow the arc.
		var origin:=Vector3(0,0,-.227)
		for i in 14:
			var arc:=Basis(Vector3.RIGHT,.063*(i+.5))
			var p:=origin+arc.z*.227
			box(p,Vector3(.035,.0175,.076),INK,arc)
			for j in range(-1,2):box(p+arc.z*.02*j,Vector3(.038,.016,.007),BLUED,arc)
		var end:=Basis(Vector3.RIGHT,.882)
		box(origin+end.z*.227,Vector3(.041,.012,.081),BLUED,end)
		box(origin+end.z*.227+end.y*.009,Vector3(.039,.005,.073),AZURE,end)

func setup(game):
	world=game
	var mesh:=Builder.new()
	for slot in range(1,5):
		var model:=Node3D.new()
		add_child(model)
		_models.append(model)
		model.hide()
		match slot:
			1:mesh.pistol(model)
			2:mesh.carbine(model)
			3:mesh.marksman(model)
			4:mesh.knife(model)
		if slot!=4:
			_moving.append(mesh.chassis(model))
			mesh.pod(slot)
			_pods.append(mesh.chassis(model,false,false,PODS[slot]))
			_moving[slot].name="Slide"
			_pods[slot].name="Magazine"
			_pods[slot].rotation.x=-.16 if slot==1 else 0.
	world.hero.visibility_changed.connect(_sync)
	_sync()

# Share mesh resources but never inherit the current recoil, hand pose
# or magazine travel into the inspection viewport.
func inspect_model(i:int)->Node3D:
	if i<=0 or i>=_models.size():return null
	var copy:=_models[i].duplicate(0) as Node3D
	copy.transform=Transform3D.IDENTITY
	copy.show()
	if i<4:
		copy.get_node("Slide").transform=Transform3D.IDENTITY
		copy.get_node("Magazine").transform=Transform3D(Basis(Vector3.RIGHT,-.16 if i==1 else 0.),PODS[i])
	return copy

func _sync():
	visible=_active!=0 and world.hero.visible

func muzzle()->Vector3:
	if _active==0:return world.hero.global_position+Vector3.UP*1.4
	return _models[_active].to_global(TIPS[_active])

func pose(slot:int,dir:Vector3,aim:float,kick:float,reload_amount:float,swing:float):
	if slot<0 or slot>=_models.size():slot=0
	if _active!=slot:
		if _active:_models[_active].hide()
		_active=slot
		if slot:_models[slot].show()
		_sync()
	if slot==0:return
	var hero=world.hero
	var local:Vector3=hero.global_basis.inverse()*dir
	local=local.normalized() if local.is_finite() and local.length_squared()>.00001 else Vector3.FORWARD
	var upper:Vector3=hero.rig.get_bone_pose(1).origin+Vector3.UP*.44
	if slot==4:
		_sweep(upper,local,clampf(swing,0.,1.))
		return
	var load_phase:=clampf(reload_amount,0.,1.)
	var fold:=smoothstep(0.,.25,load_phase)*(1.-smoothstep(.78,1.,load_phase))
	var ready:=smoothstep(0.,1.,aim)*(1.-fold)
	var recoil:=clampf(kick,0.,1.)*(1.-fold)
	var pistol:=slot==1
	var moving:=smoothstep(.1,4.,absf(world.speed))
	var sway:float=.005*sin(world.clock*1.91)+moving*.026*sin(world.gait)
	var yaw:=clampf(atan2(-local.x,-local.z),-.88,.88)
	var pitch:=asin(clampf(local.y,-1.,1.))
	var base:=Basis(Vector3.UP,yaw*ready)*Basis(Vector3.RIGHT,clampf(pitch,-1.15,1.18)*ready)
	var tip:=base*Basis(Vector3.UP,.17*fold-.32*(1.-ready)*(1.-fold))*Basis(Vector3.RIGHT,(-.57 if pistol else -.31)*(1.-ready)+fold*(.82 if pistol else .63)+recoil*(.165 if pistol else .092))*Basis(Vector3.BACK,-fold*.53)
	var reach:=Vector3(.06,.056,-.514) if pistol else Vector3(.088,.018 if slot==2 else -.013,-.306)
	var low:=Vector3(.17,-.256,-.314) if pistol else Vector3(.154,-.152,-.193)
	var at:=upper+low.lerp(base*reach,ready)
	at+=Vector3(.24*absf(pitch)*ready*.30,sway*(1.-ready*.84),0.)
	# Draw the long props closer for steep overhead targets, keeping
	# the support wrist inside the two-link reach.
	if not pistol:at+=base.z*.022*smoothstep(.52,1.13,pitch)*ready
	at+=tip.z*recoil*(.046 if slot==3 else .028)
	at+=Vector3(-.041,.095,-.016)*fold
	var prop:=Transform3D(tip,at)
	_models[slot].global_transform=hero.global_transform*prop
	# The pod is pulled out of its socket, tipped toward the support
	# palm, then pressed home. The other hand never releases its grip.
	var pull:=smoothstep(.25,.49,load_phase)*(1.-smoothstep(.54,.78,load_phase))
	var hand:=smoothstep(.07,.27,load_phase)*(1.-smoothstep(.76,.96,load_phase))
	var cartridge:Node3D=_pods[slot]
	cartridge.position=PODS[slot]+Vector3(-.05,-.145,.014)*pull
	cartridge.rotation.x=pull*.44-(.16 if pistol else 0.)
	_moving[slot].position.z=.021*recoil
	var front:Vector3=SUPPORT[slot]
	var handover:Vector3=Vector3(0,-.009,0) if pistol else (Vector3(0,-.103,-.027) if slot==2 else Vector3(0,-.066,0))
	var support:=front.lerp(cartridge.transform*handover,hand)
	support.x-=.067*sin(hand*PI)
	support.y-=.047*sin(hand*PI)
	hero.hold_prop(local,yaw*ready-.34+.2*fold,-.18+.076*fold+.045*recoil+.04*ready,ready)
	hero.prop_hand(1.,prop*Transform3D(Basis(Vector3.RIGHT,-.16)*Basis(Vector3.BACK,-PI*.5),Vector3.ZERO))
	var palm:=Basis(Vector3.RIGHT,cartridge.rotation.x)*Basis(Vector3.BACK,PI*.5)
	if not pistol:
		var cradle:=Basis(Vector3.BACK,2.91)*Basis(Vector3.UP,PI*.5)
		palm=cradle.slerp(palm,hand)
	hero.prop_hand(-1.,prop*Transform3D(palm,support))

func _sweep(upper:Vector3,local:Vector3,t:float):
	var wind:=smoothstep(.0,.25,t)
	var slash:=smoothstep(.25,.71,t)
	var settle:=smoothstep(.71,1.,t)
	var cross:=sin(slash*PI)
	var arc:=wind-settle
	var at:=Vector3(.286,-.365,-.208)
	var start:=Vector3(.397,.012,-.147)
	var finish:=Vector3(-.163,-.24,-.288)
	var hand:=at.lerp(start.lerp(finish,slash),arc)
	hand+=Vector3(0,.114,-.36)*cross
	var yaw:=lerpf(-1.55,1.45,slash)*arc
	var pitch:=-.76+arc*lerpf(.86,-1.52,slash)+cross*(local.y*.85-.51)
	var roll:=-.41*(1.-cross)+.12*cross
	var axis:=Basis(Vector3.UP,yaw)*Basis(Vector3.RIGHT,pitch)*Basis(Vector3.BACK,roll)
	var prop:=Transform3D(axis,upper+hand)
	_models[4].global_transform=world.hero.global_transform*prop
	world.hero.hold_prop(local,lerpf(-.44,.48,slash)*arc,-.079-.197*cross,.54)
	world.hero.prop_hand(1.,prop*Transform3D(Basis(Vector3.UP,1.45*cross)*Basis(Vector3.BACK,-PI*.5),Vector3.ZERO))
	var wrist:=upper+Vector3(-.21-.13*arc,-.245+.101*arc,-.305+.163*slash*arc)
	world.hero.prop_hand(-1.,Transform3D(Basis.IDENTITY,wrist),true)
