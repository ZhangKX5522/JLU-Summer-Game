extends CanvasLayer
## Presentation only. The equipment controller owns input, unlocks and time.
const CN=preload("res://ui/han.ttf")
const NUM=preload("res://ui/barlowcondensed.ttf")
const INK=Color("0c1d25")
const EDGE=Color("07141d")
const GLASS=Color("081a22eb")
const PAPER=Color("fff9eb")
const DIM=Color("b2c8c8")
const MINT=Color("7ce6cc")
const GOLD=Color("ffcb75")
const WARN=Color("ff9b83")
const SHELL=Color("eff5eb")
const STEEL=Color("66818c")
const TRIM=Color("283d4b")
const TINT=[MINT,Color("ff793e"),Color("31c5e5"),Color("b18afa"),Color("ffd454")]
const RADIUS=344.
const HUB=143.
const DEAD=68.
var w
var mask:=ColorRect.new()
var optical:=ShaderMaterial.new()
var face:=Control.new()
var style:=StyleBoxFlat.new()
var _painted:Array=[]
var _objective:=""

func _ready():
	layer=5
	# Draw the dark outer field behind the scale, counters and objective.
	# The scene camera is responsible for magnification.
	optical.shader=Shader.new()
	optical.shader.code="""
shader_type canvas_item;
render_mode unshaded;
uniform vec2 screen_size = vec2(1920.0, 1080.0);
uniform float radius = 432.0;
void fragment() {
	float r = length((UV - vec2(.5)) * screen_size) / radius;
	float vignette = .27 * smoothstep(.75, 1.0, r);
	float edge = smoothstep(.997, 1.001, r);
	COLOR = vec4(.012, .025, .032, mix(vignette, .87, edge));
}
"""
	mask.material=optical
	mask.mouse_filter=Control.MOUSE_FILTER_IGNORE
	add_child(mask)
	mask.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(face)
	face.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	face.mouse_filter=Control.MOUSE_FILTER_IGNORE
	face.draw.connect(_draw)
	face.resized.connect(_resize)
	_resize()
	refresh()

func _radius()->float:
	return minf(face.size.x,face.size.y)*.395

func _resize():
	optical.set_shader_parameter("screen_size",face.size)
	optical.set_shader_parameter("radius",_radius())
	face.queue_redraw()

func refresh():
	visible=w!=null and w.overlay()
	if not visible:
		mask.hide()
		_painted.clear()
		return
	mask.visible=not w.wheel and w.slot==3 and w.aim>.86 and w.reload_amount==0.
	# Retain the canvas commands while a sector or scope reading is
	# unchanged. Inventory arrays are mutated in place by the controller.
	var state:Array
	if w.wheel:
		state=[true,w.cursor,w.slot,w.s.d.cash,w.wheel_label(),w.d.mag.duplicate(),
			w.d.reserve.duplicate(),w.d.owned.duplicate()]
	else:
		_objective=w.mission_text()
		state=[false,w.slot,w.d.mag[w.slot],w.d.reserve[w.slot],w.aim,w.kick,w.hit,w.reload_amount,
			w.ready_hint,_objective,w.reload_label(),w.wheel_label()]
		if mask.visible:state.append_array([w.scope_power(),roundi(w.range_m),w.range_m<0.])
	if state==_painted:return
	_painted=state
	face.queue_redraw()

func _scale()->float:
	return minf(1.,minf(face.size.x/1440.,face.size.y/1040.)) if face.size.x>0. else 1.

func pick(offset:Vector2)->int:
	if offset.length_squared()<pow(DEAD*_scale(),2):return 0
	if absf(offset.x)>absf(offset.y):return 2 if offset.x>0. else 4
	return 3 if offset.y>0. else 1

func _box(x:float,y:float,b:float,h:float,paint:Color,r:=5):
	style.bg_color=paint
	style.set_corner_radius_all(r)
	face.draw_style_box(style,Rect2(x,y,b,h))

func _text(x:float,y:float,label:String,size:int,paint:Color,font:Font=CN,align:=1,max_w:=0.):
	var width:=font.get_string_size(label,0,-1,size).x
	while max_w>0. and width>max_w and size>13:
		size-=1
		width=font.get_string_size(label,0,-1,size).x
	face.draw_string(font,Vector2(x-width*align*.5,y),label,0,-1,size,paint)

