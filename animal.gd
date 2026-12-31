extends Node3D
# An animal that minds its own business and keeps away from people. Nothing hurts it.

# far: from where it is seen; fear: how near one may come; walk and run: metres per second; roam: how far from home it goes.
const KINDS := {
	stag = { far = 130.0, fear = 14.0, run = 10.0, roam = 0.0, tall = 1.0, calm = ["eat", "look", "stand", "eat"] },
	doe = { far = 130.0, fear = 14.0, run = 10.0, roam = 0.0, tall = 1.0, calm = ["eat", "eat", "look", "stand"] },
	rabbit = { far = 45.0, fear = 7.0, run = 7.5, roam = 6.0, walk = 3.0, stroll = "run", tall = 0.2, calm = ["stand", "look", "stand"] },
	hen = { far = 60.0, fear = 1.8, run = 2.4, roam = 5.0, walk = 0.45, stroll = "walk", tall = 0.25, calm = ["eat", "eat", "stand"], voice = "cluck" },
	rooster = { far = 60.0, fear = 1.8, run = 2.4, roam = 5.0, walk = 0.5, stroll = "walk", tall = 0.3, calm = ["stand", "eat", "stand"] },
	raven = { far = 150.0, fear = 8.0, run = 8.0, calm = ["stand"], voice = "caw" },
	fish = { far = 30.0, run = 0.7, calm = ["run"] },
	butterfly = { far = 28.0, run = 0.9, calm = ["run"] },
}

@export_enum("stag", "doe", "rabbit", "hen", "rooster", "raven", "fish", "butterfly") var kind := "hen"
# A raven that never lands.
@export var aloft := false
# Whether it only comes back once the tree is healed.
@export var after := false

var about: Dictionary
var home: Vector3
var velocity := Vector3.ZERO
var goal := Vector3.INF
# Until it changes its mind, and while it is frightened.
var patience := 0.0
var fright := 0.0
var steering := 0.0
var turn := randf() * TAU
var moves: AnimationPlayer
var data: Object
# The body of the ground: its slopes are told by the heights, and at the foot of a wall it would hide every way.
var soil: RID
var player: Node3D


func _ready() -> void:
	if after and not Game.tree_restored:
		set_physics_process(false)
		queue_free()
		return
	about = KINDS[kind]
	home = position
	var body: Node3D = load("res://models/animals/%s.glb" % kind).instantiate()
	add_child(body)
	moves = body.find_child("AnimationPlayer")
	for mesh: MeshInstance3D in body.find_children("*", "MeshInstance3D", true, false):
		mesh.visibility_range_end = about.far
		if about.far < 40.0:
			mesh.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	rotation.y = randf() * TAU
	_rest()
	# Not all of them at once.
	moves.advance(randf() * moves.current_animation_length)
	if aloft:
		fright = INF


func _physics_process(delta: float) -> void:
	if data == null:
		data = get_parent().get_node("Terrain3D").data
		soil = get_parent().get_node("Terrain3D").collision.get_rid()
		player = get_tree().get_first_node_in_group("player")
	var from_eye := global_position.distance_to(get_viewport().get_camera_3d().global_position)
	# Out of sight it waits, and those that fled come home.
	if from_eye > about.far + 5.0:
		moves.pause()
		if not aloft and home.distance_to(_person()) > about.far:
			position = home
			fright = 0.0
			_rest()
		return
	if not moves.is_playing():
		moves.play()
	patience -= delta
	match kind:
		"raven":
			_fly(delta)
		"fish", "butterfly":
			_drift(delta)
		_:
			_walk(delta)


# Where the player is; far away in the title, where there is none.
func _person() -> Vector3:
	return player.position if is_instance_valid(player) else Vector3(0, 9999, 0)


# --- on the ground

func _walk(delta: float) -> void:
	var away := position - _person()
	if away.length() < about.fear * (1.0 if fright <= 0.0 else 1.8):
		if fright <= 0.0 and about.has("voice"):
			Sound.play(about.voice, position)
		fright = 1.2
		away.y = 0.0
		goal = position + away.normalized() * 12.0
	fright -= delta
	if fright <= 0.0 and patience <= 0.0:
		if goal == Vector3.INF and about.roam > 0.0:
			goal = home + Vector3(randf_range(-1, 1), 0, randf_range(-1, 1)) * about.roam
			patience = 6.0
		else:
			_rest()
	if goal == Vector3.INF:
		return
	var way := goal - position
	way.y = 0.0
	if fright <= 0.0 and (way.length() < 0.4 or about.roam == 0.0):
		_rest()
		return
	steering -= delta
	if steering <= 0.0:
		steering = 0.2
		turn = _open_way(atan2(way.x, way.z))
		if is_nan(turn):
			turn = rotation.y
			_rest()
			return
	var speed: float = about.run if fright > 0.0 else about.walk
	# The hens hurry with the steps of their walk.
	var step: String = "run" if fright > 0.0 and moves.has_animation("run") else about.stroll
	_play(step, speed / about.walk if step == "walk" else 1.0)
	rotation.y = rotate_toward(rotation.y, turn, 9.0 * delta)
	velocity = velocity.lerp(Vector3(sin(rotation.y), 0, cos(rotation.y)) * speed, 1.0 - exp(-6.0 * delta))
	# While it turns, its haste must not carry it up a wall nor into a tree.
	if _steep(velocity.normalized()) or _solid(velocity.normalized() * 0.5):
		velocity = Vector3.ZERO
		steering = 0.0
	position += velocity * delta
	_settle(delta)


