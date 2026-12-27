extends CharacterBody3D

const BODY_RADIUS := 0.4
const SPEED := 3.0
const SIGHT := 8.0
const REACH := 1.3
const WINDUP := 0.4
const ATTACK_COOLDOWN := 1.0
const KNOCKBACK := 6.0
const STUN_TIME := 0.25

var health := 3
var stun := 0.0
var windup := 0.0
var cooldown := 0.0

@onready var player: CharacterBody3D = get_tree().get_first_node_in_group("player")


func _physics_process(delta: float) -> void:
	var offset := player.global_position - global_position
	offset.y = 0.0
	var distance := offset.length()
	cooldown -= delta

	if stun > 0.0:
		stun -= delta
	else:
		velocity.x = 0.0
		velocity.z = 0.0
		if windup > 0.0:
			windup -= delta
			if windup <= 0.0:
				cooldown = ATTACK_COOLDOWN
				if distance <= REACH:
					player.take_damage(1)
		elif distance <= REACH:
			if cooldown <= 0.0:
				windup = WINDUP
		elif distance <= SIGHT:
			var direction := offset.normalized()
			velocity.x = direction.x * SPEED
			velocity.z = direction.z * SPEED

	# White while stunned, yellow to warn that an attack is coming.
	$Sprite3D.set_instance_shader_parameter("glow", Color(1, 1, 1, 0.8) if stun > 0.0 else Color(1, 0.75, 0.2, 0.4) if windup > 0.0 else Color.TRANSPARENT)
	velocity += get_gravity() * delta
	move_and_slide()


func take_damage(amount: int, direction: Vector3) -> void:
	health -= amount
	if health <= 0:
		queue_free()
		return
	stun = STUN_TIME
	windup = 0.0
	velocity = direction * KNOCKBACK