func _line(a:Vector2,b:Vector2,paint:Color,width:=2.):
	face.draw_line(a,b,paint,width,true)

func _circle(x:float,y:float,r:float,paint:Color):
	face.draw_circle(Vector2(x,y),r,paint,true,-1.,true)

func _poly(coords:Array,paint:Color,border:=3.):
	var points:=PackedVector2Array()
	for i in range(0,coords.size(),2):points.append(Vector2(coords[i],coords[i+1]))
	face.draw_colored_polygon(points,paint)
	points.append(points[0])
	face.draw_polyline(points,EDGE if border>0. else paint,maxf(.8,border),true)

# A common profile and fixed local coordinates allow the same illustrations
# to read both on the selector and at half-size next to the magazine.
func _icon(id:int,pos:Vector2,k:float):
	var origin:=face.size*.5
	face.draw_set_transform(origin+pos*_scale(),-.29 if id==4 else 0.,Vector2.ONE*k*_scale())
	var dye:Color=TINT[id]
	match id:
		0:
			# Open padded glove.
			for j in 4:
				var y:float=[-31.,-44.,-48.,-39.][j]
				var x:=-28.+j*14.
				_box(x-2,y-2,17,52,EDGE,8)
				_box(x,y,13,49,SHELL,6)
				_box(x+2,y+9,9,4,STEEL,2)
			_poly([-28,-11,26,-11,26,5,40,-8,49,-6,50,3,22,33,-17,33,-28,13],SHELL)
			_box(-26,-15,50,11,SHELL)
			_box(-17,-6,33,24,TRIM,6)
			_box(-11,3,20,5,MINT,2)
			_box(-23,26,48,19,EDGE)
			_box(-20,29,42,13,MINT,3)
		1:
			# Orange field marker with an ivory slide and textured grip.
			_poly([-45,0,4,0,-3,25,-47,25],STEEL)
			_poly([-37,5,-3,5,-9,19,-39,19],EDGE,0.)
			_poly([-30,2,-23,2,-27,10,-24,16,-32,12],STEEL,0.)
			_poly([-61,-9,-28,1,-45,54,-78,45],TRIM)
			_poly([-56,3,-38,6,-50,43,-70,38],Color("71818a"),0.)
			for j in 5:_line(Vector2(-55-j*1.5,11+j*5),Vector2(-43-j*1.5,14+j*5),TRIM,2.5)
			_poly([-77,39,-42,47,-44,55,-81,47],dye)
			_box(-67,-47,18,10,EDGE,2)
			_box(48,-46,10,12,EDGE,3)
			_poly([-71,-33,-58,-39,61,-39,68,-20,68,-4,-15,8,-62,4,-77,-9],SHELL)
			_poly([-73,-32,-57,-40,58,-40,62,-33,62,-17,-73,-17],dye,0.)
			_line(Vector2(-54,-35),Vector2(54,-35),Color("ffc486"),3.)
			for j in 4:_line(Vector2(-45+j*7,-32),Vector2(-51+j*7,-19),TRIM,3.5)
			_box(-9,-30,32,11,TRIM,2)
			_box(8,-29,12,6,STEEL,2)
			_box(17,-5,32,9,STEEL,2)
			_box(62,-35,19,21,EDGE,2)
			_box(67,-35,11,21,dye,2)
			_circle(-41,-7,5.,TRIM)
			_line(Vector2(-22,-8),Vector2(-2,-8),TRIM,4.)
		2:
			# Warm laminated stock, curved magazine, blue game livery.
			var walnut:=Color("bb612d")
			var grain:=Color("e89954")
			_poly([-109,-17,-92,-16,-73,-12,-53,-13,-47,-2,-80,12,-106,25],walnut)
			_poly([-107,13,-76,1,-62,-6,-78,6,-107,24],Color("80402a"),0.)
			_line(Vector2(-103,-11),Vector2(-67,-9),grain,3.)
			_line(Vector2(-102,1),Vector2(-84,-3),grain,2.)
			_box(-110,-18,6,43,TRIM,2)
			_poly([-44,0,-26,2,-40,34,-53,28],walnut)
			_box(-37,2,29,17,EDGE,6)
			_box(-30,6,19,9,STEEL,2)
			_poly([-9,0,11,-2,14,13,23,29,35,38,21,49,6,36,-4,19],TRIM)
			_poly([-3,5,5,5,9,18,16,31,23,39,19,41,10,32,1,19],STEEL,0.)
			_line(Vector2(17,43),Vector2(28,35),dye,4.)
			_box(29,-16,79,10,EDGE,2)
			_line(Vector2(59,-15),Vector2(100,-15),STEEL,2.5)
			_box(84,-31,6,20,TRIM,1)
			_line(Vector2(85,-30),Vector2(85,-15),STEEL,2.)
			_box(100,-18,12,14,dye,2)
			_poly([28,-25,59,-25,73,-16,58,-14,30,-15],TRIM)
			_poly([-56,-14,-45,-26,-33,-28,7,-28,21,-21,24,3,-53,5],TRIM)
			_box(-40,-23,49,6,STEEL,3)
			_box(-52,-13,66,10,dye,1)
			for j in 3:_line(Vector2(-41+j*8,-12),Vector2(-46+j*8,-4),TRIM,3.)
			_poly([16,-25,52,-25,57,-18,55,-4,26,2,13,1],walnut)
			_box(21,-21,29,6,grain,2)
			for j in 3:_line(Vector2(27+j*8,-11),Vector2(24+j*8,-5),TRIM,3.)
		3:
			# Long optic with contrasting violet and off-white furniture.
			_poly([-113,-11,-90,-17,-69,-15,-48,-7,-28,-7,-33,7,-66,9,-88,21,-111,23],SHELL)
			_box(-113,-16,7,41,TRIM,2)
			_box(-103,-21,42,11,dye,4)
			_poly([-97,5,-71,-2,-77,6,-97,15],TRIM,0.)
			_poly([-51,1,-28,1,-39,35,-52,30,-46,13],TRIM)
			_box(-38,5,30,17,EDGE,7)
			_box(-33,8,20,10,STEEL,4)
			_poly([-12,4,7,4,12,29,-9,29],TRIM)
			_box(37,-9,81,9,EDGE,1)
			_line(Vector2(24,-8),Vector2(101,-8),STEEL,2.5)
			_box(99,-12,20,15,dye,2)
			_poly([-55,-11,29,-11,58,-2,52,8,3,12,-55,8],dye)
			_box(7,1,41,6,SHELL,2)
			for j in 3:_line(Vector2(16+j*8,0),Vector2(12+j*8,8),TRIM,3.)
			_box(-55,-16,62,13,TRIM,2)
			_box(-34,-13,23,5,STEEL,2)
			_box(-42,-31,11,20,EDGE,1)
			_box(-7,-31,11,20,EDGE,1)
			_poly([-69,-43,-51,-43,-44,-39,-6,-39,8,-47,24,-47,24,-24,8,-24,-6,-29,-43,-29,-52,-24,-69,-24],TRIM)
			_box(-65,-42,7,17,dye,2)
			_box(14,-46,8,21,MINT,2)
			_box(-32,-47,16,12,EDGE,3)
			_line(Vector2(-45,-36),Vector2(0,-36),STEEL,2.)
			_line(Vector2(1,-38),Vector2(11,-43),STEEL,2.)
			_circle(-46,25,2.5,STEEL)
		4:
			# Soft practice blade, rounded nose and a protective guard.
			_poly([-21,-19,96,-19,108,-14,100,-5,69,13,42,18,-21,18],SHELL)
			_poly([-16,0,81,0,65,10,44,15,-16,15],Color("839eab"),0.)
			_line(Vector2(-16,-10),Vector2(53,-10),STEEL,4.)
			_line(Vector2(52,-10),Vector2(67,-13),STEEL,3.)
			_box(-105,-16,84,32,EDGE,10)
			_box(-101,-13,79,26,TRIM,9)
			_box(-104,-14,11,28,dye,4)
			for j in 5:_line(Vector2(-80+j*12,-12),Vector2(-89+j*12,12),STEEL,4.)
			_box(-35,-17,12,34,dye,1)
			_poly([-27,-27,-19,-32,-12,-28,-16,20,-6,26,-9,34,-25,31,-29,17],EDGE)
			_line(Vector2(-21,-24),Vector2(-22,23),dye,6.)
			_circle(-22,0,4.,SHELL)
	face.draw_set_transform(origin,0.,Vector2.ONE*_scale())

