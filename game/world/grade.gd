extends RefCounted
## One shared, metre-spaced height datum. The local survey still records
## small paving steps, soil and kerb heights relative to this surface.
const W=1153
const H=833
static var values:PackedFloat32Array
static var chart:ImageTexture

static func prepare():
	if chart:return
	var bytes=FileAccess.get_file_as_bytes("res://world/grade.jlu").decompress(W*H*4,FileAccess.COMPRESSION_DEFLATE)
	assert(bytes.size()==W*H*4)
	values=bytes.to_float32_array()
	chart=ImageTexture.create_from_image(Image.create_from_data(W,H,false,Image.FORMAT_RF,bytes))

static func at(p:Vector3)->float:
	var x=p.x+704.
	var y=128.-p.z
	if x<=0 or y<=0 or x>=W-1 or y>=H-1:return 0.
	if values.is_empty():prepare()
	var i=floori(x)
	var j=floori(y)
	var k=j*W+i
	return lerpf(lerpf(values[k],values[k+1],x-i),lerpf(values[k+W],values[k+W+1],x-i),y-j)
