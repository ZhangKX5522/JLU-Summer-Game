extends Node3D
## Low understory, beds and shoreline. MultiMesh buffers are built offline.
## Small 40/56 m blocks are culled independently in Godot's visibility pass.
const DISSOLVE_END := [124.,45.,45.,83.,104.]
const SITE_BANK := preload("res://nature/garden.res")
const CANOPY := preload("res://nature/groundcover.gdshader")
const FLOWER := preload("res://nature/zinnia.png")
const LEAVES := preload("res://nature/spray.png")

func _ready() -> void:
	var shapes: Array = SITE_BANK.get_meta("templates")
	var blocks: Array = SITE_BANK.get_meta("sectors")
	var host := get_parent().get_parent()
	var town = host.get("town") if host and "town" in host else null
	if town != null and not town.has_method("rise"):town = null
	var foliage := ShaderMaterial.new()
	foliage.shader = CANOPY
	foliage.set_shader_parameter("sprays",LEAVES)
	foliage.set_shader_parameter("blossom",FLOWER)
	var reeds := ShaderMaterial.new()
	reeds.shader = preload("res://nature/reeds.gdshader")
	reeds.set_shader_parameter("spires",preload("res://nature/sedge.png"))
	for row: Array in blocks:
		var kind: int = row[0]
		var data: PackedFloat32Array = row[2]
		var footprint:=AABB(Vector3(data[3],data[7],data[11]),Vector3.ZERO)
		if town != null:
			# Shared packed resources must remain immutable across scene reloads.
			data = data.duplicate()
			var anchor: Vector3 = row[1]
			for j in range(0,data.size(),16):
				var p := anchor+Vector3(data[j+3],data[j+7],data[j+11])
				data[j+7] += town.rise(p)
				footprint=footprint.expand(Vector3(data[j+3],data[j+7],data[j+11]))
		var plants := MultiMesh.new()
		plants.transform_format = MultiMesh.TRANSFORM_3D
		plants.use_custom_data = true
		plants.mesh = shapes[kind]
		plants.instance_count = data.size() >> 4
		plants.buffer = data
		var bed := MultiMeshInstance3D.new()
		bed.position = row[1]
		bed.multimesh = plants
		bed.material_override = reeds if kind == 4 else foliage
		bed.extra_cull_margin = .25
		# This bound contains the entire shader dissolve plus the patch
		# radius. Account for a camera above the scene as well.
		# Use a known centre for the culler and keep the entire wind envelope.
		# Every vertex in each of these five templates shares one fade range.
		var bounds:=plants.get_aabb().merge(footprint).grow(.95)
		bed.custom_aabb=bounds
		bed.visibility_range_end=DISSOLVE_END[kind]+bounds.size.length()*.5+2.
		bed.visibility_range_end_margin=1.
		if kind != 0:bed.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(bed)
