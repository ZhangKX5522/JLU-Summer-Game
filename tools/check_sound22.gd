extends SceneTree
## Measure the real Godot mix. Use --audio-driver Dummy without --fixed-fps.
var errors:=0
func verify(ok:bool,subject:String):
	if not ok:
		push_error(subject)
		errors+=1

func _initialize():run.call_deferred()

func run():
	if not OS.get_cmdline_user_args().has("--check"):quit(2);return
	var buses:=AudioServer.bus_count
	var game=load("res://campus.tscn").instantiate()
	root.add_child(game)
	for i in 24:await process_frame
	if not game.ready_to_play or not game.audio:quit(2);return
	var a=game.audio
	var room=a.space
	var c=game.climate
	c.rate=0.
	game.photo.enter()
	game.photo.set_process(false)
	game.extras.show()
	var tap:=AudioEffectCapture.new()
	tap.buffer_length=2.
	AudioServer.add_bus_effect(0,tap)
	game.cam.position=Vector3(65,1.5,-775)
	c.hour=21.
	c.apply(0.,true)
	room._delay[0]=0.
	await create_timer(.44).timeout
	verify(a._music.playing and a.strings.playing and a._water.playing,"Music and water")
	verify(absf(a._music.stream.get_length()-a.strings.stream.get_length())<.002,"Stem length")
	var drift=absf(a._music.get_playback_position()-a.strings.get_playback_position())
	verify(drift<.05,"Stem sync")
	verify(room.players.any(func(v):return v.stream==room.POND and v.playing),"Qing Lake frogs")
	room.bounce(game.cam.position+Vector3.RIGHT*2.)
	await physics_frame
	verify(room.players.any(func(v):return v.stream==room.BALL),"Actual court event")
	var frames=tap.get_buffer(tap.get_frames_available())
	var energy:=0.
	var peak:=0.
	for f in frames:
		energy+=f.length_squared()
		peak=maxf(peak,maxf(absf(f.x),absf(f.y)))
	var rms:=sqrt(energy/maxi(1,frames.size()*2))
	print("Stereo frames ",frames.size()," RMS ",linear_to_db(rms)," dB, sample peak ",linear_to_db(peak)," dB, stems delta ",drift)
	verify(rms>.0001 and peak<1.,"Master mix")
	var e:=InputEventKey.new()
	e.keycode=KEY_B
	e.physical_keycode=KEY_B
	e.pressed=true
	a._unhandled_input(e)
	game.cam.position=Vector3(0,10,-248)
	c.weather=1
	c.apply(0.,true)
	for i in 120:c.apply(.02)
	await create_timer(.42).timeout
	verify(a._rain.playing and a._music.volume_linear<.001 and a.strings.volume_linear<.001,"Mute retains rain")
	verify(room.shelter>.8 and room.room.wet>.07,"Covered reverb")
	a._unhandled_input(e)
	c.season=3
	c.weather=2
	game.cam.position=Vector3(-1067,2,-1024)
	c.apply(0.,true)
	for i in 200:c.apply(.02)
	verify(room._water==0. and not a._water.playing and not a._insects.playing and not a._rain.playing,"No fountain, frogs or insects in winter")
	verify(not room.players.any(func(v):return v.playing and (v.stream==room.POND or v.stream in room.RAIN)),"No residual cues")
	a._step(1,2.)
	verify(a._voices.any(func(v):return v.stream in a.POWDER),"Powder")
	a._step(2,2.)
	verify(a._voices.any(func(v):return v.stream in a.STEPS[1]),"Asphalt")
	AudioServer.remove_bus_effect(0,AudioServer.get_bus_effect_count(0)-1)
	c.set_process(false)
	for kind in ["AudioStreamPlayer","AudioStreamPlayer3D"]:
		for voice in game.find_children("*",kind,true,false):voice.stop()
	await create_timer(.3).timeout
	game.queue_free()
	await create_timer(.34).timeout
	verify(AudioServer.bus_count==buses,"Bus removal")
	print("Sound checks, errors ",errors)
	quit(int(errors>0))
