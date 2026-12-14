extends Node3D
## Three instanced particle passes and a wet-stone reflection. Per-particle
## motion runs on the GPU. Coordinates match tools/align_may.py.
const SPRAY=preload("res://heritage/jet.gdshader")
const WET=preload("res://heritage/sheet.gdshader")
const COUNTS=[1,8,24,80]
const WEIGHTS=[[4,2,1,1],[92,39,31,8],[6,2,2,1]]
const RANGE=[228.,85.,144.]

func _init():
	position=Vector3(-1067.797,0.,-1023.844)
	rotation.y=deg_to_rad(146.762)
	var rng=RandomNumberGenerator.new()
	rng.seed=231906
	for mode in 3:
		var template=PlaneMesh.new()
		template.size=Vector2.ONE
		template.orientation=PlaneMesh.FACE_Z
		template.subdivide_depth=29 if mode==0 else 0
		var instances=MultiMesh.new()
		instances.mesh=template
		instances.transform_format=MultiMesh.TRANSFORM_3D
		instances.use_custom_data=true
		var n=0
		for ring in 4:n+=COUNTS[ring]*WEIGHTS[mode][ring]
		instances.instance_count=n
		var index=0
		for ring in 4:
			for i in COUNTS[ring]:
				for j in WEIGHTS[mode][ring]:
					var a=i*TAU/COUNTS[ring]
					instances.set_instance_transform(index,Transform3D.IDENTITY)
					instances.set_instance_custom_data(index,Color(a,ring,rng.randf(),rng.randf()))
					index+=1
		var particles=MultiMeshInstance3D.new()
		particles.multimesh=instances
		particles.custom_aabb=AABB(Vector3(-14,0,-14),Vector3(28,16,28))
		var mat=ShaderMaterial.new()
		mat.shader=SPRAY
		mat.set_shader_parameter("mode",mode)
		mat.render_priority=2-mode
		particles.material_override=mat
		particles.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		particles.visibility_range_end=RANGE[mode]
		particles.visibility_range_end_margin=24.
		particles.visibility_range_fade_mode=GeometryInstance3D.VISIBILITY_RANGE_FADE_SELF
		add_child(particles)
	var apron=MeshInstance3D.new()
	var floor_plane=PlaneMesh.new()
	floor_plane.size=Vector2(29,29)
	apron.mesh=floor_plane
	apron.position.y=.229
	apron.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var water=ShaderMaterial.new()
	water.shader=WET
	water.set_shader_parameter("skytex",preload("res://world/sunset.hdr"))
	water.render_priority=-1
	apron.material_override=water
	apron.visibility_range_end=147.
	apron.visibility_range_end_margin=32.
	apron.visibility_range_fade_mode=GeometryInstance3D.VISIBILITY_RANGE_FADE_SELF
	add_child(apron)
