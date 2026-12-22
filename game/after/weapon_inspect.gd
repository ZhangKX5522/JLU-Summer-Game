extends CanvasLayer
## The live rig supplies a neutral copy. Orbit and lighting are isolated
## from the campus, so even an unowned item can be turned in the hand.
const CN=preload("res://ui/han.ttf")
const NUM=preload("res://ui/barlowcondensed.ttf")
const INK=Color("091920")
const PAPER=Color("fff9eb")
const MINT=Color("7ce6cc")
const GOLD=Color("ffcb75")
const DIM=Color("a6bfc0")
const LINE=Color("52707980")
var w
var _slot:int
var _field:=SubViewport.new()
var _glass:=TextureRect.new()
var _labels:=Control.new()
var _pivot:=Node3D.new()
var _lens:=Camera3D.new()
var _extent:=Vector3.ONE
var _fit:=1.
var _zoom:=1.
var _angle:=Vector2(.14,.11)
var _scale:=1.
var _target:=Vector2(.14,.11)
var _style:=StyleBoxFlat.new()

func _ready():
	layer=6
	_slot=w.cursor
	var model:Node3D=w.rig.inspect_model(_slot)
	if not model:return
	_field.world_3d=World3D.new()
	_field.transparent_bg=true
	_field.msaa_3d=Viewport.MSAA_4X
	_field.render_target_update_mode=SubViewport.UPDATE_ONCE
	_field.physics_object_picking=false
	add_child(_field)
	_field.add_child(_pivot)
	_pivot.add_child(model)
	# Merge each visible part in the same local space, including any
	# transformed magazine, slide and optic. The knife is held upright.
	var bounds:=AABB()
	for mesh in model.find_children("*","MeshInstance3D",true,false):
		if not mesh.visible:continue
		var part:AABB=mesh.global_transform*mesh.get_aabb()
		bounds=part if not bounds.has_surface() else bounds.merge(part)
	var side:=Basis(Vector3.UP,-PI*.5)
	if _slot==4:side=Basis(Vector3.BACK,Vector3.RIGHT,Vector3.UP)
	model.transform=Transform3D(side,-(side*bounds.get_center()))
	_extent=(model.transform*bounds).size
	_studio()
	_backdrop()
	_glass.texture=_field.get_texture()
	_glass.expand_mode=TextureRect.EXPAND_IGNORE_SIZE
	_glass.mouse_filter=Control.MOUSE_FILTER_IGNORE
	add_child(_glass)
	_labels.mouse_filter=Control.MOUSE_FILTER_IGNORE
	add_child(_labels)
	_labels.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_labels.draw.connect(_draw)
	_labels.resized.connect(_layout)
	_layout()

func _light(origin:Vector3,tint:Color,strength:float):
	var light:=DirectionalLight3D.new()
	light.light_color=tint
	light.light_energy=strength
	_field.add_child(light)
	light.look_at_from_position(origin,Vector3.ZERO,Vector3.UP)

func _studio():
	var env:=Environment.new()
	env.background_mode=Environment.BG_COLOR
	env.background_color=INK
	env.ambient_light_source=Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color=Color("dee9f0")
	env.ambient_light_energy=.84
	env.reflected_light_source=Environment.REFLECTION_SOURCE_SKY
	env.sky=Sky.new()
	var sky:=ProceduralSkyMaterial.new()
	sky.sky_horizon_color=Color("b1c2c9")
	sky.sky_top_color=Color("f6efdc")
	sky.ground_horizon_color=Color("91adbb")
	sky.ground_bottom_color=Color("17222b")
	env.sky.sky_material=sky
	_lens.environment=env
	_lens.projection=Camera3D.PROJECTION_ORTHOGONAL
	_lens.position=Vector3.BACK*3.
	_lens.near=.02
	_lens.far=8.
	_field.add_child(_lens)
	_lens.current=true
	_light(Vector3(-2,3,3),Color("fff0de"),2.1)
	_light(Vector3(3,-1,2),Color("bfdcff"),.8)
	_light(Vector3(1,2,-3),Color("c7f2ff"),2.5)

func _backdrop():
	var backdrop:=ColorRect.new()
	backdrop.mouse_filter=Control.MOUSE_FILTER_IGNORE
	var paint:=ShaderMaterial.new()
	paint.shader=Shader.new()
	paint.shader.code="""
shader_type canvas_item;
render_mode unshaded;
void fragment() {
	vec2 q = UV - vec2(.5);
	float falloff = length(q * vec2(1.2, 1.82));
	float glow = 1.0 - smoothstep(.05, .75, falloff);
	float contact = exp(-dot((q - vec2(0., .278)) * vec2(4., 41.),
		(q - vec2(0., .278)) * vec2(4., 41.)));
	vec3 c = mix(vec3(.023,.065,.087), vec3(.196,.295,.312), glow);
	COLOR = vec4(c * (1.0 - .48 * contact), 1.);
}
"""
	backdrop.material=paint
	add_child(backdrop)
	backdrop.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)

