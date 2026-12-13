extends SceneTree
const Gates := preload("res://heritage/gates.gd")
var errors := 0

func verify(test: bool, label: String) -> void:
	if not test:
		errors += 1
		push_error(label)

func _initialize() -> void:
	var gates := Gates.new()
	for x in [false,true]:
		var slab: MeshInstance3D = gates.get_child(int(x))
		var data := slab.mesh.surface_get_arrays(0)
		var verts: PackedVector3Array = data[Mesh.ARRAY_VERTEX]
		var ids: PackedInt32Array = data[Mesh.ARRAY_INDEX]
		var normal: PackedVector3Array = data[Mesh.ARRAY_NORMAL]
		var uv: PackedVector2Array = data[Mesh.ARRAY_TEX_UV]
		var contact := 0.625 if x else 1.11
		var carved := 0
		var degenerate := 0
		var wind := 0
		for i in verts.size():
			if uv[i].x == 0. and verts[i].z < contact-.005:
				carved += 1
		for i in range(0,ids.size(),3):
			var a := ids[i]
			var b := ids[i+1]
			var c := ids[i+2]
			var cross := (verts[c]-verts[a]).cross(verts[b]-verts[a])
			if cross.length_squared() < 1.e-14:
				degenerate += 1
			if cross.dot(normal[a]+normal[b]+normal[c]) < 0.:
				wind += 1
		verify(carved > 500, "Missing inscription")
		verify(degenerate == 0, "Degenerate triangles")
		verify(wind == 0, "Flipped triangles")
		var t := slab.transform
		var outward := Vector3(cos(Gates.EAST),0,-sin(Gates.EAST)) if x else Vector3.BACK
		verify(t.basis.z.distance_to(outward) < .0001,"Front orientation")
		verify(t.basis.x.distance_to(Vector3.UP.cross(outward)) < .0001,"Text reading order")
		print(slab.name," origin ",t.origin," front ",t.basis.z," engraved vertices ",carved," degenerate ",degenerate," inverted ",wind)
	gates.free()
	quit(1 if errors else 0)
