extends RefCounted
## Small, screen-space instruments. All can be removed with the HUD toggle.
const Keys=preload("res://ui/bindings.gd")
const CN=preload("res://ui/han.ttf")
const NUM=preload("res://ui/barlowcondensed.ttf")
const PAPER=Color("fffaf0")
const MINT=Color("85edd5")
const GOLD=Color("ffce80")
const INK=Color("09191fd1")
const NORTH=Vector3(.257,0,.9664)
const CARDINAL=["N","NE","E","SE","S","SW","W","NW"]

func _arrow(c,at:Vector2,angle:float,ink:Color):
	var points:=PackedVector2Array()
	for p in [Vector2(0,-11),Vector2(9,10),Vector2(0,6),Vector2(-9,10)]:
		points.append(at+p.rotated(angle))
	c.draw_colored_polygon(points,ink)

func edge(c):
	var g=c.game
	var eye:Vector3=g.cam.position if g.flight.active else g.avatar.position
	var force:float=g.boundary.strength(eye)
	if force<=.002:return
	var a:=smoothstep(.002,.23,force)
	var ink:=Color(GOLD,a)
	var back:Vector3=g.boundary.inward(eye)
	var aim:float=g.flight.yaw if g.flight.active else g.yaw
	var angle:=angle_difference(atan2(-back.x,-back.z),aim)
	var pos:=Vector2(c.size.x*.5,151. if g.flight.active else 86.)
	var words:="风向变了，顺着箭头回校"
	if angle>-1.05 and angle<1.05:words="朝这个方向就能回到校园"
	elif force>.56:words="归航风正在引导你回校"
	c.box(pos-Vector2(166,26),Vector2(332,52),Color(INK,.81*a),26)
	c.draw_arc(pos+Vector2(-136,0),17,0,TAU,48,Color(GOLD,.38*a),1.3,true)
	_arrow(c,pos+Vector2(-136,0),angle,ink)
	c.txt(pos+Vector2(14,8),words,CN,21,ink,1,false)
	# Wind lines stream in from the edges without covering the centre.
	for side in [-1.,1.]:
		for i in 4:
			var t:=fposmod(c.stamp*.64+i*.234,1.)
			var start:=Vector2(c.size.x*(.5+side*.5)-side*(10.+t*78.),c.size.y*(.38+.071*i))
			var end:Vector2=start-Vector2(32.+42.*force,13.+float(i)*3.)*side
			c.draw_line(start,end,Color(PAPER,.47*force*sin(t*PI)),1.6,true)

func compass(c,az:float):
	var center:=Vector2(c.size.x*.5,70.)
	c.box(center-Vector2(244,28),Vector2(488,58),Color("09191fa8"),15)
	for i in range(floori(az/5.)-10, floori(az/5.)+11):
		var d:=float(i)*5.-az
		var alpha:=1.-smoothstep(33.,47.,absf(d))
		alpha*=smoothstep(7.,11.,absf(d))
		if alpha<.005:continue
		var x:=center.x+4.95*d
		var major:=i%3==0
		var col:=Color(PAPER,alpha*(.9 if major else .55))
		c.draw_line(Vector2(x,55.),Vector2(x,65. if major else 61.),col,1.5,true)
		if major:
			var value:=posmod(i*5,360)
			var label:String=str(value) if value%45!=0 else CARDINAL[value/45]
			c.txt(Vector2(x,87.),label,NUM,19,col,1,false)
	c.txt(center+Vector2(0,10),"%03d°"%posmod(roundi(az),360),NUM,29,GOLD,1,false)
	c.draw_colored_polygon(PackedVector2Array([center+Vector2(-5,-23),center+Vector2(5,-23),center+Vector2(0,-17)]),GOLD)

