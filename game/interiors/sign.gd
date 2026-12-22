extends Control
const CN=preload("res://ui/han.ttf")
const Keys=preload("res://ui/bindings.gd")
const GOLD=Color("ffcb75")
const PAPER=Color("fff9eb")
var room
var style:=StyleBoxFlat.new()

func _ready():
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter=Control.MOUSE_FILTER_IGNORE
	style.bg_color=Color("081b22ce")
	style.set_corner_radius_all(12)

func _process(_dt):
	queue_redraw()

func _draw():
	var scale_ui:=minf(size.x/1920.,size.y/1080.)
	if scale_ui<=0:return
	draw_set_transform(Vector2.ZERO,0,Vector2.ONE*scale_ui)
	var title:String=room.visit.title
	var detail:String=room.site[1]
	var tw:=CN.get_string_size(title,0,-1,25).x
	var dw:=CN.get_string_size(detail,0,-1,22).x
	draw_style_box(style,Rect2(48,42,tw+dw+90,59))
	draw_string(CN,Vector2(69,81),title,0,-1,25,PAPER)
	draw_line(Vector2(91+tw,61),Vector2(91+tw,84),Color(GOLD,.72),1.5)
	draw_string(CN,Vector2(113+tw,80),detail,0,-1,22,GOLD)
	if room.session and room.session.phone_open():return
	var tip:=Keys.label("map")+"   返回校园"
	if room.at_door() and (not room.session or room.session.actions.is_empty()):
		tip=Keys.label("interact")+" / "+Keys.label("alternate")+"   出门     ·     "+tip
	var w:=CN.get_string_size(tip,0,-1,22).x
	var p:=size/scale_ui-Vector2(w+90.,95.)
	draw_style_box(style,Rect2(p,Vector2(w+42.,50.)))
	draw_string(CN,p+Vector2(21,33),tip,0,-1,22,PAPER)
