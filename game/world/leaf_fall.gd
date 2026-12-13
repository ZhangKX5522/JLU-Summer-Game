extends Node3D
## Small windrows near the road edge. Visibility range includes cell radius.
func _ready():
	var mesh=ArrayMesh.new()
	var m=SurfaceTool.new()
	m.begin(Mesh.PRIMITIVE_TRIANGLES)
	m.set_smooth_group(-1)
	for sign_x in [-1.,1.]:
		var last=Vector3.ZERO
		var mid=Vector3.ZERO
		for j in 6:
			var u=(j+1.)/6.
			var x=sign_x*.251*sin(pow(u,.84)*PI)
			var center=Vector3(0,.049*sin(u*PI),u)
			var edge=Vector3(x,.027*(1.+sin(4.*u+sign_x))+.062*u*u,u)
			if j>0:
				for p in [last,mid,edge]:m.add_vertex(p)
			if j<5:
				for p in [mid,center,edge]:m.add_vertex(p)
			last=edge
			mid=center
	m.generate_normals()
	m.commit(mesh)
	var mat=StandardMaterial3D.new()
	mat.cull_mode=BaseMaterial3D.CULL_DISABLED
	mat.vertex_color_use_as_albedo=true
	mat.vertex_color_is_srgb=true
	mat.roughness=.93
	mesh.surface_set_material(0,mat)
	var stream=FileAccess.open("res://world/litter.jlu",FileAccess.READ)
	for i in stream.get_32():
		var node=MultiMeshInstance3D.new()
		node.position=Vector3(stream.get_float(),0,stream.get_float())
		var batch=MultiMesh.new()
		batch.mesh=mesh
		batch.transform_format=MultiMesh.TRANSFORM_3D
		batch.use_colors=true
		batch.instance_count=stream.get_32()
		var buf=stream.get_buffer(batch.instance_count*64).to_float32_array()
		for j in range(0,buf.size(),16):
			buf[j+7]+=preload("res://world/grade.gd").at(node.position+Vector3(buf[j+3],0,buf[j+11]))
		batch.buffer=buf
		node.multimesh=batch
		node.visibility_range_end=59.
		node.visibility_range_end_margin=2.
		node.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(node)
	stream.close()
