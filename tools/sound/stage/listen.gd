extends SceneTree
const Audio := preload("res://sound/summer.gd")
var tap := AudioEffectCapture.new()
var mix := Audio.new()
var bytes := PackedByteArray()
var peak := 0.0

func _initialize() -> void:
	call_deferred("check")

func read_audio() -> void:
	var frames := tap.get_frames_available()
	if frames > 0:
		var samples := tap.get_buffer(frames)
		var data := PackedByteArray()
		data.resize(samples.size()*4)
		var n := 0
		for v in samples:
			peak = maxf(peak, maxf(absf(v.x),absf(v.y)))
			data.encode_s16(n, clampi(roundi(v.x*32767),-32768,32767))
			data.encode_s16(n+2, clampi(roundi(v.y*32767),-32768,32767))
			n += 4
		bytes.append_array(data)

func check() -> void:
	tap.buffer_length = 1.0
	AudioServer.add_bus_effect(0,tap)
	root.add_child(mix)
	var elapsed := 0.0
	var gait := 0.0
	var last := Time.get_ticks_usec()
	while elapsed < 17.0:
		await process_frame
		var now := Time.get_ticks_usec()
		var dt := float(now - last)/1000000.
		last = now
		elapsed += dt
		var mode := "walk"
		var p := 0.
		var speed := 1.7
		if elapsed > 14.7:
			mode = "sit"
			p = minf(1.,(elapsed-14.7)/1.15)
			speed = 0.
		elif elapsed > 13.25:
			mode = "dismount"
			p = 1.-(elapsed-13.25)/1.45
			speed = 0.
		elif elapsed > 7.65:
			mode = "ride"
			speed = minf(9.7, minf((elapsed-7.65)*3.85,(13.25-elapsed)*6.9))
		elif elapsed > 6.2:
			mode = "mount"
			p = (elapsed-6.2)/1.45
			speed = 0.
		elif elapsed > 4.0:
			mode = "scan"
			p = (elapsed-4.)/2.2
			speed = 0.
		gait = fposmod(gait+dt*speed*(TAU/1.4 if mode=="walk" else 1.27),TAU)
		mix.step_frame(dt,mode,speed,gait,p,1 if elapsed>1.9 and elapsed<4.0 else 3, Vector3(72.,0.,-510.-9.1*elapsed))
		read_audio()
	mix.queue_free()
	await create_timer(.4).timeout
	read_audio()
	AudioServer.remove_bus_effect(0,0)
	var sample := AudioStreamWAV.new()
	sample.mix_rate = roundi(AudioServer.get_mix_rate())
	sample.stereo = true
	sample.format = AudioStreamWAV.FORMAT_16_BITS
	sample.data = bytes
	sample.save_to_wav(ProjectSettings.globalize_path("res://../playtest.wav"))
	print("Captured ",sample.get_length(),"s, peak = ",peak)
	quit(1 if peak > .95 or peak < .05 else 0)
