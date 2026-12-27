extends CharacterBody3D

const SPEED := 6.5
const MAX_HEALTH := 5
# From the edge of the enemy, whatever its size.
const ATTACK_REACH := 1.4
const ATTACK_COOLDOWN := 0.4
const ATTACK_TIME := 0.27
const SLASH_TIME := 0.12
const DODGE_SPEED := 13.0
const DODGE_TIME := 0.35
const DODGE_COOLDOWN := 0.7

# First column of each animation in the sheet, whose rows are front, back and side.
const IDLE := 0
const WALK := 2
const ATTACK := 8
const ROLL := 11

var health := MAX_HEALTH
var facing := Vector3.BACK
var cooldown := 0.0
var dodge := 0.0
var dodge_cooldown := 0.0
var clock := 0.0

@onready var camera_rig: Node3D = $CameraRig


func _ready() -> void:
	_update_health_label()


func _physics_process(delta: float) -> void:
	var input := Input.get_vector("move_left", "move_right", "move_forward", "move_back")
	var direction := Vector3(input.x, 0, input.y).rotated(Vector3.UP, camera_rig.rotation.y)
	cooldown -= delta
	dodge -= delta
	dodge_cooldown -= delta
	if dodge <= 0.0:
		if direction != Vector3.ZERO:
			facing = direction.normalized()
		if Input.is_action_just_pressed("dodge") and dodge_cooldown <= 0.0:
			dodge = DODGE_TIME
			dodge_cooldown = DODGE_COOLDOWN
		elif Input.is_action_pressed("attack") and cooldown <= 0.0:
			attack()
	var motion := facing * DODGE_SPEED if dodge > 0.0 else direction * SPEED
	velocity.x = motion.x
	velocity.z = motion.z
	velocity += get_gravity() * delta
	move_and_slide()

	$Slash.visible = dodge <= 0.0 and cooldown > ATTACK_COOLDOWN - SLASH_TIME
	clock += delta
	_animate(direction != Vector3.ZERO)


func attack() -> void:
	cooldown = ATTACK_COOLDOWN
	$Slash.position = facing + Vector3.UP
	$Slash.flip_h = seen_from_camera(facing).x < 0.0
	$Slash.show()
	for enemy in get_tree().get_nodes_in_group("enemies"):
		var offset: Vector3 = enemy.global_position - global_position
		offset.y = 0.0
		if offset.length() - enemy.BODY_RADIUS <= ATTACK_REACH and facing.dot(offset.normalized()) > 0.3:
			enemy.take_damage(1, offset.normalized())


func take_damage(amount: int) -> void:
	if health <= 0 or dodge > 0.0:
		return
	health -= amount
	_update_health_label()
	$Sprite3D.modulate = Color.RED
	create_tween().tween_property($Sprite3D, "modulate", Color.WHITE, 0.25)
	if health <= 0:
		get_tree().reload_current_scene.call_deferred()


func _animate(moving: bool) -> void:
	var view := seen_from_camera(facing)
	var row := 2 if absf(view.x) > absf(view.z) else 0 if view.z > 0.0 else 1
	var column := IDLE + int(clock * 1.6) % 2
	var since_attack := ATTACK_COOLDOWN - cooldown
	if dodge > 0.0:
		column = ROLL + mini(int((1.0 - dodge / DODGE_TIME) * 4.0), 3)
	elif since_attack < ATTACK_TIME:
		column = ATTACK + int(since_attack / ATTACK_TIME * 3.0)
	elif moving:
		column = WALK + int(clock * 13.0) % 6
	$Sprite3D.frame_coords = Vector2i(column, row)
	$Sprite3D.flip_h = view.x < 0.0 and row == 2


func seen_from_camera(direction: Vector3) -> Vector3:
	return direction.rotated(Vector3.UP, -camera_rig.rotation.y)


func _update_health_label() -> void:
	$HUD/Health.text = "Vida: %d/%d" % [health, MAX_HEALTH]
