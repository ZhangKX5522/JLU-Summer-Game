extends "res://ui/navigation.gd"
## Summer at Qing Lake. The same unmodified game capture is the native splash
## and the first background texture. No world resources are loaded here.
const COVER=preload("res://ui/summer.png")
const INK=preload("res://ui/title.ttf")
const TEXT=preload("res://ui/han.ttf")
const SCRIPT=preload("res://ui/yellowtail.ttf")
const LATIN=preload("res://ui/barlowcondensed.ttf")
const WARM=Color("fff5df")
const GOLD=Color("ffce80")
const SOFT=Color("d5d8d0")
const DARK=Color("102329")
const JADE=Color("9bdfc5")
const RED=Color("ca4b32")
const LEFT=HORIZONTAL_ALIGNMENT_LEFT
const RIGHT=HORIZONTAL_ALIGNMENT_RIGHT
const CENTER=HORIZONTAL_ALIGNMENT_CENTER
const STAGES=["读取校园资源","铺设道路与楼宇","布置草木与街景","准备进入校园"]
var veil:GradientTexture2D
var lower:GradientTexture2D
var highlight:GradientTexture2D
var shade:=0.
var alpha:=1.
var destination:=""
var version:=ProjectSettings.get_setting("application/config/version","") as String

func _ready():
	super()
	veil=gradient([0.,.19,.42,.7,1.],["071619e9","122028c8","1e202a7c","271a1d0c","19202207"])
	lower=gradient([0.,.46,.82,1.],["11101b00","18162100","111a216a","07191ddb"],true)
	highlight=gradient([0.,.46,1.],["ffc57b39","ffc57b22","ffc57b00"])

func gradient(offsets:Array,colors:Array,vertical:=false)->GradientTexture2D:
	var g=GradientTexture2D.new()
	g.gradient=Gradient.new()
	g.gradient.offsets=PackedFloat32Array(offsets)
	var values:=PackedColorArray()
	for c in colors:values.append(Color(c))
	g.gradient.colors=values
	g.width=1 if vertical else 768
	g.height=768 if vertical else 1
	g.fill_to=Vector2.DOWN if vertical else Vector2.RIGHT
	return g

func tint(c:Color,strength:=1.)->Color:
	return Color(c,c.a*alpha*strength)

func label(s:String,x:float,y:float,sz:int,color:=WARM,font:Font=TEXT,w:float=-1.,align:=LEFT):
	draw_string(font,Vector2(x,y),s,align,w,sz,tint(color))

func rule(x:float,y:float,end:float,c:Color,width:=1.):
	draw_line(Vector2(x,y),Vector2(end,y),tint(c),width,true)

func box(r:Rect2,c:Color):
	draw_rect(r,tint(c))

func line_box(r:Rect2,c:Color):
	draw_rect(r,tint(c),false,1.35,true)

func kite(p:Vector2,r:float,color:Color):
	draw_colored_polygon(PackedVector2Array([p+Vector2(0,-r),p+Vector2(r*.73,0),p+Vector2(0,r),p+Vector2(-r*.73,0)]),tint(color))

func chevron(p:Vector2,d:float,c:Color):
	draw_polyline(PackedVector2Array([p+Vector2(-d*7,-8),p,p+Vector2(-d*7,8)]),tint(c),2.4,true)

func track(s:String,x:float,y:float,sz:int,gap:float,color:Color):
	for ch in s:
		label(ch,x,y,sz,color,LATIN)
		x+=LATIN.get_string_size(ch,LEFT,-1,sz).x+gap

func hint(key:String,description:String,x:float,y:float):
	var width:=maxf(42.,TEXT.get_string_size(key,LEFT,-1,18).x+24.)
	line_box(Rect2(x,y-26,width,36),Color("efdcbc77"))
	label(key,x,y,18,WARM,TEXT,width,CENTER)
	label(description,x+width+13,y,20,SOFT)

func _process(delta:float):
	super(delta)
	if not visible:return
	var dest:=page if next=="" else next
	var dim:=dest in ["options","keys","confirm","error"]
	shade=move_toward(shade,1. if dim else 0.,minf(delta,.064)*3.5)

