extends Node3D
# The door of a house: it turns on its hinges, inwards.

const OPEN := 1.75

var open := false
var moving := false

@onready var leaf: Node3D = $Leaf
@onready var shape: CollisionShape3D = $Leaf/Shape


func invitation() -> String:
	return "Cerrar la puerta" if open else "Abrir la puerta"


func interact() -> void:
	if moving:
		return
	moving = true
	open = not open
	Sound.play("door", global_position)
	# It never pushes nor traps anyone: it is solid again once there is room.
	shape.disabled = true
	var turn := create_tween().set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	turn.tween_property(leaf, "rotation:y", OPEN if open else 0.0, 0.7)
	await turn.finished
	while _in_the_way():
		await get_tree().physics_frame
	shape.disabled = false
	moving = false


func _in_the_way() -> bool:
	var player: Node3D = get_tree().get_first_node_in_group("player")
	var at := leaf.to_local(player.global_position)
	return absf(at.z) < 0.6 and at.x > -0.5 and at.x < 1.6 and absf(at.y) < 2.5
