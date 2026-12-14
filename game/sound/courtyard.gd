extends Node
## Voices are anchored to the actual visitor, canopy or water's edge. The
## Camera3D listener follows the photographer, even when the player is frozen.
const BALL=preload("res://sound/bounce.wav")
const BELL=preload("res://sound/chime.wav")
const POND=preload("res://sound/pond.wav")
const VOICES=preload("res://sound/murmur.wav")
const RAIN=[preload("res://sound/leafdrop.wav"),preload("res://sound/stonefall.wav"),preload("res://sound/canvas.wav")]
const PORTALS=[Vector3(0,10,-248),Vector3(0,10,-174),Vector3(116.5,2,-823.5),Vector3(-957,2,-1186),Vector3(-914,2,-1080),Vector3(-87,10,-224)]
var game
var players:Array[AudioStreamPlayer3D]=[]
var bus:StringName
var room:=AudioEffectReverb.new()
var shelter:=0.
var exposure:=1.
var _delay:=PackedFloat32Array([.26,1.56,5.,1.16,.71,.58,.43])
var _clock:=0.
var _water:=0.
var _wind:=0.
var _pos:=Vector3.INF
var _branch:=Vector3.INF
var _rng:=RandomNumberGenerator.new()
var _ground:=0
var _index:=0
var _active:=false
var _frog_gain:=0.
var _rain_gain:=0.

func _ready():
	bus="Campus %d"%get_instance_id()
	AudioServer.add_bus()
	var idx:=AudioServer.bus_count-1
	AudioServer.set_bus_name(idx,bus)
	AudioServer.set_bus_send(idx,"Master")
	room.room_size=.42
	room.damping=.74
	room.predelay_msec=33.
	room.wet=0.
	room.dry=1.
	AudioServer.add_bus_effect(idx,room)
	AudioServer.set_bus_bypass_effects(idx,true)
	for i in 12:
		var p:=AudioStreamPlayer3D.new()
		p.bus=bus
		p.unit_size=5.
		p.max_distance=51.
		p.max_db=-8.
		p.attenuation_filter_cutoff_hz=5400.
		p.panning_strength=.89
		add_child(p)
		players.append(p)
	if game.extras.has_signal("ball_hit"):game.extras.connect("ball_hit",bounce)

func _exit_tree():
	var idx:=AudioServer.get_bus_index(bus)
	if idx>0:AudioServer.remove_bus(idx)

func bounce(position:Vector3):
	if game.extras.visible and game.climate.is_processing():
		cue(BALL,position,-14.,_rng.randf_range(.92,1.11))

func cue(stream:AudioStream,pos:Vector3,db:float,pitch:=1.):
	if not pos.is_finite() or db< -54. or game.cam.position.distance_squared_to(pos)>2450.:return
	for j in players.size():
		_index=(_index+1)%players.size()
		var p:=players[_index]
		if p.playing:continue
		p.position=pos
		p.stream=stream
		p.volume_db=db
		p.pitch_scale=pitch
		p.play()
		return

func _physics_process(dt):
	if not game.ready_to_play or not game.climate.is_processing():return
	_clock-=dt
	if _clock>0.:return
	_clock=.18
	var eye:Vector3=game.cam.position
	var ray:=PhysicsRayQueryParameters3D.create(eye,eye+Vector3.UP*7.,1)
	var ceiling=game.get_world_3d().direct_space_state.intersect_ray(ray)
	shelter=0. if ceiling.is_empty() else .93
	for p in PORTALS:shelter=maxf(shelter,1.-smoothstep(2.,10.,p.distance_to(eye)))
	# Direct sky illuminance near the viewer drives a restrained iris, with
	# no readback from render targets or per-frame CPU/GPU sync.
	var sun:Vector3=game.climate.sun_dir
	if sun.y>0.:
		ray.to=eye+sun*68.
		exposure=1. if game.get_world_3d().direct_space_state.intersect_ray(ray).is_empty() else .5
	else:exposure=1.
	_ground=game.town.surface(eye)
	if _pos.distance_squared_to(eye)<1.:return
	_pos=eye
	var grove=game.trees
	var cell:Vector2i=grove._key(eye)
	_branch=Vector3.INF
	for x in range(cell.x-1,cell.x+2):
		for z in range(cell.y-1,cell.y+2):
			var zone=grove._sectors.get(Vector2i(x,z))
			if not zone:continue
			for tree in zone.trees:
				var candidate:Vector3=tree.t.origin+Vector3.UP*5.2
				if eye.distance_squared_to(candidate)<eye.distance_squared_to(_branch):_branch=candidate

