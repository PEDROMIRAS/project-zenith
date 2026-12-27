extends Node3D
# Light on its way to the player: left by a creature, or lost by the player when falling.

const REACH := 1.6
const WAIT := 0.45

var amount := 10
# Lost light stays where it fell until somebody walks over it.
var lost := false
var time := 0.0
var speed := 0.0
var drift := Vector3(randf_range(-1.5, 1.5), 3.0, randf_range(-1.5, 1.5))

@onready var player: CharacterBody3D = get_tree().get_first_node_in_group("player")


func _ready() -> void:
	if lost:
		scale = Vector3.ONE * 1.8


func _physics_process(delta: float) -> void:
	time += delta
	$Glow.position.y = (0.8 if lost else 0.0) + sin(time * 2.5) * 0.08
	var offset := player.global_position + Vector3.UP - global_position
	if lost:
		if player.health > 0 and offset.length() < REACH + 0.6:
			lost = false
			Game.lost_light = 0
			UI.toast("Has recuperado tu luz")
		return
	if time < WAIT:
		global_position += drift * delta
		drift *= exp(-5.0 * delta)
		return
	speed += 40.0 * delta
	global_position = global_position.move_toward(player.global_position + Vector3.UP, speed * delta)
	if offset.length() < 0.5:
		var before := Game.light
		Game.earn(amount)
		# Recovered light must not grow with the charm.
		if scale.x > 1.5:
			Game.light = before + amount
		Sound.play("light", Vector3.INF, randf_range(1.0, 1.3))
		queue_free()
