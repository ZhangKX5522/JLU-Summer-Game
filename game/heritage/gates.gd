extends Node3D
## East gate and its raised lettering now share the district geometry.
const NORTH_AT := Vector3(0.,0.,-32.)
const NAMEPLATE := preload("res://heritage/strata.gdshader")
const SHADOW := preload("res://heritage/footing.gdshader")

var fountain=preload("res://heritage/mayflower.gd").new()

func _init() -> void:
	var stone:=ShaderMaterial.new()
	stone.shader=NAMEPLATE
	stone.set_shader_parameter("mineral",preload("res://heritage/stone.res"))
	stone.set_shader_parameter("etch",preload("res://heritage/cuts.res"))
	var slab:=MeshInstance3D.new()
	slab.name="NorthwestGate"
	slab.position=NORTH_AT
	slab.mesh=preload("res://heritage/north.res")
	slab.material_override=stone
	slab.visibility_range_end=0.
	add_child(slab)
	var shade:=MeshInstance3D.new()
	shade.name="GroundContact"
	var plane:=PlaneMesh.new()
	plane.size=Vector2(11.,5.2)
	shade.mesh=plane
	shade.position.y=.243
	var material:=ShaderMaterial.new()
	material.shader=SHADOW
	material.set_shader_parameter("plinth",false)
	shade.material_override=material
	shade.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	shade.visibility_range_end=112.
	shade.visibility_range_end_margin=29.
	shade.visibility_range_fade_mode=GeometryInstance3D.VISIBILITY_RANGE_FADE_SELF
	slab.add_child(shade)
	add_child(fountain)
