extends Node3D
## Short-lived visual paint, no changes to the surveyed campus or collision.
const COLORS=preload("res://after/armory.gd").TINT
var _trails:Array[Dictionary]=[]
var _prints:Array[Dictionary]=[]
var _voices:Array[AudioStreamPlayer]=[]
var _sounds:Dictionary={}
var _speaker:=0
var _materials:Dictionary={}
var _ball:=SphereMesh.new()
var _tube:=CylinderMesh.new()
var _stamp:=ArrayMesh.new()
var _rng:=RandomNumberGenerator.new()

func _ready():
	_ball.radial_segments=10
	_ball.rings=5
	_tube.radial_segments=7
	_tube.rings=0
	_tube.height=1.
	_tube.top_radius=.5
	_tube.bottom_radius=.5
	_rng.seed=3225
	var points:=PackedVector3Array()
	var ring:=PackedVector3Array()
	for i in 32:
		var r:=_rng.randf_range(.64,1.) if i%4!=0 else _rng.randf_range(1.,1.42)
		var a:=TAU*i/32.
		ring.append(Vector3(cos(a),sin(a),0.)*r)
	for i in 32:
		points.append_array([Vector3.ZERO,ring[i],ring[(i+1)%32]])
	var surface:=[]
	surface.resize(Mesh.ARRAY_MAX)
	surface[Mesh.ARRAY_VERTEX]=points
	_stamp.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,surface)

func _part(shape:Mesh,dye:Color,lit:=true)->MeshInstance3D:
	var label:=dye.to_html()+str(lit)
	if not _materials.has(label):
		var mat:=StandardMaterial3D.new()
		mat.albedo_color=dye
		mat.shading_mode=BaseMaterial3D.SHADING_MODE_UNSHADED
		mat.cull_mode=BaseMaterial3D.CULL_DISABLED
		if lit:
			mat.emission_enabled=true
			mat.emission=dye
			mat.emission_energy_multiplier=1.2
		_materials[label]=mat
	var node:=MeshInstance3D.new()
	node.mesh=shape
	node.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	node.material_override=_materials[label]
	add_child(node)
	return node

func _queue(list:Array[Dictionary],node:Node3D,life:float,limit:int):
	if list.size()>=limit:list.pop_front().node.queue_free()
	node.reset_physics_interpolation()
	list.append({"node":node,"ttl":life,"life":life,"base":node.scale})

func flash(p:Vector3,color:Color,radius:float):
	var puff:=_part(_ball,color)
	puff.position=p
	puff.scale=Vector3.ONE*radius
	_queue(_trails,puff,.13,64)

func line(a:Vector3,b:Vector3,dye:Color,diameter:=.018,life:=.075):
	var d:=b-a
	if d.length_squared()<.0001:return
	var bar:=_part(_tube,dye)
	bar.transform=Transform3D(Basis(Quaternion(Vector3.UP,d.normalized())).scaled_local(Vector3(diameter,d.length(),diameter)),(a+b)*.5)
	_queue(_trails,bar,life,64)

func splash(p:Vector3,normal:Vector3,slot:int):
	if normal.length_squared()<.8 or not slot in [1,2,3]:return
	var tip:=_part(_stamp,COLORS[slot],false)
	var radius:float=[0.,.133,.097,.156][slot]
	var axis:=Basis(Quaternion(Vector3.BACK,normal.normalized()))*Basis(Vector3.BACK,_rng.randf_range(-PI,PI))
	tip.transform=Transform3D(axis.scaled_local(Vector3.ONE*radius),p+normal*.007)
	_queue(_prints,tip,14.,48)

func step(dt:float):
	for list in [_trails,_prints]:
		for i in range(list.size()-1,-1,-1):
			var f:Dictionary=list[i]
			f.ttl-=dt
			if f.ttl<=0.:
				f.node.queue_free()
				list.remove_at(i)
			elif f.ttl<minf(.32,f.life):
				var ratio:=maxf(.02,f.ttl/minf(.32,f.life))
				var base:Vector3=f.base
				if f.node.mesh==_tube:f.node.scale=Vector3(base.x*ratio,base.y,base.z*ratio)
				else:f.node.scale=base*sqrt(ratio)

# Short synthetic rubber pops, a latch click, swish and a two-note chirp.
func _tone(i:int)->AudioStreamWAV:
	var sound:=AudioStreamWAV.new()
	sound.format=AudioStreamWAV.FORMAT_16_BITS
	sound.mix_rate=22050
	var duration:float=[.09,.14,.108,.21,.23,.17,.20,.25][i]
	var hz:float=[335.,590.,740.,241.,110.,1200.,820.,221.][i]
	var count:=int(sound.mix_rate*duration)
	var data:=PackedByteArray()
	data.resize(count*2)
	var phase:=0.
	var noise:=0.
	for n in count:
		var u:=float(n)/count
		var env:=minf(1.,u*35.)*exp(-u*5.5)
		phase+=TAU*hz*exp(-u*3.)/sound.mix_rate
		noise=lerpf(noise,_rng.randf_range(-1.,1.),.38)
		var v:float=(sin(phase)*.6+noise)*env
		match i:
			4:v=noise*sin(u*PI)*.87
			5:v=noise*exp(-fposmod(u,.5)*21.)
			6,7:v=sin(TAU*hz*duration*u*(1. if u<.5 else 1.5 if i==6 else .69))*sin(fposmod(u,.5)*TAU)*.55
		data.encode_s16(n*2,int(clampf(v,-1.,1.)*30000.))
	sound.data=data
	return sound

func cue(i:int):
	if DisplayServer.get_name()=="headless":return
	if not _sounds.has(i):_sounds[i]=_tone(i)
	if _voices.size()<5:
		var voice:=AudioStreamPlayer.new()
		add_child(voice)
		_voices.append(voice)
	var speaker:=_voices[_speaker%_voices.size()]
	_speaker+=1
	speaker.stream=_sounds[i]
	speaker.pitch_scale=_rng.randf_range(.976,1.024)
	speaker.volume_db=-13.
	speaker.play()
