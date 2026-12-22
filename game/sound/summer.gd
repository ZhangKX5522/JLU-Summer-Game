extends Node
## Campus ambience and interaction audio. Loops are mixed at the listener.
## Game state drives the foley, independent of the camera's target.
signal music_changed(enabled: bool)

const Bindings=preload("res://ui/bindings.gd")
const MUSIC := preload("res://sound/score.ogg")
const TREES := preload("res://sound/canopy.ogg")
const INSECTS := preload("res://sound/cicadas.ogg")
const WATER := preload("res://sound/shore.ogg")
const TYRE := preload("res://sound/rubber.ogg")
const WIND := preload("res://sound/slipstream.ogg")
const TRACK := preload("res://sound/gravel.ogg")
const HUB := preload("res://sound/chain.ogg")
const FABRIC := preload("res://sound/cloth.wav")
const OAK := preload("res://sound/oak.wav")
const PEDAL := preload("res://sound/pedal.wav")
const STAND := preload("res://sound/stand.wav")
const LATCH := preload("res://sound/latch.wav")
const UNLOCK := preload("res://sound/unlock.wav")
const BRAKE := preload("res://sound/brake.wav")
const STEPS := [
	[preload("res://sound/lawn0.wav"), preload("res://sound/lawn1.wav"), preload("res://sound/lawn2.wav"), preload("res://sound/lawn3.wav")],
	[preload("res://sound/road0.wav"), preload("res://sound/road1.wav"), preload("res://sound/road2.wav"), preload("res://sound/road3.wav")],
	[preload("res://sound/tile0.wav"), preload("res://sound/tile1.wav"), preload("res://sound/tile2.wav"), preload("res://sound/tile3.wav")]
]
const CALLS := [
	preload("res://sound/bird0.wav"), preload("res://sound/bird1.wav"), preload("res://sound/bird2.wav"),
	preload("res://sound/bird3.wav"), preload("res://sound/bird4.wav"), preload("res://sound/bird5.wav")
]

var music_enabled := true
var _rng := RandomNumberGenerator.new()
const POWDER=[preload("res://sound/powder0.wav"),preload("res://sound/powder1.wav"),preload("res://sound/powder2.wav")]
var _snow:=0.
@onready var space=preload("res://sound/courtyard.gd").new()
var strings:AudioStreamPlayer
var _music: AudioStreamPlayer
var _trees: AudioStreamPlayer
var _insects: AudioStreamPlayer
var _rain: AudioStreamPlayer
var _birds := 1.
var _water: AudioStreamPlayer
var _tyre: AudioStreamPlayer
var _wind: AudioStreamPlayer
var _track: AudioStreamPlayer
var _hub: AudioStreamPlayer
var _voices: Array[AudioStreamPlayer] = []
var _voice := 0
var _last_mode := ""
var _last_phase := 0.0
var _last_speed := 0.0
var _last_gait := 0.0
var _walking := false
var _foot := 0
var _bird := 0
var _call_in := 2.9
var _brake_delay := 0.0
var _tempo := 0.0

func _loop(label: StringName, audio: AudioStreamOggVorbis, start_db := -80.0) -> AudioStreamPlayer:
	var line := AudioStreamPlayer.new()
	audio.loop = true
	line.stream = audio
	line.name = label
	line.volume_db = start_db
	add_child(line)
	if start_db > -80.0:
		line.play()
	return line

func _ready() -> void:
	_rng.randomize()
	space.game=get_parent()
	add_child(space)
	# Keep both stems running in phase even when returning from a muted room.
	_music = _loop("Score", MUSIC, -16.0 if music_enabled else -79.)
	strings=_loop("Strings",preload("res://sound/strings.ogg"),-23. if music_enabled else -79.)
	_trees = _loop("Canopy", TREES, -20.0)
	_insects = _loop("Cicadas", INSECTS, -32.0)
	_rain = _loop("Rain", preload("res://sound/rain.ogg"))
	_water = _loop("Shore", WATER)
	_tyre = _loop("Tyres", TYRE)
	_wind = _loop("Slipstream", WIND)
	_track = _loop("RoadDetail", TRACK)
	_hub = _loop("Freehub", HUB)
	for index in 8:
		var sound := AudioStreamPlayer.new()
		sound.bus=space.bus
		sound.name = "Foley%d" % index
		add_child(sound)
		_voices.append(sound)

