extends Control
const CN=preload("res://ui/han.ttf")
const PEN=preload("res://ui/folio/pen.ttf")
const SCRIPT=preload("res://ui/yellowtail.ttf")
const NUM=preload("res://ui/barlowcondensed.ttf")
const TEAL=Color("204f50")
const INK=Color("243b3c")
const MUTE=Color("716f60")
const CARMINE=Color("a64032")
const CREAM=Color("fff9e8")
const RULE=Color("90765459")
const FIELD=Vector2(1920,1080)
var stock:ImageTexture
var hits:Dictionary={}
var hover:=""
var exporting:=false

func ratio()->float:return minf(size.x/1920.,size.y/1080.)
func origin()->Vector2:return (size-FIELD*ratio())*.5
func place(at:=Vector2.ZERO,angle:=0.):
	draw_set_transform(origin()+at*ratio(),angle,Vector2.ONE*ratio())

func ink(x:float,y:float,s:String,px:int,col:=INK,font:Font=CN,width:=-1.,align:=HORIZONTAL_ALIGNMENT_LEFT):
	draw_string(font,Vector2(x,y),s,align,width,px,col)
func center(x:float,y:float,s:String,px:int,col:=INK,font:Font=CN):
	ink(x-450,y,s,px,col,font,900,HORIZONTAL_ALIGNMENT_CENTER)
func rule(x,y,w,c:=RULE,t:=1.):
	draw_line(Vector2(x,y),Vector2(x+w,y),c,t,true)
func button(id:String,label:String,r:Rect2,fill:=false):
	if exporting:return
	var key="action_"+id
	hits[key]=r
	var hot=key==hover
	var col=CARMINE if hot else TEAL
	draw_rect(r,col if fill else Color(col,.08 if hot else .015))
	draw_rect(r,col,false,1.8,true)
	center(r.get_center().x,r.get_center().y+8.,label,22,CREAM if fill else col)
func frame(r:Rect2):
	for i in 5:
		draw_rect(Rect2(r.position+Vector2(3,6),r.size).grow(i*1.6),Color(.12,.076,.03,.043))
	draw_rect(r,Color("fffdf3"))
	draw_rect(r,Color("6a60452e"),false,1.5)

func texture_fit(tex:Texture2D,r:Rect2,fit:=false):
	if not tex:return
	var f=r.size/tex.get_size()
	var dim=tex.get_size()*(minf(f.x,f.y) if fit else maxf(f.x,f.y))
	if fit:draw_texture_rect(tex,Rect2(r.get_center()-dim*.5,dim),false)
	else:
		var s=tex.get_size()*r.size/dim
		draw_texture_rect_region(tex,r,Rect2((tex.get_size()-s)*.5,s))

func torn(tex:Texture2D,r:Rect2):
	# A torn emulsion layer, with a narrow strip of fibrous paper behind it.
	var points=PackedVector2Array([Vector2.ZERO,Vector2(1,0),Vector2(1,.63)])
	var rng=RandomNumberGenerator.new()
	rng.seed=830
	for i in range(1,40):
		var u=i/40.
		points.append(Vector2(1.-.235*u+rng.randf_range(-.01,.01),.63+.37*u+rng.randf_range(-.01,.01)))
	points.append_array(PackedVector2Array([Vector2(.76,1),Vector2(0,1)]))
	var pts=PackedVector2Array()
	for p in points:pts.append(r.position+p*r.size)
	draw_colored_polygon(pts,Color("f8edd1"))
	for i in range(2,pts.size()-1):pts[i]-=Vector2(4.,4.)
	draw_polygon(pts,PackedColorArray([Color("ffe9c8")]),points,tex)
	draw_colored_polygon(pts,Color("d3ad741e"))

func seal(p:Vector2,id:int,caption:String):
	place(p,-.19)
	for radius in [64.,60.,45.]:
		draw_arc(Vector2.ZERO,radius,0.,TAU,96,Color(CARMINE,.83),1.8 if radius!=60. else 3.2,true)
	center(0,-7,caption,23,CARMINE,PEN)
	rule(-37,1,74,CARMINE,1.5)
	center(0,28,"%02d"%id,33,CARMINE,NUM)
	for i in 12:
		var a=Vector2.RIGHT.rotated(TAU*i/12.)
		draw_line(a*50,a*55,CARMINE,2.,true)
	place()

