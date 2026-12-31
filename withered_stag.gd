extends CharacterBody3D
# A stag of the deep forest taken by the roots. It charges in a straight line: whoever steps aside in front of a tree or
# a rock leaves it dazed against it.

enum State { CALM, CHASE, READY, CHARGE, SKID, GORE, FLEE, DAZED, DEAD }

const BODY_RADIUS := 0.8
const MAX_HEALTH := 9
const LIGHT := 40
const SIGHT := 17.0
# Farther than this it forgets.
const LEASH := 34.0
const RUN := 6.0
const TURN := 3.2
# From where it charges, how long it warns, how fast it goes, how much it can still turn and how long it lasts.
const CHARGE_FROM := 4.5
const CHARGE_TO := 15.0
const WARNING := 0.85
const CHARGE_SPEED := 13.0
const CHARGE_TURN := 0.5
const CHARGE_TIME := 1.7
const CHARGE_DAMAGE := 2
const SKID_TIME := 0.7
const CHARGE_REST := 0.9
const GORE_REACH := 2.5
const GORE_HIT := 0.55
const GORE_TIME := 1.1
# After goring, or when something is in its way, it runs off to have room for another charge.
const FLEE_TIME := 1.3
const PATIENCE := 0.5
const DAZE_TIME := 2.6
const FLINCH_TIME := 0.5
# A blow with this strength, that of the last of a combo or of the slash of light, stops it even while it charges.
const STRONG := 1.5
const FLASH_TIME := 0.12

var state := State.CALM
var health := MAX_HEALTH
# Seconds in the current state, and how long it will stay dazed.
var time := 0.0
var daze := 0.0
var rest := 0.0
var flash := 0.0
var struck := false
var steps := 0.0
# Seconds pushing against something it did not see.
var stuck := 0.0

@onready var player: CharacterBody3D = get_tree().get_first_node_in_group("player")
@onready var model: Puppet = $Model


func _ready() -> void:
	rotation.y = randf() * TAU
	_enter(State.CALM)
	model.animation.seek(randf() * 4.0)


func _physics_process(delta: float) -> void:
	time += delta
	rest -= delta
	flash -= delta
	velocity += get_gravity() * delta
	var offset := player.global_position - global_position
	# With the height, like the others.
	var distance := offset.length()
	offset.y = 0.0
	var facing := _facing()
	# Metres to the player ahead of it and to its side.
	var ahead := offset.dot(facing)
	var aside := absf(offset.dot(facing.cross(Vector3.UP)))
	var near := absf(player.global_position.y - global_position.y) < 2.0
	var speed := 0.0
	match state:
		State.CALM:
			if distance < SIGHT and player.health > 0:
				Sound.play("beast_hurt", global_position, 0.8)
				_enter(State.CHASE)
		State.CHASE:
			_turn(_way(offset, minf(distance, 4.0)), TURN * delta)
			var aimed := ahead > 0.0 and aside < 0.15 * ahead + 0.2
			if distance > LEASH or player.health <= 0:
				_enter(State.CALM)
			elif rest <= 0.0 and near and distance < GORE_REACH and aimed:
				_enter(State.GORE)
			elif rest <= 0.0 and aimed and distance > CHARGE_FROM and distance < CHARGE_TO and _open(player.global_position - global_position):
				_enter(State.READY)
			elif distance > GORE_REACH - 0.4:
				speed = RUN if ahead > 0.0 else RUN * 0.4
			_gait(speed)
			stuck = stuck + delta if speed > 0.0 and get_real_velocity().length() < 0.6 else 0.0
			if stuck > PATIENCE:
				_enter(State.FLEE)
		State.READY:
			_turn(offset, TURN * delta)
			if time > WARNING:
				_enter(State.CHARGE)
		State.CHARGE:
			speed = CHARGE_SPEED
			if ahead > 0.0:
				_turn(offset, CHARGE_TURN * delta)
			if near and ahead > -0.3 and ahead < 2.0 and aside < 0.8 and player.dodge <= 0.0:
				player.take_damage(CHARGE_DAMAGE, global_position)
				_enter(State.SKID)
			elif time > 0.1 and _crashed(facing):
				_crash()
			elif time > CHARGE_TIME or ahead < -5.0:
				_enter(State.SKID)
		State.SKID:
			speed = CHARGE_SPEED * maxf(0.0, 1.0 - time / SKID_TIME)
			if time > SKID_TIME:
				rest = CHARGE_REST
				_enter(State.CHASE)
		State.GORE:
			if time < GORE_HIT:
				_turn(offset, TURN * 0.5 * delta)
			elif not struck:
				struck = true
				if near and ahead > -0.3 and ahead < GORE_REACH + 0.2 and aside < 1.1:
					player.take_damage(1, global_position)
			elif time > GORE_TIME:
				_enter(State.FLEE)
		State.FLEE:
			_turn(_way(-offset, 7.0), TURN * 1.6 * delta)
			speed = RUN * 1.4
			_gait(speed)
			if time > FLEE_TIME:
				_enter(State.CHASE)
		State.DAZED:
			if time > daze:
				rest = 0.0
				_enter(State.FLEE if distance < CHARGE_FROM else State.CHASE)

	facing = _facing()
	var pull := 60.0 if state == State.CHARGE else 24.0
	velocity.x = move_toward(velocity.x, facing.x * speed, pull * delta)
	velocity.z = move_toward(velocity.z, facing.z * speed, pull * delta)
	move_and_slide()
	_lean(delta)
	_hooves(delta)
	# White when hurt, golden to warn that an attack is coming.
	var warning := state == State.READY or state == State.GORE and time < GORE_HIT
	model.glow(Color(1, 0.93, 0.85, 0.5) if flash > 0.0 else Color(1, 0.72, 0.2, 0.45) if warning else Color.TRANSPARENT)


