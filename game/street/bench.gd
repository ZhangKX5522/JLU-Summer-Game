extends Node3D
## Width 2.35 m. Seat surface .46 m, front lip -.228 m, facing -Z.
## Ground pivot is centered directly beneath the seat.
const BENCH := preload("res://street/furniture.scn")
func _init() -> void:
	add_child(BENCH.instantiate())