func grain():
	if stock:return
	var rng=RandomNumberGenerator.new()
	rng.seed=1946
	var img=Image.create(256,256,false,Image.FORMAT_RGBA8)
	for y in 256:
		for x in 256:
			var v=rng.randf()
			img.set_pixel(x,y,Color(.21,.12,.01,.076*v) if v<.5 else Color(.99,.97,.77,.11*(v-.5)))
	for i in 135:
		var x=rng.randi_range(0,249)
		var y=rng.randi_range(0,249)
		for j in rng.randi_range(2,7):img.set_pixel(x+j,y+(j>>1),Color(.29,.14,.05,.052))
	stock=ImageTexture.create_from_image(img)

func paper():
	grain()
	draw_rect(Rect2(Vector2.ZERO,size),Color("092027df"))
	place()
	var r=Rect2(151,131,1618,806)
	for i in 10:draw_rect(Rect2(r.position+Vector2(2,12),r.size).grow(18.+i*3.),Color(0,0,0,.054))
	draw_rect(r.grow(19),Color("153a3a"))
	draw_rect(r.grow(13),Color("af965d"),false,1.6,true)
	for i in range(4,0,-1):
		draw_rect(r.grow(i*2.5),Color("b2a07a") if i%2==0 else Color("e4d7b9"))
	draw_rect(r,Color("f4ebd8"))
	draw_rect(Rect2(960,131,809,806),Color("f9f2df"))
	for i in 70:
		var k=1.-i/70.
		draw_rect(Rect2(959-i,131,1,806),Color(.28,.17,.07,.23*k*k*k))
		draw_rect(Rect2(960+i,131,1,806),Color(.28,.17,.07,.17*k*k*k))
	rule(210,232,684)
	rule(1026,232,684)
	rule(210,863,684)
	rule(1026,863,684)
	ink(210,205,"吉大漫游手册",40,TEAL,PEN)
	ink(675,205,"JLU Campus",38,TEAL,SCRIPT)
	ink(210,904,"J I L I N    U N I V E R S I T Y     /     C H A N G C H U N",18,MUTE,NUM)

func finish_paper():
	place()
	draw_texture_rect(stock,Rect2(151,131,1618,806),true)

# Four small rubber-stamp devices distinguish a special edition even at
# thumbnail size. All contours are drawn locally in a single ink.
func imprint(at:Vector2,id:int,s:float):
	draw_set_transform(origin()+at*ratio(),-.18,Vector2.ONE*ratio()*s)
	draw_circle(Vector2.ZERO,44.,CARMINE,true,-1,true)
	draw_arc(Vector2.ZERO,38.,0.,TAU,72,CREAM,2.,true)
	match id:
		0:
			for i in 6:
				var v=Vector2.UP.rotated(i*TAU/6.)
				draw_line(Vector2.ZERO,v*29.,CREAM,3.6,true)
				for turn in [-.75,.75]:
					draw_line(v*15.,v*15.+v.rotated(turn)*12.,CREAM,3.,true)
		1:
			for i in 5:
				draw_circle(Vector2.UP.rotated(i*TAU/5.)*16.,11.,CREAM,true,-1,true)
			draw_circle(Vector2.ZERO,6.,CARMINE,true,-1,true)
		2:
			draw_colored_polygon(PackedVector2Array([Vector2(-16,14),Vector2(-15,-8),Vector2(-2,-19),Vector2(24,-21),Vector2(18,2),Vector2(6,14)]),CREAM)
			draw_line(Vector2(-21,22),Vector2(0,0),CREAM,3.,true)
			draw_line(Vector2(-16,14),Vector2(10,-10),CARMINE,3.,true)
		3:
			draw_arc(Vector2(0,3),26.,PI,TAU,44,CREAM,4.,true)
			for i in 3:draw_arc(Vector2(-17.+17.*i,3),8.6,PI,TAU,17,CREAM,3.,true)
			draw_line(Vector2(0,-24),Vector2(0,18),CREAM,3.,true)
			draw_arc(Vector2(-6,18),6.,0.,PI,20,CREAM,3.,true)
	place()
