extends Node3D

const SPEED := 10.0
const MAX_RADIUS := 11.0
const THICKNESS := 0.6
# Whoever is higher than this lets it pass below.
const HEIGHT := 0.5

var radius := 0.5
var struck := false

@onready var player: CharacterBody3D = get_tree().get_first_node_in_group("player")


func _physics_process(delta: float) -> void:
	radius += SPEED * delta
	$Ring.scale = Vector3(radius, 1, radius)
	$Ring.transparency = smoothstep(MAX_RADIUS * 0.7, MAX_RADIUS, radius)
	var offset := player.global_position - global_position
	# Rolling or jumping lets the wave pass by; it only hurts once.
	if not struck and player.dodge <= 0.0 and offset.y < HEIGHT and absf(Vector2(offset.x, offset.z).length() - radius) < THICKNESS:
		struck = true
		player.take_damage(1, global_position)
	if radius > MAX_RADIUS:
		queue_free()
