extends Node3D
## A short custom wooden rest area fitted to the existing path at Qing Lake.
const CENTER=Vector3(54.1,0,-785.9)
const ANGLE=-.41
const AXIS=Basis(Vector3.UP,ANGLE)
var rail=StandardMaterial3D.new()
var end=StandardMaterial3D.new()
var oak=ShaderMaterial.new()
func _ready():
	transform=Transform3D(AXIS,CENTER)
	rail.albedo_color=Color("333c3b")
	rail.roughness=.32
	rail.metallic=.62
	end.albedo_color=Color("915330")
	end.roughness=.47
	oak.shader=preload("res://world/pier.gdshader")
	oak.set_shader_parameter("fibre",preload("res://nature/trunk.jpg"))
	block(Vector3(0,.067,0),Vector3(18.,.212,6.),oak)
	for side in [-1,1]:
		block(Vector3(0,.135,side*3.),Vector3(18.09,.085,.14),end)
		block(Vector3(9.*side,.135,0),Vector3(.14,.085,6.14),end)
	# A low handrail follows the water side with exposed timber ends.
	for x in range(-8,9,2):
		block(Vector3(x,.493,2.864),Vector3(.076,.66,.084),rail)
		block(Vector3(x,.216,2.864),Vector3(.141,.086,.15),rail)
	block(Vector3(0,.84,2.864),Vector3(16.45,.068,.118),end)
	for y in [.34,.54,.733]:block(Vector3(0,y,2.864),Vector3(16.,.015,.015),rail)
	var body=StaticBody3D.new()
	var col=CollisionShape3D.new()
	col.shape=BoxShape3D.new()
	col.shape.size=Vector3(16.44,.83,.11)
	col.position=Vector3(0,.47,2.864)
	body.add_child(col)
	add_child(body)
func block(p:Vector3,d:Vector3,mat:Material):
	var instance=MeshInstance3D.new()
	var mesh=BoxMesh.new()
	mesh.size=d
	instance.mesh=mesh
	instance.position=p
	instance.material_override=mat
	instance.visibility_range_end=173.
	add_child(instance)
