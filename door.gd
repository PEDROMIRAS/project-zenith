extends Node3D
# A door that takes the player somewhere else in the same world.

@export var text := "Entrar"
@export var target := Vector3.ZERO
# Where the player looks on the other side.
@export var way := Vector3.FORWARD


func invitation() -> String:
	return text


func interact() -> void:
	Sound.play("wood", global_position, 0.7)
	UI.passage(func() -> void:
		var player: CharacterBody3D = get_tree().get_first_node_in_group("player")
		player.position = target
		player.velocity = Vector3.ZERO
		player.facing = way
		player.camera_rig.rotation = Vector3(deg_to_rad(-12), atan2(-way.x, -way.z), 0))
