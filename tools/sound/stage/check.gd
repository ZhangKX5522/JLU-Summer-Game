extends SceneTree
const Mix := preload("res://sound/summer.gd")
var mix := Mix.new()
var bad := 0

func _initialize():
	call_deferred("check")

func expect(ok: bool, label: String):
	if not ok:
		bad += 1
		push_error(label)

func check():
	root.add_child(mix)
	await process_frame
	expect(mix._music.playing and mix._music.stream.loop and absf(mix._music.stream.get_length()-156.0)<.01, "Score")
	expect(mix._trees.playing and mix._insects.playing, "Outdoor bed")
	var press := InputEventKey.new()
	press.pressed = true
	press.keycode = KEY_B
	mix._input(press)
	for i in 120:
		mix.step_frame(1./60.,"walk",1.5,fposmod(float(i)*.1,TAU),0.,2,Vector3.ZERO)
	expect(mix._music.volume_db < -75 and mix._voice>=4, "Music fade or walking")
	mix._input(press)
	for action in ["approach", "scan", "mount", "ride", "dismount", "sit", "stand"]:
		for i in 120:
			var t := float(i)/120.
			mix.step_frame(1./60.,action,8.5 if action=="ride" else 0.,fposmod(float(i)*.12,TAU),1.-t if action in ["dismount","stand"] else t,1,Vector3(72,1,-651))
		expect(mix._music.volume_db > -21 and mix._water.playing, "Shore and music")
		if action=="ride":
			expect(mix._hub.playing and mix._wind.playing and mix._tyre.playing and mix._track.playing,"Four wheel loops")
		if action=="stand":
			expect(not mix._hub.playing and not mix._tyre.playing,"Dismount fade")
	for i in 360:
		mix.step_frame(1./60.,"walk",0.,0.,0.,3,Vector3.ZERO)
	expect(not mix._water.playing, "Shore fade")
	await process_frame
	for child in mix.get_children():
		child.stop()
	mix.queue_free()
	await create_timer(.38).timeout
	print("Audio state tests. Failures = ", bad)
	quit(1 if bad else 0)