func _draw():
	var scale_ui:=minf(size.x/1920.,size.y/1080.)
	if scale_ui<=0:return
	var origin:=(size-FIELD.size*scale_ui)*.5
	draw_set_transform(origin,0,Vector2.ONE*scale_ui)
	var extent:=Rect2(-origin/scale_ui,size/scale_ui)
	alpha=1.
	if not paused:
		var zoom:=maxf(extent.size.x/1920.,extent.size.y/1080.)*(1.+.023*(.5-.5*cos(age*.135)))
		var bg:=Rect2(FIELD.get_center()-FIELD.size*zoom*.5,FIELD.size*zoom)
		draw_texture_rect(COVER,bg,false)
	else:
		box(extent,Color("081d275d"))
	draw_texture_rect(veil,extent,false,Color(1,1,1,smoothstep(0.,1.,intro)))
	draw_texture_rect(lower,extent,false,Color(1,1,1,intro))
	if not paused:
		# Pollen glints slowly cross the sunlit part of the image.
		for i in 46:
			var t:=age*(.65+fmod(i*.37,.8))
			var x:=fposmod(783.*i+t*13.+12.*sin(.39*t+i),2000.)-40.
			var y:=fposmod(i*109.7+18.*sin(t*.25+i)-t*6.,1100.)
			var glint:=.5+.5*sin(4.5*i+age*.87)
			draw_circle(Vector2(x,y),1.+1.3*glint,Color(GOLD,.5*glint*intro),true,-1.,true)
	box(extent,Color(.017,.06,.073,smoothstep(0.,1.,shade)*.68))
	alpha=smoothstep(0.,1.,menu_opacity)
	draw_set_transform(origin+Vector2(-(1.-alpha)*24.,0.)*scale_ui,0,Vector2.ONE*scale_ui)
	match page:
		"home":home()
		"after":select_episode()
		"keys","options":settings()
		"loading":loading()
		"confirm","error":dialog()

func logo():
	# Compact vermilion seal with two independent characters.
	var title_y:=354.+(1.-smoothstep(0.,.88,intro))*22.
	var pen:=Vector2(146,title_y-5)
	var width:=LATIN.get_string_size("JLU",LEFT,-1,148).x
	var tail:=pen.x+width+16.
	var seal:=tail+SCRIPT.get_string_size("Campus",LEFT,-1,150).x+27.
	for shadow in [true,false]:
		var shift:=3. if shadow else 0.
		var ink:=Color("07161960") if shadow else WARM
		label("JLU",pen.x+shift,pen.y+shift,148,ink,LATIN)
		label("Campus",tail+shift,pen.y+shift,150,ink,SCRIPT)
	box(Rect2(seal,pen.y-96,44,80),RED)
	line_box(Rect2(seal+4,pen.y-92,36,72),Color("ffefc9d6"))
	label("吉",seal+6,pen.y-63,32,WARM,INK)
	label("大",seal+6,pen.y-30,32,WARM,INK)
	track("JILIN UNIVERSITY",152,445,23,6.,GOLD)
	rule(435,437,486,Color(GOLD,.68),1.35)
	label("中心校区",508,445,22,WARM)

func _locked_episode(y:float):
	var muted:=Color("b9c3c9c9")
	label("下课以后",170,y,33,muted)
	var at:=Vector2(349,y-10.)
	draw_arc(at+Vector2(0,-3),6,PI,TAU,16,tint(muted),2.5,true)
	draw_rect(Rect2(at+Vector2(-9,-3),Vector2(18,14)),tint(muted),false,2.,true)
	draw_circle(at+Vector2(0,4),1.8,tint(muted),true,-1.,true)
	label("暂未开放",370,y-2,21,muted)

func home():
	if paused:
		track("JILIN UNIVERSITY",149,222,24,7.,GOLD)
		label("下课以后" if after else "暂停漫游",142,359,78)
		rule(150,408,435,Color(GOLD,.63))
		kite(Vector2(446,408),6.,GOLD)
	else:logo()
	var actions:=["校园漫游","下课以后","游戏设置","退出游戏"]
	if paused:actions=["继续游戏" if after else "继续漫游","游戏设置","返回标题","退出游戏"]
	var cy:=rect_for(0).get_center().y+active_y*77.
	draw_texture_rect(highlight,Rect2(144,cy-35,408,70),false,tint(Color.WHITE))
	box(Rect2(144,cy-30,3,60),GOLD)
	for i in actions.size():
		var weight:=maxf(0.,1.-absf(i-active_y))
		var y:=rect_for(i).get_center().y+12.
		if i==1 and locked():
			_locked_episode(y)
			continue
		label(actions[i],170.+weight*18.,y,33,SOFT.lerp(GOLD,weight))
		if not paused and i==1:track("DEBUG",343,y-3,19,3.,JADE)
	chevron(Vector2(445,cy),1.,GOLD)
	if notice_time>0.:
		label(notice,151,858,24,GOLD)
	elif not paused and focus<2:
		label("自由探索校园，记录四季光影" if focus==0 else "清湖七点见  ·  自由行动，独立存档",151,858,23,WARM)
	hint("↑ ↓","选择",148,992)
	hint("Enter","确认",326,992)
	if paused:
		hint("Esc","继续",521,992)
		if after:
			hint("Tab","手机",712,992)
			hint(Keys.label("alternate"),"切换互动",903,992)
			hint(Keys.label("interact"),"执行",1162,992)
		else:
			hint(Keys.label("photo"),"漫游中进入摄影模式",712,992)
			hint(Keys.label("folio"),"吉大漫游手册",1080,992)
	else:
		rule(1527,986,1591,Color(GOLD,.59))
		kite(Vector2(1605,986),6,GOLD)
		label("清湖晚照",1642,994,22,WARM)
		label("v"+version,1745,994,22,SOFT,LATIN,110.,RIGHT)

