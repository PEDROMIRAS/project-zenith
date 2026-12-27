extends CharacterBody3D

const SPEED := 5.0
const MAX_HEALTH := 5
const ATTACK_REACH := 1.8
const ATTACK_COOLDOWN := 0.4
const SLASH_TIME := 0.12

var health := MAX_HEALTH
var facing := Vector3.BACK
var cooldown := 0.0


func _ready() -> void:
	_update_health_label()


func _physics_process(delta: float) -> void:
	var input := Input.get_vector("move_left", "move_right", "move_forward", "move_back")
	velocity.x = input.x * SPEED
	velocity.z = input.y * SPEED
	velocity += get_gravity() * delta
	move_and_slide()
	if input != Vector2.ZERO:
		facing = Vector3(input.x, 0, input.y).normalized()
	if input.x != 0.0:
		$Sprite3D.flip_h = input.x < 0.0

	cooldown -= delta
	$Slash.visible = cooldown > ATTACK_COOLDOWN - SLASH_TIME
	if Input.is_action_pressed("attack") and cooldown <= 0.0:
		attack()


func attack() -> void:
	cooldown = ATTACK_COOLDOWN
	$Slash.position = facing + Vector3.UP
	$Slash.flip_h = facing.x < 0.0
	$Slash.show()
	for enemy in get_tree().get_nodes_in_group("enemies"):
		var offset: Vector3 = enemy.global_position - global_position
		offset.y = 0.0
		if offset.length() <= ATTACK_REACH and facing.dot(offset.normalized()) > 0.3:
			enemy.take_damage(1, offset.normalized())


func take_damage(amount: int) -> void:
	if health <= 0:
		return
	health -= amount
	_update_health_label()
	$Sprite3D.modulate = Color.RED
	create_tween().tween_property($Sprite3D, "modulate", Color.WHITE, 0.25)
	if health <= 0:
		get_tree().reload_current_scene.call_deferred()


func _update_health_label() -> void:
	$HUD/Health.text = "Vida: %d/%d" % [health, MAX_HEALTH]
