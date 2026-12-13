extends SceneTree
func _init() -> void:
	var student:=preload("res://actor/student.gd").new()
	var errors:=0
	var max_pedal:=0.
	var max_grip:=0.
	var count:=0
	for mode in ["walk","scan","sit","ride","mount"]:
		var leg_max:=0.
		var arm_max:=0.
		var worst_leg:=Vector2.ZERO
		var worst_arm:=Vector2.ZERO
		var knee_max:=0.
		var last:=Vector3.ZERO
		var last_arm:=Vector3.ZERO
		var elbow_max:=0.
		for j in range(12):
			var t:=j/11.
			var speed:=5.2*t if mode=="walk" or mode=="ride" else 0.
			for i in range(201):
				var phase:=i*.005
				var steer:=.61*(2.*t-1.) if mode=="ride" else 0.
				var gait:=TAU*(t if mode=="mount" else phase)
				student.pose(mode,phase,gait,speed,steer,0.,phase*5.+t)
				count+=1
				if mode=="ride":
					for s in [-1.,1.]:
						var contact:=Vector3(s*.133,.306+s*.167*cos(gait),.062-s*.167*sin(gait))
						var sole:=student.rig.get_bone_pose(5 if s<0 else 12)*Vector3(0.,-.08,-.119)
						var handle:=Vector3(0.,1.087,-.416)+Vector3(s*.267,0.,.084).rotated(Vector3.UP,steer)
						var palm:=student.rig.get_bone_pose(9 if s<0 else 16).origin
						max_pedal=maxf(max_pedal,sole.distance_to(contact))
						max_grip=maxf(max_grip,palm.distance_to(handle))
				for k in student.rig.get_bone_count():
					var x:=student.rig.get_bone_pose(k)
					if not x.is_finite(): errors+=1
					var scale_y:=x.basis.y.length()
					if k==4 or k==11:
						if scale_y>leg_max:
							worst_leg=Vector2(t,phase)
							leg_max=scale_y
						if k==11:
							if i: knee_max=maxf(knee_max,last.distance_to(x.origin))
							last=x.origin
					if k==7 or k==14:
						if scale_y>arm_max:
							worst_arm=Vector2(t,phase)
							arm_max=scale_y
						if k==14:
							if i: elbow_max=maxf(elbow_max,last_arm.distance_to(x.origin))
							last_arm=x.origin
		print(mode," highest scale leg ",leg_max," ",worst_leg, " arm ",arm_max," ",worst_arm, " max knee velocity ",knee_max, " elbow ",elbow_max)
		if leg_max>1.04 or arm_max>1.04:errors+=1
	print("Max contact offset, metres. Sole ",max_pedal,", grip ",max_grip)
	if max_pedal>.0001 or max_grip>.0001:errors+=1
	print("Failures ", errors," over ",count," poses")
	student.free()
	quit(errors)