func select_episode():
	chevron(Vector2(144,106),-1.,WARM)
	label("返回",167,115,24)
	track("AFTER CLASS   /   "+version.rsplit(".",true,1)[0],150,238,25,5.,GOLD)
	label("下课以后",142,345,78)
	rule(151,395,215,Color(GOLD,.76),2.)
	kite(Vector2(228,395),6.,GOLD)
	label("选择起点",250,405,29,WARM)
	var cy:=rect_for(0).get_center().y+active_y*71.
	draw_texture_rect(highlight,Rect2(144,cy-36,488,72),false,tint(Color.WHITE))
	box(Rect2(144,cy-29,3,58),GOLD)
	for i in count():
		var action:=after_choice(i)
		var weight:=maxf(0.,1.-absf(i-active_y))
		var y:=rect_for(i).get_center().y
		var col:=SOFT.lerp(GOLD,weight)
		var text:String={"continue_after":"继续游戏","after_sun":"清湖七点见   晴","after_rain":"清湖七点见   雨","after_wheels":"轮上校园   日新楼","after_life":"校园圈   鼎新楼"}[action]
		label(text,170.+weight*18.,y+11.,31,col)
		if action!="continue_after":
			var center:=Vector2(470,y)
			if action=="after_life":
				track("NEW",449,y+6,18,1.6,JADE)
			elif action=="after_wheels":
				for side in [-1.,1.]:
					draw_arc(center+Vector2(side*13.,5.),8.,0.,TAU,20,tint(col),2.,true)
				draw_polyline(PackedVector2Array([center+Vector2(-13,5),center+Vector2(-6,-6),center+Vector2(9,-6),center+Vector2(13,5)]),tint(col),2.,true)
			elif action=="after_sun":
				draw_circle(center,9.,tint(col),true,-1.,true)
				for j in 8:
					var v:=Vector2.RIGHT.rotated(j*TAU/8.)
					draw_line(center+v*13.,center+v*19.,tint(col),2.,true)
			else:
				for j in 3:
					var p:=center+Vector2(j*12.-8.,-12.+j%2*6.)
					draw_line(p,p+Vector2(-8,20),tint(col),3.,true)
	chevron(Vector2(544,cy),1.,GOLD)
	if notice_time>0.:label(notice,151,853,25,GOLD)
	else:
		match after_choice(focus):
			"continue_after":label("从上一次自动保存的地方继续。",150,853,25)
			"after_rain":label("18:35 有雨。湖边的露天首映，得另想办法了。",150,853,25)
			"after_sun":label("傍晚晴。湖边的幕布已经架好，还差一台音箱。",150,853,25)
			"after_wheels":label("借车去莘子园取水，再给中心运动场送补给。",150,853,25)
			"after_life":label("去装备工坊接单，或帮校报拍封面。",150,853,25)
	label("独立存档    /    自动保存",151,905,22,JADE)
	hint("↑ ↓","选择",148,992)
	hint("Enter","确认",326,992)
	hint("Esc","返回",521,992)