func _lock(at:Vector2,colour:Color):
	face.draw_arc(at+Vector2(0,-1),5.5,PI,TAU,12,colour,2.5,true)
	_box(at.x-8,at.y-1,16,12,colour,3)
	_circle(at.x,at.y+4,2.,INK)

func _sector(id:int):
	var angle:float=(id-2)*PI*.5
	var focus:bool=w.cursor==id
	var owned:bool=w.d.owned[id]
	var lo:=angle-PI*.25+.013
	var hi:=angle+PI*.25-.013
	var edge:=RADIUS+(8. if focus else 0.)
	var slice:=PackedVector2Array()
	for j in 41:slice.append(Vector2.from_angle(lerpf(lo,hi,j/40.))*edge)
	for j in 41:slice.append(Vector2.from_angle(lerpf(hi,lo,j/40.))*HUB)
	var color:=Color("20413f") if focus and owned else Color("443734") if focus else Color("102630f7")
	face.draw_colored_polygon(slice,color)
	slice.append(slice[0])
	face.draw_polyline(slice,Color("68847c") if focus else Color("43606a"),1.5,true)
	var rim:=GOLD if focus else MINT if id==w.slot else Color("526d73")
	face.draw_arc(Vector2.ZERO,edge-5.,lo+.016,hi-.016,64,rim,7. if focus else 3.,true)
	var direction:=Vector2.from_angle(angle)
	var center:=direction*(229. if id==3 else 238.)
	var key:=direction*(edge-3.)
	_circle(key.x,key.y,22.,EDGE)
	_circle(key.x,key.y,18.5,rim if focus else Color("344f5a"))
	_text(key.x,key.y+8.,str(id),23,INK if focus else PAPER,NUM)
	var k:=.72 if id==2 else .73 if id==4 else .87
	_icon(id,center+Vector2(0,-22),k)
	_text(center.x,center.y+50,w.NAMES[id],22,GOLD if focus else PAPER,CN,1,158.)
	if not owned:
		_lock(center+Vector2(-42,72),DIM)
		_text(center.x+11,center.y+81,"%d 币"%w.COST[id],19,DIM)
	elif id==4:
		_text(center.x,center.y+81,"近身",19,MINT)
	else:
		_text(center.x,center.y+82,"%02d  /  %02d"%[w.d.mag[id],w.d.reserve[id]],23,MINT if w.d.mag[id] else WARN,NUM)

