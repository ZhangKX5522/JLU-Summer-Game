extends RefCounted
## Small display-referred colour cubes. Installed after tone mapping, so the
## live scene, the still viewport and every frame of a reel use the same stock.
const NAMES:=["原色","春信","琥珀","青岚","蓝调","银盐"]
const HINTS:=[
	"保留校园原有的色彩和反差。",
	"柔和高光与浅粉白，适合花树和晨雾。",
	"深青阴影和琥珀高光，适合秋叶与夕阳。",
	"压低红色，提亮青绿，适合雨后的树林。",
	"冷蓝阴影保留灯火暖色，适合入夜拍摄。",
	"黑白影调与轻微暖白，突出建筑的线条。"]
const EDGE:=17
var cache:Dictionary={}

func get_stock(id:int,kelvin:=5600)->ImageTexture3D:
	if id<0 or id>=NAMES.size():return null
	var key:=10*kelvin+id
	if cache.has(key):return cache[key]
	var warm:=float(kelvin-5600)/2800.
	var gain:=Vector3(1.+warm*.1,1.-absf(warm)*.013,1.-warm*.14)
	var data:Array[Image]=[]
	for z in EDGE:
		var layer:=Image.create(EDGE,EDGE,false,Image.FORMAT_RGBA8)
		for y in EDGE:
			for x in EDGE:
				var rgb:=grade(id,(Vector3(x,y,z)/(EDGE-1.))*gain)
				layer.set_pixel(x,y,Color(rgb.x,rgb.y,rgb.z))
		data.append(layer)
	var cube:=ImageTexture3D.new()
	if cube.create(Image.FORMAT_RGBA8,EDGE,EDGE,EDGE,false,data)!=OK:
		return null
	if cache.size()>=24:cache.erase(cache.keys().front())
	cache[key]=cube
	return cube

static func grade(id:int,rgb:Vector3)->Vector3:
	var y:=rgb.dot(Vector3(.237,.677,.086))
	var grey:=Vector3.ONE*y
	var low:=1.-smoothstep(.06,.56,y)
	var high:=smoothstep(.42,.91,y)
	var mid:=1.-high-low
	match id:
		1:
			rgb=grey.lerp(rgb,.89)*.93+Vector3(.058,.047,.045)
			rgb+=Vector3(.058,.021,.034)*mid+Vector3(.018,.009,.015)*high
		2:
			rgb=grey.lerp(rgb,1.06)*1.025-Vector3.ONE*.013
			rgb+=Vector3(.016,.052,.056)*low+Vector3(.061,.012,-.043)*mid+Vector3(.026,-.006,-.066)*high
		3:
			rgb=grey.lerp(rgb,.786)
			rgb+=Vector3(.017,.049,.049)*low+Vector3(-.055,.061,.026)*mid+Vector3(.015,.025,-.018)*high
		4:
			var amber:=smoothstep(.05,.42,rgb.x-rgb.z)
			var cool:=rgb*Vector3(.875,.966,1.07)+Vector3(.005,.018,.039)
			rgb=cool.lerp(rgb*Vector3(1.08,.967,.891),amber)
		5:
			rgb=Vector3(.998,.987,.972)*(.026+.95*lerpf(y,smoothstep(.0,1.,y),.37))
	return rgb.clamp(Vector3.ZERO,Vector3.ONE)