func pause_motion(paused: bool) -> void:
	for source in [_tyre, _wind, _track, _hub]:
		source.stream_paused = paused

func _unhandled_input(event: InputEvent) -> void:
	if not event is InputEventKey or not event.pressed or event.echo:return
	if get_parent().flight.active:event=Bindings.pilot_event(event)
	if Bindings.matches(event, "music"):
		music_enabled = not music_enabled
		music_changed.emit(music_enabled)

func _play(stream: AudioStream, db: float, pitch := 1.0) -> void:
	var sound := _voices[_voice]
	_voice = (_voice + 1) % _voices.size()
	sound.stream = stream
	sound.pitch_scale = pitch
	sound.volume_db = db
	sound.play()

func _mix(line: AudioStreamPlayer, level: float, weight: float, pitch := 1.0) -> void:
	if level < .00015 and not line.playing:
		return
	var value := lerpf(line.volume_linear, level, weight)
	if value < .00015:
		line.stop()
		line.volume_db = -80.0
		return
	line.volume_linear = value
	line.pitch_scale = lerpf(line.pitch_scale, pitch, weight) if line.playing else pitch
	if not line.playing:
		line.play()

func _step(surface: int, speed: float, gain := 0.0) -> void:
	var index := clampi(surface - 1, 0, 2)
	var run := smoothstep(1.5, 4.2, speed)
	_foot = (_foot + (1 if _rng.randf() < .5 else 3)) % 4
	if _snow>.56 and surface in [1,3]:
		_play(POWDER[_rng.randi()%3],-9.+gain+run*1.5,_rng.randf_range(.83,1.17))
		return
	_play(STEPS[index][_foot], -13.0 + gain + run * 3.3 + _rng.randf_range(-1.2, .8), _rng.randf_range(.92, 1.06) + .09 * run)

func _events(mode: String, phase: float, surface: int) -> void:
	# Stand and dismount reverse the corresponding entry clips.
	var reverse := mode == "stand" or mode == "dismount"
	var now := 1.0 - phase if reverse else phase
	var before := _last_phase if mode == _last_mode else 0.0
	match mode:
		"scan":
			if before < .10 and now >= .10:
				_play(FABRIC, -17.0)
			if before < .56 and now >= .56:
				_play(LATCH, -12.5)
			if before < .64 and now >= .64:
				_play(UNLOCK, -18.0)
			if before < .81 and now >= .81:
				_play(FABRIC, -20.0, 1.12)
		"mount":
			if before < .17 and now >= .17:
				_play(FABRIC, -20.0, .79)
			if before < .38 and now >= .38:
				_play(STAND, -15.0)
			if before < .78 and now >= .78:
				_play(PEDAL, -14.0)
			if before < .95 and now >= .95:
				_play(PEDAL, -19.0, .84)
		"dismount":
			if before < .22 and now >= .22:
				_play(FABRIC, -19.0, .86)
			if before < .32 and now >= .32:
				_step(surface, .5)
			if before < .62 and now >= .62:
				_play(STAND, -13.0, .85)
			if before < .84 and now >= .84:
				_step(surface, .5, -2.0)
		"sit":
			if before < .24 and now >= .24:
				_play(FABRIC, -18.0, .81)
			if before < .76 and now >= .76:
				_play(OAK, -15.0, _rng.randf_range(.91, 1.03))
		"stand":
			if before < .14 and now >= .14:
				_play(OAK, -21.0, 1.18)
			if before < .39 and now >= .39:
				_play(FABRIC, -18.0, .91)
	_last_phase = now