func _wheel():
	face.draw_rect(Rect2(Vector2.ZERO,face.size),Color("04141e9c"))
	face.draw_set_transform(face.size*.5,0.,Vector2.ONE*_scale())
	_circle(0,7,RADIUS+27,Color("030e1440"))
	_circle(0,0,RADIUS+14,Color("06171fb5"))
	# A segmented scale makes sector boundaries legible against the scene.
	for j in 96:
		if j%24==0:continue
		var ray:=Vector2.from_angle(PI*j/48.)
		_line(ray*365.,ray*(374. if j%4==0 else 369.),Color("a3c7bf93"),1.7)
	for id in range(1,5):_sector(id)
	var i:int=w.cursor
	_circle(0,0,HUB-5.,EDGE)
	_circle(0,0,HUB-12.,Color("142d35"))
	face.draw_arc(Vector2.ZERO,HUB-9.,0.,TAU,120,GOLD if i==0 else Color("537178"),3.,true)
	if i:
		var angle:float=(i-2)*PI*.5
		face.draw_arc(Vector2.ZERO,HUB-9.,angle-.67,angle+.67,36,GOLD,6.,true)
		if not w.d.owned[i]:
			_lock(Vector2(-49,-81),GOLD)
			_text(10,-73,"未解锁",19,GOLD)
		else:
			_text(0,-72,"已装备" if i==w.slot else "松开装备",19,MINT)
		_text(0,-25,w.NAMES[i],32,PAPER,CN,1,233.)
		_text(0,12,w.INFO[i],20,DIM,CN,1,234.)
		if not w.d.owned[i]:
			_text(0,54,"市集购买  %d 币"%w.COST[i],21,GOLD)
			_text(0,86,"余额  %d 币"%w.s.d.cash,18,DIM)
		else:
			_box(-51,43,102,38,Color("304950"),9)
			_text(0,69,"0   空手",20,PAPER)
	else:
		_icon(0,Vector2(0,-45),.89)
		_text(0,39,w.NAMES[0],34,GOLD)
		_text(0,79,w.INFO[0],20,PAPER,CN,1,205.)
	_box(-127,-475,254,62,GLASS,23)
	_text(0,-433,"装备轮盘",31,PAPER)
	_line(Vector2(-104,-444),Vector2(-83,-444),MINT,4.)
	_line(Vector2(83,-444),Vector2(104,-444),GOLD,4.)
	var action:="确认" if w.d.owned[i] else "标记市集"
	var controls:="移动鼠标选择    /    左键检视    /    松开 %s %s    /    0 – 4 快切"%[w.wheel_label(),action]
	var width:=CN.get_string_size(controls,0,-1,22).x+65.
	_box(-width*.5,386,width,54,GLASS,18)
	_text(0,421,controls,22,PAPER)