func draw(c):
	var g=c.game
	var f=g.flight
	var w:float=c.size.x
	var h:float=c.size.y
	var center:Vector2=c.size*.5
	var locked:bool=f.anchor.is_finite()
	var az:=fposmod(rad_to_deg(atan2(NORTH.x,NORTH.z)+PI-f.yaw),360.)
	compass(c,az)
	var place:String=c.zones[c.zone][2] if c.zone>=0 else "中心校区"
	var pos:=Vector2(63,42)
	var label_size:=CN.get_string_size(place,0,-1,23).x
	c.box(pos,Vector2(164+label_size,57),INK,14)
	var bird:=pos+Vector2(35,29)
	for k in [-1.,1.]:
		c.draw_polyline(PackedVector2Array([bird+Vector2(0,7),bird+Vector2(k*10,-6),bird+Vector2(k*21,-10)]),MINT,3.,true)
		c.draw_line(bird+Vector2(k*5,9),bird+Vector2(k*14,1),MINT,2.,true)
	c.txt(pos+Vector2(70,37),"御风",CN,23,MINT,0,false)
	c.draw_line(pos+Vector2(128,18),pos+Vector2(128,39),Color(PAPER,.42),1.2)
	c.txt(pos+Vector2(145,37),place,CN,23,PAPER,0,false)
	var climate=g.climate
	var minutes:=floori(climate.hour*60.)%1440
	c.box(Vector2(w-274,42),Vector2(211,57),INK,14)
	c.txt(Vector2(w-249,79),["春","夏","秋","冬"][climate.season]+"  ·  "+["晴","雨","雪"][climate.weather],CN,22,PAPER,0,false)
	c.txt(Vector2(w-85,81),"%02d:%02d"%[minutes/60,minutes%60],NUM,31,GOLD,2,false)
	var tint:=GOLD if locked else MINT
	for k in [0.,PI*.5,PI,PI*1.5]:
		c.draw_arc(center,14.,k+.32,k+1.26,12,Color("0b202394"),4.,true)
		c.draw_arc(center,14.,k+.32,k+1.26,12,Color(tint,.93),1.8,true)
	c.draw_circle(center,2.,PAPER)
	if f.lens_time>0.:
		var opacity:=smoothstep(0.,.32,f.lens_time)
		var pivot:=Vector2(w-128,h*.48)
		c.box(pivot-Vector2(68,22),Vector2(136,44),Color(INK,.79*opacity),13)
		c.txt(pivot+Vector2(0,8),"视角   %d°"%roundi(f.fov),CN,20,Color(PAPER,opacity),1,false)

	# Readouts sit low, clear of the sky and the reticle.
	var left:=Vector2(64,h-117)
	c.box(left,Vector2(370,76),INK,15)
	for entry in [[22,"离地","%.1f"%f.height,"m"],[188,"速度","%.1f"%f.ground_speed,"m/s"]]:
		var x:float=entry[0]
		c.txt(left+Vector2(x,45),entry[1],CN,19,MINT,0,false)
		c.txt(left+Vector2(x+114,50),entry[2],NUM,35,PAPER,2,false)
		c.txt(left+Vector2(x+120,49),entry[3],NUM,21,PAPER,0,false)
	var home:Vector3=g.avatar.position-g.cam.position
	var horizontal:=Vector2(home.x,home.z).length()
	var bearing:=angle_difference(atan2(-home.x,-home.z),f.yaw)
	var right:=Vector2(w-380,h-117)
	c.box(right,Vector2(317,76),INK,15)
	var state:="环绕 %d m"%roundi(f.anchor.distance_to(g.cam.position)) if locked else ("巡航" if f.cruising else "自由飞行")
	c.txt(right+Vector2(65,46),state,CN,18 if locked else 21,tint,1,false)
	c.draw_line(right+Vector2(130,23),right+Vector2(130,53),Color(PAPER,.44),1.)
	if horizontal>1.:_arrow(c,right+Vector2(159,38),bearing,GOLD)
	else:c.draw_circle(right+Vector2(159,38),6,GOLD)
	c.txt(right+Vector2(182,45),"起点",CN,18,PAPER,0,false)
	c.txt(right+Vector2(295,48),"%d m"%roundi(horizontal),NUM,26,PAPER,2,false)
	var hint:=""
	if not g.headless_test and Input.mouse_mode==Input.MOUSE_MODE_VISIBLE:hint="单击画面继续飞行"
	elif g.message_time>0.:hint=g.message
	elif g.cam.position.y>=f.CEILING-.25:hint="已到最高飞行高度"
	elif locked:hint="左右环绕    前后推拉    右键解除锁定"
	elif f.help_time>0.:
		hint="%s%s%s%s  平飞    %s / %s  升降    %s  加速    Ctrl  慢飞    %s  悬停"%[Keys.label("forward"),Keys.label("left"),Keys.label("backward"),Keys.label("right"),Keys.label("interact"),Keys.label("descend"),Keys.label("run"),Keys.label("brake")]
		c.txt(Vector2(center.x,h-110),"右键锁定     中键巡航     滚轮变焦     "+Keys.label("alternate")+" 回正     "+Keys.label("map")+" 移位     "+Keys.label("hud")+" 净屏     "+Keys.label("photo")+" 摄影     "+Keys.label("flight")+" 返回",CN,19,PAPER,1)
	else:hint="左键  提示    /    %s  摄影    /    %s  返回"%[Keys.label("photo"),Keys.label("flight")]
	var span:=CN.get_string_size(hint,0,-1,20).x+44.
	c.box(Vector2(center.x-span*.5,h-90),Vector2(span,48),Color("09191fbb"),20)
	c.txt(Vector2(center.x,h-59),hint,CN,20,PAPER,1,false)
	edge(c)
