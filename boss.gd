extends CharacterBody3D

enum State { SLEEP, ROAR, CHASE, SWIPE, SLAM, CHARGE, DEAD }

const MAX_HEALTH := 45
const BODY_RADIUS := 1.2
const SPEED := 4.0
# Distances from the lair: entering it wakes the beast, going far away sends it back to sleep.
const WAKE_DISTANCE := 14.0
const LEASH := 30.0
const RISE_TIME := 0.8
const ROAR_TIME := 2.2
const SWIPE_REACH := 1.9
const SWIPE_WINDUP := 0.55
const SWIPE_END := 1.25
const SLAM_WINDUP := 0.8
const SLAM_END := 1.9
# Pause before the second slam when enraged; leaves time to roll again.
const SLAM_AGAIN := 1.15
const CHARGE_GAP := 5.0
const CHARGE_SPEED := 15.0
const CHARGE_WINDUP := 0.8
const CHARGE_STOP := 1.7
const CHARGE_END := 2.7
const CHARGE_COOLDOWN := 5.0
const DEATH_TIME := 1.6
const FLASH_TIME := 0.1

const LIGHT := 200

const SHOCKWAVE := preload("res://shockwave.tscn")

var state := State.SLEEP
var health := MAX_HEALTH
var enraged := false
var facing := Vector3.BACK
# Seconds since the current state began; runs faster when enraged.
var time := 0.0
var flash := 0.0
var charge_cooldown := 0.0
var close_attacks := 0
var slams_left := 0
# Whether the current attack has already landed.
var struck := false

@onready var home := global_position
@onready var player: CharacterBody3D = get_tree().get_first_node_in_group("player")
@onready var model: Puppet = $Model


func _ready() -> void:
	# Once the tree has been restored there is nothing left to feed on.
	if Game.tree_restored:
		remove_from_group("quest_target")
		queue_free()
		return
	UI.boss = self
	_enter(State.SLEEP)


func _physics_process(delta: float) -> void:
	var tempo := 1.3 if enraged else 1.0
	time += delta * tempo
	flash -= delta
	charge_cooldown -= delta
	if state == State.DEAD:
		model.glow(Color.TRANSPARENT)
		return

	var offset := _flat(player.global_position - global_position)
	var gap := offset.length() - BODY_RADIUS
	var in_front := facing.dot(offset.normalized()) > 0.2
	var player_from_home := _flat(player.global_position - home).length()
	velocity.x = 0.0
	velocity.z = 0.0
	match state:
		State.SLEEP:
			if player_from_home < WAKE_DISTANCE:
				_enter(State.ROAR)
			elif not _at_home():
				_walk(home - global_position, tempo)
		State.ROAR:
			if time > ROAR_TIME:
				_enter(State.CHASE)
		State.CHASE:
			if player_from_home > LEASH:
				_go_to_sleep()
			elif gap <= SWIPE_REACH - 0.4:
				close_attacks += 1
				slams_left = 2 if enraged else 1
				_enter(State.SLAM if close_attacks % (2 if enraged else 3) == 0 else State.SWIPE)
			elif gap > CHARGE_GAP and charge_cooldown <= 0.0:
				charge_cooldown = CHARGE_COOLDOWN
				_enter(State.CHARGE)
			else:
				_walk(offset, tempo)
		State.SWIPE:
			if time < SWIPE_WINDUP:
				_face(offset)
			elif not struck:
				struck = true
				if gap <= SWIPE_REACH and in_front:
					player.take_damage(1, global_position)
			elif time > SWIPE_END:
				_enter(State.CHASE)
		State.SLAM:
			if time < SLAM_WINDUP:
				_face(offset)
			elif not struck:
				struck = true
				slams_left -= 1
				_shockwave()
			elif slams_left > 0 and time > SLAM_AGAIN:
				_enter(State.SLAM)
			elif time > SLAM_END:
				_enter(State.CHASE)
		State.CHARGE:
			if time < CHARGE_WINDUP:
				_face(offset)
			elif time < CHARGE_STOP and not struck:
				velocity += facing * CHARGE_SPEED * tempo
				if Engine.get_physics_frames() % 5 == 0:
					Game.puff(global_position, Game.STONE, 5, 1.6)
				if gap <= 0.7 and in_front and player.dodge <= 0.0:
					struck = true
					player.take_damage(1, global_position)
			elif time > CHARGE_END:
				_enter(State.CHASE)

	velocity += get_gravity() * delta
	move_and_slide()
	_animate()


