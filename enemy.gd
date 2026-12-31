extends CharacterBody3D

# How often it leaves something it still carried from its former life.
const DROP := 0.35
# A villager withered by the dark roots.

const BODY_RADIUS := 0.4
const MAX_HEALTH := 3
const SPEED := 3.0
const SIGHT := 10.0
const REACH := 1.4
const WINDUP := 0.45
const ATTACK_COOLDOWN := 1.1
const KNOCKBACK := 6.0
const STUN_TIME := 0.4
const LIGHT := 12

var health := MAX_HEALTH
var stun := 0.0
var windup := 0.0
var cooldown := 0.0
var alert := false
var pace := randf_range(0.85, 1.15)

@onready var player: CharacterBody3D = get_tree().get_first_node_in_group("player")
@onready var model: Puppet = $Model


func _ready() -> void:
	model.rotation.y = randf() * TAU
	model.loop("z_idle", pace)
	model.animation.seek(randf())


func _physics_process(delta: float) -> void:
	velocity += get_gravity() * delta
	if health <= 0:
		velocity.x = move_toward(velocity.x, 0.0, 12.0 * delta)
		velocity.z = move_toward(velocity.z, 0.0, 12.0 * delta)
		move_and_slide()
		return
	var offset := player.global_position - global_position
	# With the height: the rooms of the inn are right below the valley.
	var distance := offset.length()
	offset.y = 0.0
	var way := offset.normalized()
	cooldown -= delta
	if stun > 0.0:
		stun -= delta
		velocity.x = move_toward(velocity.x, 0.0, 18.0 * delta)
		velocity.z = move_toward(velocity.z, 0.0, 18.0 * delta)
	else:
		velocity.x = 0.0
		velocity.z = 0.0
		if windup > 0.0:
			windup -= delta
			model.face(offset, delta * 0.4)
			if windup <= 0.0:
				cooldown = ATTACK_COOLDOWN
				if distance <= REACH + 0.2:
					player.take_damage(1, global_position)
		elif cooldown > ATTACK_COOLDOWN - 0.5:
			pass
		elif distance <= REACH:
			model.face(offset, delta)
			if cooldown <= 0.0 and player.health > 0:
				windup = WINDUP
				model.act("z_claw", 1.0, 0.65 - WINDUP)
				Sound.play("lash", global_position)
			else:
				model.loop("z_idle", pace)
		elif distance <= SIGHT and player.health > 0:
			if not alert:
				alert = true
				Sound.play("growl", global_position, pace)
			velocity.x = way.x * SPEED * pace
			velocity.z = way.z * SPEED * pace
			model.face(offset, delta * 0.6)
			model.loop("z_walk", 1.9 * pace)
		else:
			alert = false
			model.loop("z_idle", pace)

	# White when hurt, golden to warn that an attack is coming.
	model.glow(Color(1, 0.93, 0.85, 0.7 * clampf(stun / STUN_TIME * 2.0 - 1.0, 0.0, 1.0)) if stun > 0.0 else Color(1, 0.72, 0.2, 0.5) if windup > 0.0 else Color.TRANSPARENT)
	move_and_slide()


# The direction carries the strength of the blow in its length.
func take_damage(amount: int, direction: Vector3) -> void:
	health -= amount
	velocity.x = direction.x * KNOCKBACK
	velocity.z = direction.z * KNOCKBACK
	windup = 0.0
	stun = STUN_TIME
	$Bar.show()
	$Bar.set_instance_shader_parameter("ratio", maxf(health, 0) / float(MAX_HEALTH))
	if health <= 0:
		_die()
	else:
		model.act("hit_head" if health % 2 else "hit", 0.8)
		Sound.play("lash", global_position, 1.3)


func _die() -> void:
	remove_from_group("enemies")
	$CollisionShape3D.set_deferred("disabled", true)
	axis_lock_linear_y = true
	$Bar.hide()
	$Spores.emitting = false
	model.glow(Color.TRANSPARENT)
	model.act("death", 1.5)
	Sound.play("die", global_position)
	Sound.play("crack", global_position)
	remains(self, model, LIGHT)


# What any creature leaves when it falls: its light, perhaps something else, and the body until the earth takes it back.
static func remains(body: Node3D, shape: Node3D, light: int) -> void:
	Game.sparks(body.global_position + Vector3.UP, Color("b060ff"), 30, 5.0)
	var orb: Node3D = preload("res://light_orb.tscn").instantiate()
	orb.amount = light
	body.get_parent().add_child(orb)
	orb.global_position = body.global_position + Vector3.UP
	if randf() < DROP:
		var thing: Node3D = preload("res://pickup.tscn").instantiate()
		thing.item = ["apple", "oil"].pick_random()
		body.get_parent().add_child(thing)
		thing.global_position = body.global_position
	var tween := body.create_tween()
	tween.tween_callback(func() -> void: Game.puff(body.global_position, Game.EARTH, 8, 1.0)).set_delay(2.2)
	tween.tween_property(shape, "position:y", -0.7, 1.6)
	tween.tween_callback(body.queue_free)
