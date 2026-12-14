extends RefCounted
## Private 3D render target. For a slow shutter, blend the actual rendered
## samples in a second GPU target. Only the completed exposure returns to CPU.
var view:SubViewport
var lens:Camera3D
var _plate:SubViewport
var _sample:TextureRect
var _dim:=Vector2i.ZERO
var _output:=Vector2i.ZERO
var _host:Control
var _first:=true
var _temporal:=false
var count:=0

static func fit(aspect:Vector2,height:int)->Vector2i:
	var scale:=minf(height*16./(9.*aspect.x),height/aspect.y)
	return Vector2i((aspect*scale*.5).round())*2

func open(host:Control,output:Vector2i,oversample:bool,temporal:bool):
	_host=host
	_temporal=temporal
	_output=output
	_dim=output*(2 if oversample else 1)
	view=SubViewport.new()
	view.size=_dim
	view.world_3d=host.game.get_world_3d()
	view.msaa_3d=Viewport.MSAA_2X
	view.screen_space_aa=Viewport.SCREEN_SPACE_AA_FXAA
	view.render_target_update_mode=SubViewport.UPDATE_ALWAYS
	if temporal:
		_plate=SubViewport.new()
		_plate.disable_3d=true
		_plate.size=_dim
		_plate.render_target_update_mode=SubViewport.UPDATE_DISABLED
		_plate.render_target_clear_mode=SubViewport.CLEAR_MODE_NEVER
		host.add_child(_plate)
		_plate.add_child(view)
		_sample=TextureRect.new()
		_sample.size=_dim
		_sample.texture=view.get_texture()
		_plate.add_child(_sample)
	else:host.add_child(view)
	lens=Camera3D.new()
	view.add_child(lens)
	lens.current=true
	_sync()

func _sync():
	var cam:Camera3D=_host.game.cam
	lens.global_transform=cam.global_transform
	lens.fov=cam.fov
	lens.near=cam.near
	lens.far=cam.far
	lens.attributes=cam.attributes

func sample_frame(n:int,interval:=0.0):
	_sync()
	if _first:
		# Allow shadow cascades and first-use GPU pipelines to settle.
		for i in 2:await RenderingServer.frame_post_draw
		_first=false
	if interval>0.:
		# Do not re-render the high-resolution target while waiting.
		view.render_target_update_mode=SubViewport.UPDATE_DISABLED
		await _host.get_tree().create_timer(interval).timeout
	view.render_target_update_mode=SubViewport.UPDATE_ONCE
	if _temporal:
		# The first opaque sample starts a new exposure even on a reused plate.
		_sample.modulate.a=1./(n+1.)
		_plate.render_target_update_mode=SubViewport.UPDATE_ONCE
	await RenderingServer.frame_post_draw
	count+=1

func develop()->Image:
	var image:=(_plate if _temporal else view).get_texture().get_image()
	if not image or image.is_empty():return null
	if image.get_size()!=_output:
		image.resize(_output.x,_output.y,Image.INTERPOLATE_LANCZOS)
	return image

func close():
	view.render_target_update_mode=SubViewport.UPDATE_DISABLED
	(_plate if _temporal else view).queue_free()
