extends CharacterBody3D

enum State { SLEEP, ROAR, CHASE, SWIPE, SLAM, CHARGE, DEAD }

const MAX_HEALTH := 30
const BODY_RADIUS := 1.2
const SPEED := 4.0
# Distances from the lair: entering it wakes the beast, going far away sends it back to sleep.
const WAKE_DISTANCE := 14.0
const LEASH := 30.0
const RISE_TIME := 0.6
const ROAR_TIME := 1.7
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
const DEATH_TIME := 1.2
const FLASH_TIME := 0.1

# First column of each animation in the sheet, whose rows are front, back and side.
const IDLE := 0
const WALK := 2
const SWIPE := 6
const SLAM := 9
const CHARGE := 12
const ROAR := 15
const DEATH := 16
const ASLEEP := 18

const SHOCKWAVE := preload("res://shockwave.tscn")

var state := State.SLEEP
var health := MAX_HEALTH
var enraged := false
var facing := Vector3.BACK
# Seconds since the current state began; runs faster when enraged.
var time := 0.0
var clock := 0.0
var flash := 0.0
var charge_cooldown := 0.0
var close_attacks := 0
var slams_left := 0
# Whether the current attack has already landed.
var struck := false

@onready var home := global_position
@onready var player: CharacterBody3D = get_tree().get_first_node_in_group("player")


func _ready() -> void:
	$HUD/Bar.max_value = MAX_HEALTH
	$HUD/Bar.value = health


func _physics_process(delta: float) -> void:
	var tempo := 1.3 if enraged else 1.0
	time += delta * tempo
	clock += delta * tempo
	flash -= delta
	charge_cooldown -= delta
	if state == State.DEAD:
		_animate()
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
					player.take_damage(1)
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
				if gap <= 0.7 and in_front and player.dodge <= 0.0:
					struck = true
					player.take_damage(1)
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
	$HUD/Bar.value = health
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
	$HUD.visible = state != State.SLEEP and state != State.DEAD


func _go_to_sleep() -> void:
	health = MAX_HEALTH
	enraged = false
	$HUD/Bar.value = health
	_enter(State.SLEEP)


func _die() -> void:
	_enter(State.DEAD)
	remove_from_group("enemies")
	get_tree().call_group("shockwaves", "queue_free")
	$CollisionShape3D.set_deferred("disabled", true)
	var tween := create_tween()
	# The tree wakes up once the beast has fallen.
	tween.tween_callback(remove_from_group.bind("quest_target")).set_delay(DEATH_TIME)
	tween.tween_property($Sprite3D, "transparency", 1.0, 1.5).set_delay(1.0)
	tween.tween_callback(queue_free)


func _shockwave() -> void:
	var wave: Node3D = SHOCKWAVE.instantiate()
	get_parent().add_child(wave)
	wave.global_position = global_position + facing * BODY_RADIUS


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
	var column := WALK + int(clock * 6.0) % 4
	var warning := false
	match state:
		State.SLEEP:
			if _at_home():
				column = ASLEEP
		State.ROAR:
			column = ROAR if time > RISE_TIME else ASLEEP - int(time / RISE_TIME * 3.0)
		State.SWIPE:
			warning = time < SWIPE_WINDUP
			column = SWIPE if warning else SWIPE + 1 if time < SWIPE_WINDUP + 0.12 else SWIPE + 2
		State.SLAM:
			warning = time < SLAM_WINDUP
			column = SLAM if warning else SLAM + 1 if time < SLAM_WINDUP + 0.3 else SLAM + 2
		State.CHARGE:
			warning = time < CHARGE_WINDUP
			column = CHARGE if warning else CHARGE + 1 + int(clock * 9.0) % 2 if time < CHARGE_STOP and not struck else IDLE + int(clock * 3.0) % 2
		State.DEAD:
			column = DEATH + mini(int(time / DEATH_TIME * 3.0), 2)
	var view: Vector3 = player.seen_from_camera(facing)
	var row := 2 if absf(view.x) > absf(view.z) else 0 if view.z > 0.0 else 1
	$Sprite3D.frame_coords = Vector2i(column, row)
	$Sprite3D.flip_h = view.x < 0.0 and row == 2
	# White when hurt, yellow to warn that an attack is coming.
	$Sprite3D.set_instance_shader_parameter("glow", Color(1, 1, 1, 0.8) if flash > 0.0 else Color(1, 0.75, 0.2, 0.3) if warning else Color.TRANSPARENT)