func _reticle(id:int):
	var kick:float=clampf(w.kick,0.,1.)
	var aim:float=clampf(w.aim,0.,1.)
	var gap:=lerpf(15.,7.,aim)+kick*13.
	var empty:bool=id in [1,2,3] and w.d.mag[id]<=0
	var accent:=WARN if empty else PAPER
	if id in [1,2,3]:
		if w.reload_amount>0.:
			face.draw_arc(Vector2.ZERO,21.,0,TAU,48,GLASS,6.,true)
			face.draw_arc(Vector2.ZERO,21.,-PI*.5,-PI*.5+TAU*w.reload_amount,48,GOLD,3.,true)
		else:
			if id==3:gap+=6.
			for j in 4:
				var ray:=Vector2.from_angle(j*PI*.5)
				_line(ray*(gap-1.),ray*(gap+10.),GLASS,5.)
				_line(ray*gap,ray*(gap+9.),accent,2.)
				if id==3:
					var mark:=ray*(gap+14.)
					_circle(mark.x,mark.y,2.8,GLASS)
					_circle(mark.x,mark.y,1.45,accent)
		_circle(0,0,3.8,GLASS)
		_circle(0,0,2.2,accent)
	elif id==4 and kick>.01:
		face.draw_arc(Vector2.ZERO,24.,-.65-kick*PI,1.1-kick*PI,24,Color(GOLD,kick),3.,true)

func _scope():
	var radius:=_radius()
	face.draw_arc(Vector2.ZERO,radius+6.,0.,TAU,240,EDGE,13.,true)
	face.draw_arc(Vector2.ZERO,radius-3.,0.,TAU,240,Color("c3e6da88"),2.,true)
	for j in 4:
		var angle:=j*PI*.5
		var ray:=Vector2.from_angle(angle)
		var side:=ray.orthogonal()
		var end:=radius-7.
		face.draw_arc(Vector2.ZERO,radius+10.,angle-.16,angle+.16,28,Color("6ca99ea1"),3.,true)
		_line(ray*6.,ray*end,Color("fafce863"),3.5)
		_line(ray*6.,ray*end,Color("0d1218ef"),1.85)
		_line(ray*(end*.72),ray*end,EDGE,6.)
		for tick in range(1,13):
			var mark:=ray*radius*.053*tick
			var detail:=side*(11.5 if tick%4==0 else 6. if tick%2==0 else 3.5)
			_line(mark-detail,mark+detail,Color("f3fff961"),3.5)
			_line(mark-detail,mark+detail,EDGE,1.9)
	_circle(0,0,4.,INK)
	_circle(0,0,2.5,GOLD)
	# Range remains informational when tracking an out-of-reach subject.
	var reading:="--" if w.range_m<0. else str(roundi(w.range_m))
	var y:=radius*.78
	_box(-152,y-24,304,48,INK,16)
	_text(-110,y+9,"%dx"%w.scope_power(),28,MINT,NUM)
	_line(Vector2(-73,y-11),Vector2(-73,y+11),STEEL,1.5)
	_text(-17,y+9,reading+" m",26,PAPER,NUM)
	_line(Vector2(37,y-11),Vector2(37,y+11),STEEL,1.5)
	_text(92,y+7,"滚轮变倍",19,DIM)

