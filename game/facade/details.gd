extends Node3D
## Decorative batches only. The district owns all building geometry and collision.
func _ready() -> void:
	var trim:=ShaderMaterial.new()
	trim.shader=preload("res://facade/trim.gdshader")
	for batch in [
		preload("res://facade/portico.res"),
		preload("res://facade/library.res"),
		preload("res://facade/jingxin.res"),
		preload("res://facade/west.res"),
		preload("res://facade/east.res"),
		preload("res://facade/central.res"),
		preload("res://facade/rixin.res"),
		preload("res://facade/yifu.res"),
		preload("res://facade/yifu_library.res"),
		preload("res://facade/lakeside.res"),
		preload("res://facade/tang.res")
	]:
		var model:=MeshInstance3D.new()
		model.mesh=batch
		model.position.y=preload("res://world/grade.gd").at(batch.get_aabb().get_center())
		model.name=batch.resource_path.get_file().get_basename()
		model.material_override=trim
		model.visibility_range_end=176.
		model.visibility_range_end_margin=11.
		add_child(model)
	# Soft local spill from wall lanterns in the shade of each entrance.
	for pos in [Vector3(-4.18,4.32,-182.93),Vector3(4.18,4.32,-182.93),
			Vector3(113.18,2.63,-825.477),Vector3(118.85,2.63,-821.462)]:
		var halo:=OmniLight3D.new()
		halo.position=pos+Vector3.UP*preload("res://world/grade.gd").at(pos)
		halo.light_color=Color("ffc279")
		halo.light_energy=.81
		halo.omni_range=2.28
		halo.omni_attenuation=1.72
		halo.light_specular=.14
		halo.distance_fade_enabled=true
		halo.distance_fade_begin=29.
		halo.distance_fade_length=21.
		add_child(halo)
