extends MeshInstance3D
## Millimetre-level street detail for the gate approach. No physics.
func _init() -> void:
	mesh=preload("res://heritage/works.res")
	var surface:=ShaderMaterial.new()
	surface.shader=preload("res://heritage/works.gdshader")
	surface.set_shader_parameter("grain",preload("res://heritage/stone.res"))
	surface.set_shader_parameter("foundry",preload("res://heritage/iron.res"))
	material_override=surface
	visibility_range_fade_mode=GeometryInstance3D.VISIBILITY_RANGE_FADE_SELF
	visibility_range_end_margin=43.
	visibility_range_end=187.0
	cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	# Physical edging and discreet repair marks are baked in 134 m sectors.
	var aging:=ShaderMaterial.new()
	aging.shader=preload("res://heritage/repairs.gdshader")
	aging.set_shader_parameter("grain",preload("res://heritage/stone.res"))
	var grade=preload("res://world/grade.gd")
	grade.prepare()
	for mat in [surface,aging]:mat.set_shader_parameter("grade",grade.chart)
	extra_cull_margin=8.5
	var streets:=preload("res://heritage/streets.scn").instantiate()
	for patch in streets.get_children():
		patch.extra_cull_margin=8.5
		patch.material_override=aging if String(patch.name).begins_with("Seal_") else surface
	add_child(streets)
