extends SceneTree
## Generate the seasonal spray cutouts in the same 4x4 layout as spray.png.
## The six winter silhouettes are projections of the actual tree meshes.
## godot --headless --path game --script ../tools/nature/phenology.gd
const S:=512
var atlas:=Image.create(4*S,4*S,false,Image.FORMAT_RGBA8)
var offset:=Vector2i.ZERO
var rng:=RandomNumberGenerator.new()
var buds:Array[Vector2]=[]
func random(a:float,b:float)->float:return rng.randf_range(a,b)
func slot(n:int):
	offset=Vector2i(n%4,n>>2)*S

func dot_at(p:Vector2,r:float,c:Color):
	var q:=Vector2i(p.round())
	var n:=ceili(r)
	for x in range(-n,n+1):
		for y in range(-n,n+1):
			if x*x+y*y>r*r:continue
			var t:=q+Vector2i(x,y)
			if mini(t.x,t.y)>4 and maxi(t.x,t.y)<S-4:
				atlas.set_pixelv(offset+t,c)

func line(a:Vector2,b:Vector2,r:float,c:Color):
	var n:=ceili((b-a).length())
	for j in n+1:dot_at(a.lerp(b,float(j)/maxi(1,n)),r,c)

func flower(p:Vector2,size:float,variety:int):
	var start:=random(-PI,PI)
	var tilt:=random(.51,1.)
	var base:Color=[Color("ffe7ea"),Color("ffbfce"),Color("ffdeed"),Color("ffa6be")][variety]
	var pink:=Color("d03c72")
	if size<6.:
		dot_at(p,size*.85,base.lerp(pink,.48))
		dot_at(p+Vector2(-.9,-1.4),size*.59,base)
		return
	for i in 5:
		var a:=start+TAU*i/5.+random(-.13,.13)
		var u:=Vector2(cos(a),sin(a)*tilt)
		var v:=Vector2(-sin(a),cos(a)*tilt)
		var col:=base.lerp(pink,random(.01,.24))
		var n:=ceili(size)
		for j in n:
			var t:=float(j)/size
			var w:=size*.43*pow(sin(t*PI),.56)*(.68+t*.57)
			var at:=p+u*j+v*w*.27*t
			var ink:=col.lerp(pink,(1.-t)*(1.-t)*.77)
			line(at-v*w,at+v*w,.77,ink)
			if j>1:dot_at(at-v*w,1.,ink.lerp(Color.WHITE,.34))
	dot_at(p,1.87,Color("b23849"))
	for i in 5:
		var a:=start+i*2.39
		var tip:=p+Vector2(cos(a),sin(a)*tilt)*size*random(.19,.39)
		line(p,tip,.75,Color("ffe1c7"))
		dot_at(tip,1.11,Color("ffd07d"))

func twig(a:Vector2,b:Vector2,depth:int):
	var u:=b-a
	var normal:=u.orthogonal().normalized()
	var last:=a
	for i in 7:
		var t:=(i+1)/7.
		var p:=a+u*t+normal*random(-.026,.026)*u.length()
		line(last,p,maxf(.82,(3.-depth)*(1.-t*.57)),Color("624033").lerp(Color("a97a52"),random(.0,.31)))
		last=p
		if depth==2:
			buds.append(p)
		elif i>0:
			var side:=1. if i%2 else -1.
			var v:=u.rotated(random(.39,1.11)*side)*random(.27,.53)*(1.-.42*t)
			if depth==1:buds.append(p)
			twig(p,p+v,depth+1)

func shoots(n:int):
	slot(n)
	buds.clear()
	var foot:=Vector2(256,505)
	twig(foot,Vector2(random(210,300),46),0)
	for sign_x in [-1.,1.]:
		twig(foot,Vector2(256+sign_x*192,275),1)
	if n<4:
		for p in buds:
			if rng.randf()>.37:flower(p,random(3.0,13.8),n)
	else:
		for p in buds:
			if rng.randf()>.58:dot_at(p,1.3,Color("aa663a"))

func willow():
	slot(6)
	for i in 11:
		var last:=Vector2(256,505)
		for j in 36:
			var t:=(j+1.)/36.
			var p:=Vector2(256+(i-5)*43*(1.-pow(1.-t,3.))+19.*sin(9.*t+i)*t,505.-t*(416.+65.*sin(i)))
			line(last,p,1.4-.47*t,Color("795335"))
			last=p

func needles():
	slot(7)
	var o:=Vector2(256,503)
	for i in 15:
		var a:=random(-.91,.91)
		var u:=Vector2(sin(a),-cos(a))
		var length:=random(290.,392.)*(1.-.4*absf(a))
		var b:=o+u*length
		line(o,b,2.5,Color("754427"))
		for j in 145:
			var t:=random(.14,1.)
			var v:=u.rotated(random(-1.45,1.45))
			var p:=o.lerp(b,t)
			line(p,p+v*random(38,104),random(.85,1.7),Color("19442d").lerp(Color("76a251"),random(.12,.78)*t))

func project(v:Vector3)->Vector2:
	return Vector2(256.+v.x*S/13.3,502.-v.y*S/13.3)

func branches(mesh:ArrayMesh,n:int):
	slot(8+n)
	var data:=mesh.surface_get_arrays(0)
	var vertices:PackedVector3Array=data[Mesh.ARRAY_VERTEX]
	var colors:PackedColorArray=data[Mesh.ARRAY_COLOR]
	var idx:PackedInt32Array=data[Mesh.ARRAY_INDEX]
	var wood:=Color("614938")
	for i in range(0,idx.size(),6):
		var a:=idx[i]
		var b:=idx[i+2]
		if colors[a].a<.1:
			if i%12==0:line(project(vertices[a]),project(vertices[b]),.83,wood)
		else:
			var p:=project((vertices[a]+vertices[idx[i+1]])*.5)
			var v:=project((vertices[b]+vertices[idx[i+5]])*.5)-p
			for k in 3:
				var tip:=v.rotated(random(-.42,.42))*random(.43,1.2)
				line(p,p+tip,.87,wood)
				if k!=0:line(p+.46*tip,p+.95*tip+Vector2(7,3),.72,wood)

func _initialize():
	rng.seed=190412
	for i in 6:shoots(i)
	willow()
	needles()
	var bank=load("res://nature/grove.res").get_meta("templates")
	for i in 6:branches(bank[3*i+1],i)
	atlas.fix_alpha_edges()
	atlas.generate_mipmaps()
	var texture:=ImageTexture.create_from_image(atlas)
	var dest:="res://nature/branches.res"
	var status:=ResourceSaver.save(texture,dest,ResourceSaver.FLAG_COMPRESS)
	print(dest," ",error_string(status))
	quit(0 if status==OK else 1)
