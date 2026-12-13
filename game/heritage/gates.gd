extends Node3D
## Survey positions from gate.py and east.py converted from Blender Z-up.
## Inscription faces local +Z, increasing X runs left to right.
const EAST := deg_to_rad(146.762)
const NORTH_AT := Vector3(0.,0.,-32.)
const EAST_AT := Vector3(-1067.797+372.0*cos(EAST),0.,-1023.844-372.0*sin(EAST))
const NAMEPLATE := preload("res://heritage/strata.gdshader")
const SHADOW := preload("res://heritage/footing.gdshader")

func _init() -> void:
	var stone:=ShaderMaterial.new()
	stone.shader=NAMEPLATE
	stone.set_shader_parameter("mineral",preload("res://heritage/stone.res"))
	stone.set_shader_parameter("etch",preload("res://heritage/cuts.res"))
	for east in [false,true]:
		var slab:=MeshInstance3D.new()
		slab.name="EastGate" if east else "NorthwestGate"
		slab.position=EAST_AT if east else NORTH_AT
		slab.rotation.y=EAST+PI*.5 if east else 0.
		slab.mesh=preload("res://heritage/east.res") if east else preload("res://heritage/north.res")
		slab.material_override=stone
		slab.visibility_range_end=410.
		add_child(slab)
		var shade:=MeshInstance3D.new()
		shade.name="GroundContact"
		var plane:=PlaneMesh.new()
		plane.size=Vector2(18.7,6.05) if east else Vector2(11.,5.2)
		shade.mesh=plane
		shade.position.y=.022 if east else .243
		var material:=ShaderMaterial.new()
		material.shader=SHADOW
		material.set_shader_parameter("plinth",east)
		shade.material_override=material
		shade.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		shade.visibility_range_end=98.
		slab.add_child(shade)