func _feedback():
	if w.hit>0.:
		var hit:float=clampf(w.hit,0.,1.)
		var start:=12.+9.*(1.-hit)
		for j in 4:
			var ray:=Vector2.from_angle(j*PI*.5+PI*.25)
			_line(ray*(start-1.),ray*(start+14.),Color(EDGE,.86*hit),7.)
			_line(ray*start,ray*(start+12.),Color(GOLD,hit),4.)
			_circle(ray.x*start,ray.y*start,2.,Color(PAPER,hit))

func _mission(center:Vector2):
	var label:=_objective
	if label.is_empty():return
	face.draw_set_transform(Vector2(center.x,46))
	var width:=CN.get_string_size(label,0,-1,22).x+82.
	_box(-width*.5,0,width,51,GLASS,18)
	var q:=Vector2(31.-width*.5,26.)
	face.draw_polyline(PackedVector2Array([q+Vector2(0,-11),q+Vector2(11,0),q+Vector2(0,11),
		q-Vector2(11,0),q+Vector2(0,-11)]),GOLD,2.,true)
	_circle(q.x,q.y,3.6,GOLD)
	_text(15,34,label,22,PAPER)

func _counter(id:int,top:Vector2):
	var center:=face.size*.5
	if id==0:
		if w.ready_hint<=0.:return
		var opacity:float=w.ready_hint
		var tip:="按住 %s  打开装备轮盘"%w.wheel_label()
		var width:=CN.get_string_size(tip,0,-1,21).x+55.
		face.draw_set_transform(top-Vector2(width,0.))
		_box(0,0,width,50,Color(GLASS,.88*opacity),16)
		_text(width*.5,33,tip,21,Color(MINT,opacity))
		return
	var at:=top-Vector2(319.,0.)
	face.draw_set_transform(at)
	var ranged:=id<4
	var mag:int=w.d.mag[id]
	var cap:=maxi(1,w.CAPS[id])
	var reserve:int=w.d.reserve[id]
	var loading:bool=w.reload_amount>0.
	var accent:=GOLD if loading else WARN if ranged and mag==0 else MINT
	_box(0,0,319,133 if ranged else 106,GLASS,17)
	_box(14,13,102,80,Color("1c343f"),11)
	_icon(id,(at+Vector2(65,53)-center)/_scale(),.39 if id==3 else .43 if id!=1 else .5)
	face.draw_set_transform(at)
	_text(132,39,w.NAMES[id],22,PAPER,CN,0,165.)
	if ranged:
		_text(132,81,"%02d"%mag,44,accent,NUM,0)
		_text(191,81,"/  %02d"%reserve,28,DIM,NUM,0)
		if loading:
			_text(301,79,"装填",18,GOLD,CN,2)
		elif mag<cap and reserve>0:
			_box(257,53,44,34,Color("334852"),8)
			_text(279,77,w.reload_label(),19,PAPER,CN,1,36.)
		# A continuous fill during reload, separate tick marks per round
		# while firing. Empty rounds remain visible against bright skies.
		_box(15,101,289,6,Color("3c535a"),3)
		if loading:
			_box(15,101,289.*w.reload_amount,6,GOLD,3)
		else:
			var pitch:=289./cap
			for j in cap:
				_box(15.+pitch*j,101,pitch-1.8,6,accent if j<mag else Color("415d67"),1)
				if j:_line(Vector2(14.+pitch*j,101),Vector2(14.+pitch*j,107),INK,1.5)
		var hint:="右键瞄准   ·   左键发射"
		if loading:hint="装填中  %d%%"%roundi(w.reload_amount*100.)
		elif mag==0:hint="按 %s 装填"%w.reload_label() if reserve>0 else "弹药耗尽   ·   前往市集"
		_text(160,127,hint,16,accent if loading or mag==0 else DIM)
	else:
		_text(132,76,"左键挥击",20,accent,CN,0)

func _draw():
	if face.size.x<1. or not w:return
	if w.wheel:
		_wheel()
		return
	var center:=face.size*.5
	face.draw_set_transform(center)
	if mask.visible:_scope()
	else:_reticle(w.slot)
	_feedback()
	_mission(center)
	_counter(w.slot,Vector2(face.size.x-63.,163.))
