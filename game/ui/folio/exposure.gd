extends RefCounted
## A shutter-only semantic pass. Reconstruct visible surfaces from the same
## lens's depth attachment. Alpha-tested leaves and occluding walls count.
const Sites=preload("res://ui/folio/sites.gd")
const MASK=preload("res://ui/folio/visible.gdshader")
const LAYER=20
var proof:=""
func identify(game,image:Image)->Array:
	var cam:Camera3D=game.cam
	var frame=cam.get_viewport().get_visible_rect().size
	var queue=[]
	for i in Sites.PLACES.size():
		var site=Sites.PLACES[i]
		var centre:Vector3=site[3]
		if cam.is_position_behind(centre):continue
		var uv=cam.unproject_position(centre)/frame
		if not Rect2(.04,.04,.92,.92).has_point(uv):continue
		var extent:Vector3=site[4]
		var distance=cam.global_position.distance_to(centre)
		var coverage=extent.length()/(maxf(distance,.01)*tan(deg_to_rad(cam.fov)*.5))
		if coverage<.105 or coverage>5.:continue
		queue.append(i)
	if queue.is_empty():return []
	var view=SubViewport.new()
	view.size=Vector2i(roundi(128.*image.get_width()/image.get_height()),128)
	view.world_3d=game.get_world_3d()
	view.render_target_update_mode=SubViewport.UPDATE_DISABLED
	game.add_child(view)
	var lens=Camera3D.new()
	lens.environment=Environment.new()
	lens.near=cam.near
	lens.far=cam.far
	lens.fov=cam.fov
	view.add_child(lens)
	lens.global_transform=cam.global_transform
	lens.current=true
	var quad=MeshInstance3D.new()
	quad.mesh=QuadMesh.new()
	quad.mesh.size=Vector2(2,2)
	quad.layers=1<<(LAYER-1)
	quad.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	quad.ignore_occlusion_culling=true
	quad.extra_cull_margin=4096.
	var material=ShaderMaterial.new()
	material.shader=MASK
	material.render_priority=127
	quad.material_override=material
	var prev=cam.get_cull_mask_value(LAYER)
	cam.set_cull_mask_value(LAYER,false)
	lens.add_child(quad)
	quad.position.z=-1.
	var centres=PackedVector4Array()
	var spans=PackedVector3Array()
	centres.resize(Sites.PLACES.size())
	spans.resize(Sites.PLACES.size())
	for j in queue.size():
		var site=Sites.PLACES[queue[j]]
		var c=site[3]
		centres[j]=Vector4(c.x,c.y,c.z,site[5])
		spans[j]=site[4]
	material.set_shader_parameter("centres",centres)
	material.set_shader_parameter("spans",spans)
	material.set_shader_parameter("count",queue.size())
	view.render_target_update_mode=SubViewport.UPDATE_ONCE
	await RenderingServer.frame_post_draw
	var mask=view.get_texture().get_image()
	quad.hide()
	view.queue_free()
	cam.set_cull_mask_value(LAYER,prev)
	if not mask or mask.is_empty():return []
	if not proof.is_empty():mask.save_png(proof+".png")
	return _readable(queue,mask,image)

class Sample:
	var bounds:Rect2i
	var pixels:=0
	var central:=0
	var min_light:=1.
	var max_light:=0.

func _readable(queue:Array,mask:Image,photo:Image)->Array:
	var dim=mask.get_size()
	var core=Rect2i(dim/6,dim*2/3)
	var scale_px=Vector2(photo.get_size())/Vector2(dim)
	var coverage:Dictionary={}
	for y in dim.y:
		for x in dim.x:
			var rgb=mask.get_pixel(x,y)
			var i=roundi(rgb.r*2.)+3*roundi(rgb.g*2.)+9*roundi(rgb.b*2.)-1
			if i<0 or i>=queue.size():continue
			var id=queue[i]
			var p=Vector2i(x,y)
			if not coverage.has(id):
				coverage[id]=Sample.new()
				coverage[id].bounds=Rect2i(p,Vector2i.ONE)
			var a:Sample=coverage[id]
			a.bounds=a.bounds.expand(p)
			a.pixels+=1
			if core.has_point(p):a.central+=1
			var px=Vector2i((Vector2(p)+Vector2(.5,.5))*scale_px)
			var light=photo.get_pixelv(px).get_luminance()
			a.min_light=minf(a.min_light,light)
			a.max_light=maxf(a.max_light,light)
	var result=[]
	for id in coverage:
		var a:Sample=coverage[id]
		var span=Vector2(a.bounds.size)/Vector2(dim)
		var area=a.pixels/float(dim.x*dim.y)
		if not proof.is_empty():print(id," pixels ",snappedf(area,.001)," span ",span," contrast ",snappedf(a.max_light-a.min_light,.01))
		# A distant roof, an extreme crop or a blank exposure cannot sign a page.
		if area>.012 and area<.94 and a.central>a.pixels*.13 and span.x>.073 and span.y>.073 and a.max_light-a.min_light>.065:
			result.append(id)
	return result
