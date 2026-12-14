extends MeshInstance3D
## Project the sun with the active camera. Only submit the pass while
## facing the sun, fading at the edge before samples can leave the screen.
var toward_sun:Vector3
var enabled:=true
var strength:=1.
var mat:=ShaderMaterial.new()
func _ready():
	var screen:=QuadMesh.new()
	screen.size=Vector2(2.,2.)
	mesh=screen
	mat.shader=preload("res://world/shafts.gdshader")
	mat.render_priority=8
	material_override=mat
	extra_cull_margin=3000.
	cast_shadow=SHADOW_CASTING_SETTING_OFF
	visible=false
func _process(_dt:float):
	var cam:=get_viewport().get_camera_3d()
	if not enabled or not cam or -cam.global_basis.z.dot(toward_sun)<.39:
		visible=false
		return
	var frame:=get_viewport().get_visible_rect().size
	var uv:=cam.unproject_position(cam.global_position+toward_sun*20.)/frame
	var margin:=minf(minf(uv.x,uv.y),minf(1.-uv.x,1.-uv.y))
	visible=margin>.001
	if visible:
		mat.set_shader_parameter("source",uv)
		mat.set_shader_parameter("blend",strength*smoothstep(.001,.095,margin))