func settings():
	var keys:=page=="keys"
	chevron(Vector2(144,106),-1.,WARM)
	label("返回",167,115,24)
	label("游戏设置",132,201,54)
	for i in 2:
		var selected:bool=keys==(i==1)
		label(["画面与声音","键位调整"][i],TABS[i].position.x+6,274,29,GOLD if selected else SOFT)
		if selected:rule(TABS[i].position.x+4,300,TABS[i].end.x-17,GOLD,4.)
	rule(136,302,1533,Color("efdcbc44"))
	for i in count():
		var r:=rect_for(i)
		var focused:=focus==i
		var left:=r.position.x
		var bottom:=r.end.y
		var col:=GOLD if focused else WARM
		box(r,Color("efbb7938") if focused else Color("0b191d8e"))
		if focused:box(Rect2(left,r.position.y,3,r.size.y),GOLD)
		if keys:
			var action:String=Keys.ACTIONS.keys()[i]
			var listen:bool=listening==action
			label(Keys.ACTIONS[action],left+32,bottom-25,26,col)
			var keybox:=Rect2(r.end.x-160,r.position.y+7,127,48)
			line_box(keybox,JADE if listen else Color(col,.56))
			label("按下新键" if listen else Keys.label(action),keybox.position.x,bottom-26,23,JADE if listen else col,TEXT,127,CENTER)
		else:
			label(prefs.NAMES[i],left+32,bottom-29,26,col)
			chevron(Vector2(739,bottom-39),-1.,col)
			chevron(Vector2(1031,bottom-39),1.,col)
			label(prefs.label(i),741,bottom-29,25,col,TEXT,285,CENTER)
	if not keys:
		var details:=[
			"在窗口与全屏之间切换",
			"降低三维画面的渲染分辨率可减轻显卡负担，界面文字保持清晰。",
			"让画面更新跟随显示器刷新，减少画面撕裂。",
			"同时调节环境声、配乐和交互音效。",
			"关闭配乐后，校园环境声仍会播放。",
			"调节步行和骑行时鼠标转动镜头的速度，飞行时同样生效。"]
		track("0"+str(focus+1)+"   /   06",1163,393,24,4.,GOLD)
		label(prefs.NAMES[focus],1163,464,35)
		draw_multiline_string(TEXT,Vector2(1163,526),details[focus],LEFT,429,23,-1,tint(SOFT))
	if notice_time>0.:
		label(notice,138,926,24,GOLD)
	elif listening!="":
		label("按下新键，Esc 取消    "+str(ceili(listen_time)),138,926,24,JADE)
	else:
		label("选择一项操作后按下新键" if keys else "更改自动保存",138,926,22,SOFT)
	if listening=="":
		line_box(DEFAULT,Color(GOLD,.46))
		label("恢复默认键位" if keys else "恢复默认设置",DEFAULT.position.x,923,23,GOLD,TEXT,DEFAULT.size.x,CENTER)
	hint("Tab","切换页面",140,1007)
	hint("Enter","更改",375,1007)
	hint("Home","恢复默认",584,1007)
	hint("Esc","取消" if listening!="" else "返回",838,1007)

func loading():
	logo()
	var tip:="按 %s 打开校园地图，在「室内」分类选择入口。"%Keys.label("map")
	if after:tip="按 Tab 打开手机。在手机里按 C 进校园圈，按 Q 切换任务。"
	label(tip,153,939,23,SOFT)
	if destination!="":
		label("到门口按 %s 出门，也可以随时按 %s 返回校园。"%[Keys.label("interact"),Keys.label("map")],153,979,23,SOFT)
	elif after:
		label("靠近人物或物品，按 %s 切换行动，按 %s 确认。"%[Keys.label("alternate"),Keys.label("interact")],153,979,23,SOFT)
	else:
		label("按 %s 进入摄影模式，调整四季、天气和时间。"%Keys.label("photo"),153,979,23,SOFT)
	label(destination if destination!="" else STAGES[stage],152,838,31)
	label("%d%%"%floori(progress*100.),667,838,35,GOLD,LATIN,88,RIGHT)
	rule(153,875,753,Color("edf3db49"),3.)
	var end:=153.+600.*progress
	rule(153,875,end,GOLD,4.)
	kite(Vector2(end,875),7.,GOLD)
	var phase:=age*1.93
	draw_arc(Vector2(789,826),14.,phase,phase+4.1,35,tint(GOLD),2.5,true)

func dialog():
	var error:=page=="error"
	var heading:="恢复默认键位？" if previous=="keys" else "恢复默认设置？"
	var note:="当前页面的自定义设置将被替换。"
	var yes:="确认恢复"
	if previous=="home":
		var title:=confirmation=="title"
		heading="返回标题？" if title else "退出游戏？"
		yes="确认返回" if title else "确认退出"
		note="进度将自动保存，可在「下课以后」中继续。" if after else "已保存的设置与漫游手册会保留。"
	elif previous=="after":
		heading="开始新游戏？"
		note="将覆盖「下课以后」的现有进度。校园漫游的记录不受影响。"
		yes="确认覆盖"
	label("加载失败" if error else heading,140,453,56)
	label(error_text if error else note,143,533,25,SOFT)
	for i in 2:
		var r:=rect_for(i)
		if focus==i:box(r,GOLD)
		else:line_box(r,SOFT)
		var actions:=["重试","退出游戏"] if error else ["取消",yes]
		label(actions[i],r.position.x,r.position.y+50,27,DARK if focus==i else WARM,TEXT,r.size.x,CENTER)
	hint("Enter","确认",144,981)
	hint("Esc","退出" if error else "返回",351,981)
