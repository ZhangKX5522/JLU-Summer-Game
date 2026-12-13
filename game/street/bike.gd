extends Node3D
## JLU bicycle. Local origin on ground midway between the axles. Front -Z.
## Mesh resources are shared, including the front/rear wheel pair. Physics,
## collision and rider lean belong to the outer entity, not this visual.
const CYCLE := preload("res://street/cycle.scn")
var _model: Node3D = CYCLE.instantiate()
var _fork: Node3D = _model.get_node("Fork")
var _front: Node3D = _model.get_node("Fork/Front")
var _rear: Node3D = _model.get_node("Rear")
var _crank: Node3D = _model.get_node("Crank")
var _right: Node3D = _model.get_node("Crank/Right")
var _left: Node3D = _model.get_node("Crank/Left")
var _stand: Node3D = _model.get_node("Stand")

func _init() -> void:
	add_child(_model)

## Angles in radians. Positive travel spins the top forward (-Z).
## Right pedal surface at (.133,.306+.167*cos(crank_angle),.062-.167*sin(crank_angle)).
func roll(wheel_angle: float, crank_angle: float, steer: float, parked: bool) -> void:
	_rear.rotation.x = -wheel_angle
	_front.rotation.x = -wheel_angle
	_fork.rotation.y = steer
	_crank.rotation.x = -crank_angle
	_right.rotation.x = crank_angle
	_left.rotation.x = crank_angle
	_stand.rotation.x = 0.0 if parked else -1.34
