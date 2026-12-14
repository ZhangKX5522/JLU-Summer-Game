extends Node3D
## Project the two soles and bicycle tread onto the actual walking surface.
## Fixed budget, no per-frame image uploads and no marks on cleared asphalt.
const CAPACITY:=96
var pool:Array[Decal]=[]
var maps:Array[Texture2D]=[]
var cursor:=0
var previous:=Vector3.INF
var last_phase:=-1
var previous_mode:=""
var winter:=0.
var age:=PackedFloat32Array()

func _texture(foot:int)->Texture2D:
	var im:=Image.create(48,96,false,Image.FORMAT_RGBA8)
	for y in 96:
		for x in 48:
			var u:=(x-23.5)/24.
			var v:=(y-47.5)/48.
			var d:=absf(u)*1.6
			if foot:
				var dx:=u+.096*foot*cos(v*3.2)
				var toe:=Vector2(dx/.59,(v+.287)/.54).length()
				var heel:=Vector2((u-.095*foot)/.48,(v-.438)/.365).length()
				d=minf(toe,heel)
			var rib:=sin(87.*v+5.*absf(u))
			var depth:=(1.-smoothstep(.72,1.13,d))*(.81+.14*rib)
			var edge:=exp(-pow((d-1.07)*5.,2.))
			var ice:=Color("344661").lerp(Color("f9feff"),edge)
			ice.a=depth+.41*edge
			im.set_pixel(x,y,ice)
	im.generate_mipmaps()
	return ImageTexture.create_from_image(im)

func _prepare():
	for foot in [0,-1,1]:maps.append(_texture(foot))
	age.resize(CAPACITY)
	for i in CAPACITY:
		var decal:=Decal.new()
		decal.visible=false
		decal.normal_fade=.82
		decal.distance_fade_enabled=true
		decal.distance_fade_begin=18.
		decal.distance_fade_length=9.
		pool.append(decal)
		add_child(decal)

func thaw(weight:float,dt:float,snowfall:float):
	winter=weight
	if pool.is_empty():return
	for i in pool.size():
		var mark:=pool[i]
		if not mark.visible:continue
		age[i]+=dt*(1.+snowfall*2.)
		if weight<.28 or age[i]>75.:mark.hide()
		else:mark.modulate.a=.67*weight*(1.-smoothstep(22.,75.,age[i]))

func record(town,point:Vector3,heading:float,gait:float,mode:String):
	if winter<.65 or mode not in ["walk","approach","ride"]:
		previous=Vector3.INF
		return
	var phase:=int(gait/PI)
	var cycle:=mode=="ride"
	var d:=point.distance_to(previous)
	if previous_mode!=mode or d>2. or not previous.is_finite():
		previous_mode=mode
		previous=point
		last_phase=phase
		return
	if d<.012 or (cycle and d<.33) or (not cycle and last_phase==phase):return
	var axis:=Basis(Vector3.UP,heading)
	var p:Vector3=(previous+point)*.5 if cycle else point+axis*Vector3(.097 if phase else -.097,0.,-.19)
	last_phase=phase
	previous=point
	if town.surface(p) not in [1,3]:return
	p.y=town.level(p)
	if pool.is_empty():_prepare()
	var mark:=pool[cursor]
	age[cursor]=0.
	cursor=(cursor+1)%CAPACITY
	mark.texture_albedo=maps[0 if cycle else phase+1]
	mark.size=Vector3(.067,.156,d+.016) if cycle else Vector3(.186,.149,.345)
	mark.transform=Transform3D(axis,p)
	mark.modulate.a=.67*winter
	mark.show()