func step_frame(delta: float, mode: String, speed: float, gait: float, phase: float, surface: int, _point: Vector3) -> void:
	var riding := mode == "ride"
	var walking := (mode == "walk" or mode == "approach") and speed > .23
	var moving := smoothstep(.03, 3.2, speed) if riding else 0.0
	# step angles 0 and PI are the two heel strikes in student.gd
	if walking and (not _walking or floori(gait / PI) != floori(_last_gait / PI)):
		_step(surface, speed, -3.0 if not _walking else 0.0)
	_walking = walking
	_events(mode, phase, surface)
	_brake_delay -= delta
	if riding and _last_mode == "ride" and _last_speed > 2.7 and _last_speed - speed > 4.3 * delta and _brake_delay <= 0.0:
		_play(BRAKE, -18.0, _rng.randf_range(.92, 1.08))
		_brake_delay = 1.05

	var fast := 1.0 - exp(-delta * 9.8)

	_call_in -= delta
	if _call_in <= 0.0 and _birds>.35:
		_bird = (_bird + _rng.randi_range(1, CALLS.size() - 1)) % CALLS.size()
		space.cue(CALLS[_bird],space._branch, _rng.randf_range(-30.0, -24.0) - moving * 4.0, _rng.randf_range(.84, 1.13))
		_call_in = _rng.randf_range(3.9, 9.8) + (1.-_birds)*5.

	var wind:float=get_parent().boundary.strength(_point)
	if riding or mode=="flight" or wind>0. or _tyre.playing or _wind.playing or _hub.playing or _track.playing:
		_tempo = lerpf(_tempo, clampf(speed / 9.7, 0.0, 1.0) if riding else 0.0, fast)
		var pedaling := absf(angle_difference(_last_gait, gait)) > .0001
		var roughness := .22 if surface == 1 else (.031 if surface == 2 else .077)
		_mix(_tyre, moving * (.143 + .129 * _tempo), fast, .64 + .94 * _tempo)
		var airspeed:=smoothstep(0.,28.,speed) if mode=="flight" else _tempo
		_mix(_wind, .218 * airspeed * airspeed + .19 * wind, fast, .86 + airspeed * .27)
		_mix(_track, moving * roughness, fast, .68 + .84 * _tempo)
		_mix(_hub, moving * (.052 if pedaling else .148), fast, .38 + _tempo * 1.41)
	_last_mode = mode
	_last_speed = speed
	_last_gait = gait

func atmosphere(weights:Vector4, air:Vector4, eye:Vector3, dt:float):
	_snow=weights.w
	space.update(eye,weights,air,dt)
	# Both stems have the same number of samples. Never restart either on a cue.
	var score:=0. if not music_enabled else (.117 if get_parent().mode=="scan" else .177)
	var texture:=weights.dot(Vector4(.49,.59,.83,.27))
	var palette:float=score*(1.-air.x*.18-.17*air.z)
	var alpha:=1.-exp(-dt*4.)
	_music.volume_linear=maxf(.00001,lerpf(_music.volume_linear,palette,alpha))
	strings.volume_linear=maxf(.00001,lerpf(strings.volume_linear,palette*(texture+.12*air.z-.16*air.x),alpha))
	var point:=Vector2(eye.x,eye.z)
	var bank:=minf(point.distance_to(Vector2(72,-717))-62.,point.distance_to(Vector2(86,-599))-35.)
	bank=minf(bank,point.distance_to(Vector2(-1365,-1071))-59.)
	var lake:=(1.-smoothstep(3.,44.,bank))*(1.-weights.w)
	var mix_speed:=1.-exp(-dt*2.8)
	_birds=(1.-weights.w)*(1.-air.z)*(1.-air.x)
	_mix(_water,.169*lake+.224*space._water,mix_speed)
	_mix(_rain,.74*air.x*(1.-.71*space.shelter),mix_speed)
	_mix(_trees,(.064+.057*space._wind+.052*air.w-lake*.023)*(1.-weights.w*.6),mix_speed,1.-.22*weights.w)
	_mix(_insects,.025*weights.y*(1.-air.x)*(1.-.64*air.z),mix_speed)