func take_damage(amount: int, _direction: Vector3) -> void:
	if state == State.DEAD:
		return
	health -= amount
	flash = FLASH_TIME
	Sound.play("beast_hurt", global_position)
	if health <= 0:
		_die()
	elif not enraged and health <= MAX_HEALTH / 2:
		enraged = true
		_enter(State.ROAR)
		time = RISE_TIME
	elif state == State.SLEEP:
		_enter(State.ROAR)


func _enter(next: State) -> void:
	state = next
	time = 0.0
	struck = false
	var tempo := 1.3 if enraged else 1.0
	match state:
		State.ROAR:
			model.act("rise", 1.53 / RISE_TIME)
			_roar()
		State.SWIPE:
			model.act("z_claw", tempo, 0.65 - SWIPE_WINDUP, 0.15)
			Sound.play("beast_attack", global_position)
		State.SLAM:
			model.act("heavy", tempo, 2.85 - SLAM_WINDUP, 0.2)
			Sound.play("beast_attack", global_position, 0.8)
		State.CHARGE:
			model.act("stagger", 0.9 * tempo, 0.1, 0.2)
			Sound.play("growl", global_position, 0.6)
		State.DEAD:
			model.act("death", 2.4 / DEATH_TIME * 0.7)


func awake() -> bool:
	return state != State.SLEEP and state != State.DEAD


func _roar() -> void:
	# Getting up comes first, unless rage caught it standing.
	await get_tree().create_timer(0.1 if enraged else RISE_TIME, false).timeout
	if state == State.ROAR:
		model.act("stagger", 0.7, 0.05, 0.2)
		Sound.play("roar", global_position)
		player.camera_rig.shake(0.7)


func _go_to_sleep() -> void:
	health = MAX_HEALTH
	enraged = false
	_enter(State.SLEEP)


func _die() -> void:
	_enter(State.DEAD)
	remove_from_group("enemies")
	$Spores.emitting = false
	get_tree().call_group("shockwaves", "queue_free")
	$CollisionShape3D.set_deferred("disabled", true)
	Sound.play("beast_die", global_position)
	Game.hit_stop(0.35)
	Game.sparks(global_position + Vector3.UP * 2.0, Color("b060ff"), 80, 11.0)
	var orb: Node3D = preload("res://light_orb.tscn").instantiate()
	orb.amount = LIGHT
	get_parent().add_child(orb)
	orb.global_position = global_position + Vector3.UP * 2.0
	var tween := create_tween()
	# The tree wakes up once the beast has fallen.
	tween.tween_callback(remove_from_group.bind("quest_target")).set_delay(DEATH_TIME)
	tween.tween_property(model, "position:y", -2.2, 2.5).set_delay(1.0)
	tween.tween_callback(queue_free)


func _shockwave() -> void:
	var wave: Node3D = SHOCKWAVE.instantiate()
	get_parent().add_child(wave)
	wave.global_position = global_position + facing * BODY_RADIUS
	Game.sparks(wave.global_position, Color("c9a27a"), 50, 9.0)
	Game.puff(wave.global_position, Game.STONE, 30, 2.6)
	Sound.play("thump", global_position)
	Sound.play("stones", global_position)
	player.camera_rig.shake(0.6)


func _walk(way: Vector3, tempo: float) -> void:
	_face(way)
	velocity += facing * SPEED * tempo


func _face(way: Vector3) -> void:
	if _flat(way) != Vector3.ZERO:
		facing = _flat(way).normalized()


func _flat(vector: Vector3) -> Vector3:
	return Vector3(vector.x, 0, vector.z)


func _at_home() -> bool:
	return _flat(home - global_position).length() < 0.5


func _animate() -> void:
	var tempo := 1.3 if enraged else 1.0
	var warning := false
	match state:
		State.SLEEP:
			if _at_home():
				model.pose("rise", 0.02)
			else:
				model.loop("z_walk", 1.7)
		State.CHASE:
			model.loop("z_walk", 1.7 * tempo)
		State.SWIPE:
			warning = time < SWIPE_WINDUP
		State.SLAM:
			warning = time < SLAM_WINDUP
		State.CHARGE:
			warning = time < CHARGE_WINDUP
			if not warning:
				if time < CHARGE_STOP and not struck:
					model.loop("sprint", 1.5 * tempo)
				else:
					model.loop("z_idle", 1.4, 0.3)
	model.face(facing, get_physics_process_delta_time() * 0.6)
	# White when hurt, golden to warn that an attack is coming.
	model.glow(Color(1, 0.93, 0.85, 0.5) if flash > 0.0 else Color(1, 0.72, 0.2, 0.45) if warning else Color.TRANSPARENT)
