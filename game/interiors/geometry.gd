extends Node3D
## Binary counterpart of source/interiors/rooms.py. One file per room, one
## draw batch per material and primitive profile, no campus mesh dependencies.
const FINISHES=["paint","wood","metal","tile","glow","cloth","glass","seal"]
const CN=preload("res://ui/han.ttf")
var data:Dictionary
var _bytes:PackedByteArray
var _cursor:int
var clocks:Array[Label3D]=[]
var bounds:AABB

func read_file(id:String)->bool:
	var blob:=FileAccess.get_file_as_bytes("res://interiors/"+id+".jlu")
	if blob.size()<8 or blob.slice(0,4).get_string_from_ascii()!="JIR3":return false
	var size:=blob.decode_u32(4)
	if size>32*1024*1024:return false
	_bytes=blob.slice(8).decompress(size,FileAccess.COMPRESSION_DEFLATE)
	if _bytes.size()!=size:return false
	_cursor=_bytes.find(10)+1
	if _cursor<2:return false
	var head=JSON.parse_string(_bytes.slice(0,_cursor).get_string_from_utf8())
	if not head is Dictionary or not head.has_all(["groups","views","labels","blocks","door","extra_exits","fov"]):return false
	data=head
	var length:=_cursor
	for row in data.groups:
		if row[0] not in FINISHES:return false
		length+=int(row[2])*64
	return length==size and data.views.size()>=3

func _ready():
	var physics:=StaticBody3D.new()
	add_child(physics)
	for b in data.blocks:
		var shape:=BoxShape3D.new()
		shape.size=Vector3(b[3],b[4],b[5])
		var wall:=CollisionShape3D.new()
		wall.shape=shape
		wall.position=Vector3(b[0],b[1],b[2])
		wall.rotation.y=b[6]
		physics.add_child(wall)
		bounds=bounds.merge(wall.transform*AABB(-shape.size*.5,shape.size))
	for row in data.groups:
		var end:=_cursor+int(row[2])*64
		_batch(row[0],int(row[1]),_bytes.slice(_cursor,end).to_float32_array())
		_cursor=end
	_bytes.clear()
	for tag in data.labels:
		var label:=Label3D.new()
		label.font=CN
		label.font_size=96
		label.pixel_size=tag[4]/86.
		label.outline_size=0
		label.modulate=Color(tag[5])
		label.text=tag[0]
		label.position=Vector3(tag[1],tag[2],tag[3])
		label.rotation.y=tag[6]
		label.double_sided=false
		label.texture_filter=BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
		if label.text=="00:00:00":clocks.append(label)
		add_child(label)

func _batch(surface:String,sides:int,buffer:PackedFloat32Array):
	var mesh:PrimitiveMesh
	if surface=="seal":
		mesh=QuadMesh.new()
	elif sides==0:
		mesh=BoxMesh.new()
	else:
		var cylinder:=CylinderMesh.new()
		cylinder.radial_segments=sides
		cylinder.rings=0
		cylinder.height=1.
		mesh=cylinder
	var node:=MultiMeshInstance3D.new()
	var mm:=MultiMesh.new()
	mm.transform_format=MultiMesh.TRANSFORM_3D
	mm.use_colors=true
	mm.mesh=mesh
	mm.instance_count=buffer.size()/16
	mm.buffer=buffer
	node.multimesh=mm
	if surface=="seal":
		# A single mipmapped mask serves both the pale wall inlays and dark
		# ink on fabric. Keep this resource out of rooms without an emblem.
		var ink:=ShaderMaterial.new()
		ink.shader=preload("res://interiors/seal.gdshader")
		ink.set_shader_parameter("emblem",load("res://interiors/jlu-seal.svg"))
		mesh.material=ink
		node.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	elif surface=="glass":
		var pane:=StandardMaterial3D.new()
		pane.vertex_color_use_as_albedo=true
		pane.transparency=BaseMaterial3D.TRANSPARENCY_ALPHA
		pane.albedo_color.a=.2
		pane.roughness=.17
		mesh.material=pane
		node.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	else:
		var mat:=ShaderMaterial.new()
		mat.shader=preload("res://interiors/material.gdshader")
		mat.set_shader_parameter("surface",FINISHES.find(surface))
		mesh.material=mat
		if surface=="glow":node.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(node)
