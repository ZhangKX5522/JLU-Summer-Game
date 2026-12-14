extends RefCounted
## Sparse 4 m cells over the actual walking faces. The coarse district
## survey still handles open ground, water and the building exclusions.
const Grade=preload("res://world/grade.gd")
var keys:PackedInt32Array
var first:PackedInt32Array
var ids:PackedInt32Array
var triangles:PackedFloat32Array

func prepare():
	var f:=FileAccess.open("res://world/footways.jlu",FileAccess.READ)
	var size:=f.get_32()
	var data:=f.get_buffer(f.get_length()-4).decompress(size,FileAccess.COMPRESSION_DEFLATE)
	f.close()
	assert(data.size()==size)
	var cells:=data.decode_u32(0)
	var items:=data.decode_u32(4)
	var faces:=data.decode_u32(8)
	var pos:=12
	keys=data.slice(pos,pos+cells*4).to_int32_array()
	pos+=cells*4
	first=data.slice(pos,pos+(cells+1)*4).to_int32_array()
	pos+=(cells+1)*4
	ids=data.slice(pos,pos+items*4).to_int32_array()
	pos+=items*4
	triangles=data.slice(pos).to_float32_array()
	assert(triangles.size()==faces*10 and first[cells]==items)

func sample(p:Vector3)->Vector2:
	var key:=floori(p.x*.25)*2048+floori(p.z*.25)
	var cell:=keys.bsearch(key)
	if cell==keys.size() or keys[cell]!=key:return Vector2.ZERO
	var best:=-INF
	var kind:=0
	for index in range(first[cell],first[cell+1]):
		var i:=ids[index]*10
		var x:=triangles[i]
		var y:=triangles[i+1]
		var ux:=triangles[i+3]-x
		var uy:=triangles[i+4]-y
		var vx:=triangles[i+6]-x
		var vy:=triangles[i+7]-y
		var det:=ux*vy-uy*vx
		if absf(det)<.0000001:continue
		var a:=((p.x-x)*vy-(p.z-y)*vx)/det
		if a<-.000015 or a>1.000015:continue
		var b:=((p.z-y)*ux-(p.x-x)*uy)/det
		if b<-.000015 or a+b>1.000015:continue
		var z:=triangles[i+2]*(1.-a-b)+triangles[i+5]*a+triangles[i+8]*b
		var k:=int(triangles[i+9])
		if k==6:z-=Grade.at(p)
		if z>best:
			best=z
			kind=k
	if not kind:return Vector2.ZERO
	return Vector2(best+.012+Grade.at(p),2 if kind==2 else 3)
