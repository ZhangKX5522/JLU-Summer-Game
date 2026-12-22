extends Node3D
const Contact=preload("res://world/contact.gd")
const Parts=preload("res://after/fleet_mesh.gd")
const SIZE=Vector3(1.36,1.79,2.755)
const CENTRE=Vector3(0,.998,0)
var wheels:Array[Node3D]=[]
var steering:MeshInstance3D
var boxes:Array[MeshInstance3D]=[]

func _init(number:=3):
	var mesh:=Parts.new()
	mesh.hull(self,number)
	for side in [-1.,1.]:
		for z in [-.81,.81]:
			var x:float=side*.553
			wheels.append(mesh.wheel(self,x,z))
			var shadow:=Contact.new(.5,.71,.87)
			shadow.position+=Vector3(x,0,z)
			add_child(shadow)
	add_child(Contact.new(2.27,3.69,.77))
	steering=mesh.steering(self)
	boxes.append(mesh.crate(self,Vector3(-.263,.661,.796),Parts.GOLD))
	boxes.append(mesh.crate(self,Vector3(.263,.661,.796),Parts.BLUE))

func roll(angle:float,_crank:float,steer:float,_parked:bool):
	for wheel in wheels:
		if wheel.position.z<0.:
			wheel.rotation.y=atan2(1.62*tan(steer),1.62+wheel.position.x*tan(steer))
		wheel.get_child(0).rotation.x=-angle
	steering.basis=Basis(Vector3.RIGHT,-.52)*Basis(Vector3.BACK,steer*1.8)
