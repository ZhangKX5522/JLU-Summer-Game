extends Node3D
## A few leaves per streamed crown. Position and animation use the tree's
## world position as the seed, so moving the camera never resets a flight.
const COUNT:=11
var _groups:={}
var _material:=ShaderMaterial.new()
var _mesh:ArrayMesh

func _ready():
	visible=false
	_material.shader=preload("res://nature/drifting.gdshader")
	var surface:=SurfaceTool.new()
	surface.begin(Mesh.PRIMITIVE_TRIANGLES)
	for j in 6:
		for t in [Vector2(-1,0),Vector2(-1,1),Vector2(1,0),Vector2(1,0),Vector2(-1,1),Vector2(1,1)]:
			var f:float=(j+t.y)/6.
			var width:=pow(maxf(.0,sin(f*PI)),.75)*.029
			surface.set_uv(Vector2(t.x*.5+.5,f))
			surface.add_vertex(Vector3(t.x*width,.016*f*f+.005*t.x*sin(f*3.2),.107*(f-.5)))
	surface.generate_normals()
	_mesh=surface.commit()

func update_sector(origin:Vector3,nearby:Array):
	if nearby.is_empty():
		if _groups.has(origin):
			_groups[origin].queue_free()
			_groups.erase(origin)
		return
	var node:=_groups.get(origin) as MultiMeshInstance3D
	if not node:
		node=MultiMeshInstance3D.new()
		node.position=origin
		node.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		node.material_override=_material
		node.multimesh=MultiMesh.new()
		node.multimesh.transform_format=MultiMesh.TRANSFORM_3D
		node.multimesh.use_custom_data=true
		node.multimesh.mesh=_mesh
		node.extra_cull_margin=17.
		add_child(node)
		_groups[origin]=node
	var mm:=node.multimesh
	if mm.instance_count<COUNT*nearby.size():mm.instance_count=COUNT*(nearby.size()+3)
	mm.visible_instance_count=COUNT*nearby.size()
	var index:=0
	for tree in nearby:
		var p:Vector3=tree.t.origin
		var tr:=Transform3D(Basis.IDENTITY,p-origin)
		var scale3:Vector3=tree.t.basis.get_scale()
		for k in COUNT:
			mm.set_instance_transform(index,tr)
			mm.set_instance_custom_data(index,Color(scale3.x,scale3.y,tree.form,float(k)))
			index+=1