func _layout():
	var size:=_labels.size
	if size.x<1. or size.y<1.:return
	_glass.position=Vector2(64,166)
	_glass.size=size-Vector2(128,332)
	var dims:=_glass.size
	if dims.x<=0. or dims.y<=0.:return
	_field.size=Vector2i(dims*minf(1.,2048./dims.x))
	_fit=maxf(.01,maxf(_extent.x/(dims.aspect()*.87),_extent.y/.83))
	_render()

func turn(delta:Vector2):
	_target.x=wrapf(_target.x+delta.x*.008,-PI,PI)
	_target.y=wrapf(_target.y+delta.y*.008,-PI,PI)

func zoom(direction:int):
	_zoom=clampf(_zoom*pow(1.18,signi(direction)),.65,3.5)

func _process(dt:float):
	if _angle==_target and _scale==_zoom:return
	var weight:=1.-exp(-24.*dt)
	_angle.x=lerp_angle(_angle.x,_target.x,weight)
	_angle.y=lerp_angle(_angle.y,_target.y,weight)
	_scale=lerpf(_scale,_zoom,weight)
	if absf(angle_difference(_angle.x,_target.x))<.0002:_angle.x=_target.x
	if absf(angle_difference(_angle.y,_target.y))<.0002:_angle.y=_target.y
	if absf(_scale-_zoom)<.0002:_scale=_zoom
	_render()

func _render():
	_pivot.basis=Basis(Vector3.RIGHT,_angle.y)*Basis(Vector3.UP,_angle.x)
	_lens.size=_fit/_scale
	_field.render_target_update_mode=SubViewport.UPDATE_ONCE
	_labels.queue_redraw()

func _text(x:float,y:float,label:String,size:int,paint:Color,font:Font=CN):
	_labels.draw_string(font,Vector2(x,y),label,0,-1,size,paint)

func _panel(rect:Rect2,paint:Color,rounding:=12):
	_style.set_corner_radius_all(rounding)
	_style.bg_color=paint
	_labels.draw_style_box(_style,rect)

func _mouse(at:Vector2,action:int):
	_panel(Rect2(at,Vector2(28,42)),DIM,14)
	_panel(Rect2(at+Vector2(2,2),Vector2(24,38)),INK,12)
	if action==0:
		_labels.draw_line(at+Vector2(2,19),at+Vector2(26,19),MINT,2.)
		_labels.draw_line(at+Vector2(14,2),at+Vector2(14,19),MINT,2.)
	elif action==1:_panel(Rect2(at+Vector2(11,6),Vector2(6,15)),MINT,3)
	else:_panel(Rect2(at+Vector2(14,3),Vector2(11,17)),MINT,4)

func _draw():
	var size:=_labels.size
	var right:=size.x-76.
	var bottom:=size.y-138.
	_labels.draw_line(Vector2(76,138),Vector2(right,138),LINE,1.5)
	_labels.draw_line(Vector2(76,bottom),Vector2(right,bottom),LINE,1.5)
	_panel(Rect2(77,59,91,48),MINT)
	_text(91,92,"检视",30,INK)
	_text(194,101,w.NAMES[_slot],44,PAPER)
	var info_x:=226.+CN.get_string_size(w.NAMES[_slot],0,-1,44).x
	_text(info_x,96,w.INFO[_slot],24,DIM)
	if w.d.owned[_slot]:
		_text(right-288.,94,"已装备" if w.slot==_slot else "已解锁",23,MINT)
	else:_text(right-338.,94,"市集购买  %d 币"%w.COST[_slot],23,GOLD)
	_text(right-148.,99,"%02d"%_slot,51,PAPER,NUM)
	_text(right-83.,98,"/   04",30,DIM,NUM)
	var rect:=Rect2(_glass.position,_glass.size).grow(-13.)
	for side:Vector2 in [Vector2(1,1),Vector2(-1,1),Vector2(-1,-1),Vector2(1,-1)]:
		var a:=rect.get_center()+rect.size*side*.5
		_labels.draw_line(a,a-Vector2(side.x*31.,0),LINE,2.,true)
		_labels.draw_line(a,a-Vector2(0,side.y*31.),LINE,2.,true)
	for i in 21:
		var y:=size.y*.5-160.+i*16.
		var length:=15. if i%5==0 else 6.
		for x in [76.,right]:
			_labels.draw_line(Vector2(x,y),Vector2(x+length*signf(size.x*.5-x),y),MINT if i==10 else LINE,1.6,true)
	var y:=bottom+71.
	var x:=size.x*.5-425.
	for i in 3:
		_mouse(Vector2(x,y-21.),i)
		_text(x+44,y+8,["鼠标旋转","滚轮缩放","右键返回"][i],23,PAPER)
		x+=222.
	_text(x,y+8,"松开",23,PAPER)
	_panel(Rect2(x+59.,y-22.,62,44),Color("28454e"),10)
	_text(x+90.-CN.get_string_size(w.wheel_label(),0,-1,22).x*.5,y+8,w.wheel_label(),22,MINT)
	_text(x+134.,y+8,"装备" if w.d.owned[_slot] else "标记市集",23,PAPER)
	_text(right-85.,y+10,"%.2fx"%_scale,29,DIM,NUM)
