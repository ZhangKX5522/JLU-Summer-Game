extends Node3D
func _ready():
	var points=PackedVector3Array()
	for side in [-1,1]:
		var wing=[Vector3(0,0,-.164),Vector3(.038*side,0,-.077),Vector3(.18*side,.02,-.05),Vector3(.413*side,0,.13),Vector3(.16*side,.022,.024),Vector3(.025*side,0,.035),Vector3(.062*side,0,.162),Vector3(0,0,.121)]
		for i in [0,1,5,0,5,7,5,6,7,1,2,4,1,4,5,2,3,4]:points.append(wing[i])
	var data=[]
	data.resize(Mesh.ARRAY_MAX)
	data[Mesh.ARRAY_VERTEX]=points
	var mesh=ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,data)
	var mat=ShaderMaterial.new()
	mat.shader=preload("res://world/swifts.gdshader")
	mesh.surface_set_material(0,mat)
	var group=MultiMesh.new()
	group.transform_format=MultiMesh.TRANSFORM_3D
	group.use_custom_data=true
	group.mesh=mesh
	group.instance_count=12
	var rng=RandomNumberGenerator.new()
	rng.seed=431
	for i in group.instance_count:
		group.set_instance_transform(i,Transform3D.IDENTITY)
		group.set_instance_custom_data(i,Color(rng.randf_range(0,TAU),rng.randf(),rng.randf(),rng.randf()))
	group.custom_aabb=AABB(Vector3(-51,-5,-43),Vector3(102,19,86))
	for p in [Vector3(0,24,-138),Vector3(69,9,-717),Vector3(-1066,13,-1023),Vector3(-326,18,-720),Vector3(5,19,-420)]:
		var flock=MultiMeshInstance3D.new()
		flock.multimesh=group
		flock.cast_shadow=0
		flock.position=p
		flock.visibility_range_end=245.
		add_child(flock)
