extends SceneTree
func _init() -> void:
	call_deferred("run")
func run() -> void:
	var actor=preload("res://actor/student.gd").new()
	root.add_child(actor)
	var error:=0.
	var clock:=0.
	var gait:=0.
	var prev:=Vector3.ZERO
	var valid:=false
	var max_scale:=0.
	for frame in range(540):
		var speed:=1.78 if frame<140 else (5.2 if frame<340 else (1.72 if frame<440 else 0.))
		var turning:=frame>=340 and frame<=354
		clock+=1./60.
		if turning:actor.rotation.y+=.093
		var stride:=lerpf(1.4,2.7,smoothstep(2.25,4.35,speed))
		gait=fposmod(gait+TAU*speed/(60.*stride),TAU)
		actor.position+=actor.basis*Vector3.FORWARD*speed/60.
		actor.pose("walk",0.,gait,speed,0.,0.,clock)
		var heel:Vector3=actor.transform*actor.rig.get_bone_pose(12).origin
		var middle:=gait/TAU>.147 and gait/TAU<.189 and speed>.1 and not turning
		if middle and valid:
			error=maxf(error,Vector2(heel.x-prev.x,heel.z-prev.z).length())
		for i in [3,4,10,11]:
			max_scale=maxf(max_scale,actor.rig.get_bone_pose(i).basis.y.length())
		valid=middle
		prev=heel
	print("Synthetic gait. Mid-stance horizontal movement ",error," m, maximum leg scale ",max_scale)
	actor.free()
	quit(1 if error>.001 or max_scale>1.07 else 0)