# The heading nearest to the wished one with nothing solid, steep or wet ahead; NAN when there is none.
func _open_way(wished: float) -> float:
	var reach: float = 4.5 if fright > 0.0 and about.tall > 0.5 else 1.2
	for off in [0.0, 0.5, -0.5, 1.0, -1.0, 1.6, -1.6, 2.3, -2.3, PI]:
		var ahead := Vector3(sin(wished + off), 0, cos(wished + off)) * reach
		var ground: float = data.get_height(position + ahead)
		if is_nan(ground) or absf(ground - position.y) > reach * 0.4 or _steep(ahead / reach) or _wet(position + ahead, ground) or _strays(position + ahead):
			continue
		if not _solid(ahead):
			return wished + off
	return NAN


# Whether the ground rises or falls too much half a metre that way.
func _steep(way: Vector3) -> bool:
	return absf(data.get_height(position + way * 0.5) - position.y) > 0.35


# Whether a trunk, a rock or a wall stands between it and there.
func _solid(ahead: Vector3) -> bool:
	var there := position + ahead
	there.y = data.get_height(there)
	var ray := PhysicsRayQueryParameters3D.create(position + Vector3.UP * about.tall, there + Vector3.UP * about.tall, 1, [soil])
	return not get_world_3d().direct_space_state.intersect_ray(ray).is_empty()


# Even in fright it stays in its part of the valley.
func _strays(place: Vector3) -> bool:
	return place.distance_to(home) > maxf(35.0, position.distance_to(home))


func _wet(place: Vector3, ground: float) -> bool:
	var flat := Vector2(place.x, place.z)
	return ground < Game.WATER and flat.distance_to(Game.LAKE) < Game.LAKE_RADIUS or ground < Game.POOL_WATER and flat.distance_to(Game.POOL) < Game.POOL_RADIUS


# On the ground, and leaning with it.
func _settle(delta: float) -> void:
	position.y = data.get_height(position)
	var side := Vector3(sin(rotation.y), 0, cos(rotation.y)) * 0.6
	var rise: float = data.get_height(position + side) - data.get_height(position - side)
	rotation.x = lerpf(rotation.x, -atan2(rise, 1.2), 1.0 - exp(-8.0 * delta))


func _rest() -> void:
	goal = Vector3.INF
	velocity = Vector3.ZERO
	patience = randf_range(3.0, 9.0)
	_play(about.calm.pick_random())
	if about.has("voice") and is_inside_tree() and data and randf() < 0.12:
		Sound.play(about.voice, position)


func _play(move: String, speed := 1.0) -> void:
	moves.play(move, 0.25, speed)


# --- in the air and in the water

func _fly(delta: float) -> void:
	var near := home.distance_to(_person())
	if fright <= 0.0:
		if near > about.fear:
			return
		Sound.play(about.voice, position)
		patience = randf_range(10.0, 18.0)
		fright = 1.0
		velocity = Vector3(0, 3, 0)
	var landing: bool = not aloft and patience <= 0.0 and near > about.fear * 2.5
	turn += delta * 0.45
	var target := home if landing else home + Vector3(sin(turn) * 15.0, 11.0 + sin(turn * 2.3) * 2.0, cos(turn) * 15.0)
	var way := target - position
	if landing and way.length() < 0.35:
		fright = 0.0
		position = home
		velocity = Vector3.ZERO
		rotation.x = 0.0
		_play("stand")
		return
	velocity = velocity.lerp(way.normalized() * minf(about.run, 1.0 + way.length() * 1.5), 1.0 - exp(-2.2 * delta))
	position += velocity * delta
	_play("run")
	_face(delta, 5.0)


# Fish go round just under the water; butterflies, from flower to flower.
func _drift(delta: float) -> void:
	if goal == Vector3.INF or position.distance_to(goal) < 0.3 or patience <= 0.0:
		patience = randf_range(2.0, 6.0)
		var spread := 2.0 if kind == "fish" else 3.0
		goal = home + Vector3(randf_range(-spread, spread), 0, randf_range(-spread, spread))
		goal.y += randf_range(-0.25, 0.0) if kind == "fish" else randf_range(-0.3, 0.6)
	velocity = velocity.lerp((goal - position).normalized() * about.run, 1.0 - exp(-1.5 * delta))
	position += velocity * delta
	if kind == "butterfly":
		position.y += sin(Time.get_ticks_msec() * 0.009 + home.x) * 0.5 * delta
	_face(delta, 3.0)


func _face(delta: float, quick: float) -> void:
	if velocity.length() > 0.1:
		rotation.y = lerp_angle(rotation.y, atan2(velocity.x, velocity.z), 1.0 - exp(-quick * delta))
		rotation.x = lerp_angle(rotation.x, -atan2(velocity.y, Vector2(velocity.x, velocity.z).length()) * 0.6, 1.0 - exp(-quick * delta))