func update(eye:Vector3,weights:Vector4,air:Vector4,dt:float):
	# A quick recall can jump from a wet summer to a frozen lake mid-sample.
	# Suppress residual cues as soon as the corresponding soundscape fades.
	var frogs:=weights.y*(1.-air.x)
	if _frog_gain>frogs or _rain_gain>air.x:
		for p in players:
			if not p.playing:continue
			var ratio:=1.
			if p.stream==POND:ratio=frogs/maxf(.001,_frog_gain)
			elif p.stream in RAIN:ratio=air.x/maxf(.001,_rain_gain)
			if ratio<1.:p.volume_linear*=ratio
			if p.volume_db< -62.:p.stop()
	_frog_gain=frogs
	_rain_gain=air.x
	var interior:=clampf(shelter,0.,1.)
	room.wet=lerpf(room.wet,.237*interior,1.-exp(-dt*4.))
	if _active!=(room.wet>.003):
		_active=not _active
		AudioServer.set_bus_bypass_effects(AudioServer.get_bus_index(bus),not _active)
	for i in _delay.size():_delay[i]-=dt
	var point:=Vector2(eye.x,eye.z)
	_water=(1.-weights.w)*(1.-smoothstep(12.,48.,point.distance_to(Vector2(-1067.8,-1023.8))))
	_wind=1.-smoothstep(6.,26.,eye.distance_to(_branch))
	if _delay[0]<=0.:
		_delay[0]=_rng.randf_range(3.4,6.4)
		var shore:=Vector3(65.,1.,-774.) if eye.z< -691. else Vector3(95.,1.,-619.)
		var level:=weights.y*(.21+.79*air.z)*(1.-air.x)
		if level>.065:cue(POND,shore,-22.+linear_to_db(level),_rng.randf_range(.7,1.27))
	if air.x>.03:
		var rain_db:=linear_to_db(air.x)
		if _delay[4]<=0.:
			_delay[4]=4.27
			cue(RAIN[0],_branch,-13.+rain_db,.95)
		if _delay[5]<=0.:
			_delay[5]=4.51
			var q:=eye+Vector3(_rng.randf_range(-3.,3.),0.,-1.1)
			q.y=game.town.level(q)
			if _ground in [2,3,4]:cue(RAIN[1],q,-20.+rain_db)
	if not game.extras.visible or not "activity" in game.extras:return
	var group=game.extras
	var a:Vector4=group.activity
	if _delay[1]<=0. and a.x>.12:
		_delay[1]=_rng.randf_range(6.1,10.4)
		cue(VOICES,group.nearest[0],-21.,_rng.randf_range(.87,1.09))
	if _delay[2]<=0. and a.z>.23:
		_delay[2]=_rng.randf_range(11.,26.)
		cue(BELL,group.nearest[2],-19.,_rng.randf_range(.89,1.07))
	if _delay[3]<=0. and maxf(a.x,a.y)>.15:
		var run:=int(a.y>a.x)
		_delay[3]=.326 if run else .53
		var foot:Vector3=group.nearest[run]
		if foot.is_finite():
			var ground:int=game.town.surface(foot)
			var samples:Array=game.audio.POWDER if weights.w>.56 and ground in [1,3] else game.audio.STEPS[clampi(ground-1,0,2)]
			cue(samples[_rng.randi()%samples.size()],foot,-19.,_rng.randf_range(.93,1.12))
	if _delay[6]<=0. and air.x>.05 and a.x>.24:
		_delay[6]=4.84
		cue(RAIN[2],group.nearest[0]+Vector3.UP*1.8,-15.+linear_to_db(air.x),.91)
