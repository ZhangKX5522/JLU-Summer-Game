extends MultiMeshInstance3D
## Billboard geometry is displaced on the GPU. The box follows the eye, but
## particles wrap in world space, so the photographer can fly through them.
func _ready():
	var streaks:=MultiMesh.new()
	streaks.transform_format=MultiMesh.TRANSFORM_3D
	streaks.use_custom_data=true
	streaks.mesh=QuadMesh.new()
	streaks.instance_count=18800
	var rng:=RandomNumberGenerator.new()
	rng.seed=2813
	for i in streaks.instance_count:
		streaks.set_instance_transform(i,Transform3D.IDENTITY)
		streaks.set_instance_custom_data(i,Color(rng.randf(),rng.randf(),rng.randf(),rng.randf()))
	streaks.custom_aabb=AABB(Vector3(-19,-12,-19),Vector3(38,24,38))
	multimesh=streaks
	cast_shadow=SHADOW_CASTING_SETTING_OFF
	var material:=ShaderMaterial.new()
	material.shader=preload("res://world/precipitation.gdshader")
	material.render_priority=3
	material_override=material