# The direction carries the strength of the blow in its length.
func take_damage(amount: int, direction: Vector3) -> void:
	if state == State.DEAD:
		return
	health -= amount
	flash = FLASH_TIME
	$Bar.show()
	$Bar.set_instance_shader_parameter("ratio", maxf(health, 0) / float(MAX_HEALTH))
	Sound.play("beast_hurt", global_position, 1.2)
	if health <= 0:
		_die()
	elif state == State.READY or state == State.GORE and not struck or direction.length() > STRONG and state != State.DAZED:
		daze = FLINCH_TIME
		_enter(State.DAZED)
	elif state == State.CALM:
		_enter(State.CHASE)


func _enter(next: State) -> void:
	state = next
	time = 0.0
	stuck = 0.0
	struck = false
	match state:
		State.CALM:
			model.loop("look", 1.0, 0.4)
		State.READY:
			model.act("ready", 1.0, 0.0, 0.15)
			Sound.play("growl", global_position, 0.6)
		State.CHARGE:
			model.loop("charge", 1.5, 0.1)
			Sound.play("beast_attack", global_position, 1.2)
			# It runs past whoever rolls out of its way.
			add_collision_exception_with(player)
		State.GORE:
			model.act("gore", 1.0, 0.0, 0.12)
			Sound.play("lash", global_position, 0.7)
		State.DAZED:
			if daze > FLINCH_TIME:
				model.loop("daze", 1.0, 0.15)
			else:
				model.act("hit")
	if state != State.CHARGE and state != State.SKID:
		remove_collision_exception_with(player)


func _facing() -> Vector3:
	return Vector3(sin(rotation.y), 0, cos(rotation.y))


func _turn(way: Vector3, most: float) -> void:
	if way != Vector3.ZERO:
		rotation.y = rotate_toward(rotation.y, atan2(way.x, way.z), most)


# Whether nothing solid stands between it and there.
func _open(way: Vector3) -> bool:
	var from := global_position + Vector3.UP * 0.9
	var ray := PhysicsRayQueryParameters3D.create(from, from + way, 1, [get_rid(), player.get_rid()])
	return get_world_3d().direct_space_state.intersect_ray(ray).is_empty()


# The heading nearest to the wished one with that many metres free, along the slope.
func _way(wished: Vector3, room: float) -> Vector3:
	for off: float in [0.0, 0.5, -0.5, 1.0, -1.0, 1.6, -1.6]:
		var way := wished.normalized().rotated(Vector3.UP, off)
		if _open((way.slide(get_floor_normal()) if is_on_floor() else way) * room):
			return way
	return wished


func _crashed(facing: Vector3) -> bool:
	for i in get_slide_collision_count():
		var hit := get_slide_collision(i)
		if hit.get_collider() is not CharacterBody3D and hit.get_normal().dot(facing) < -0.6 and hit.get_normal().y < 0.7:
			return true
	return false


func _crash() -> void:
	daze = DAZE_TIME
	_enter(State.DAZED)
	velocity = Vector3.ZERO
	var brow := global_position + _facing() * 1.6 + Vector3.UP * 1.2
	Sound.play("thump", brow)
	Sound.play("crack", brow)
	Game.sparks(brow, Color("c9a27a"), 24, 5.0)
	Game.puff(global_position + _facing() * 1.6, Game.EARTH, 8, 1.2)
	if global_position.distance_to(player.global_position) < 12.0:
		player.camera_rig.shake(0.35)


func _gait(speed: float) -> void:
	if speed > 0.0:
		model.loop("run", speed / 9.0, 0.2)
	else:
		model.loop("stand", 1.0, 0.3)


# Along the slope under its feet.
func _lean(delta: float) -> void:
	var tilt := 0.0
	if is_on_floor():
		tilt = asin(clampf(get_floor_normal().dot(_facing()), -0.6, 0.6))
	model.rotation.x = lerpf(model.rotation.x, tilt, 1.0 - exp(-8.0 * delta))


func _hooves(delta: float) -> void:
	steps += Vector2(velocity.x, velocity.z).length() * delta
	if steps > 3.0 and is_on_floor():
		steps = 0.0
		Sound.play("step_earth", global_position, 0.6)
		if state == State.CHARGE:
			Game.puff(global_position, Game.EARTH, 2, 0.7)


func _die() -> void:
	_enter(State.DEAD)
	set_physics_process(false)
	remove_from_group("enemies")
	$Feet.set_deferred("disabled", true)
	$Trunk.set_deferred("disabled", true)
	$Bar.hide()
	$Spores.emitting = false
	model.glow(Color.TRANSPARENT)
	model.act("death", 0.8)
	Sound.play("beast_die", global_position, 1.3)
	Sound.play("crack", global_position)
	preload("res://enemy.gd").remains(self, model, LIGHT)
