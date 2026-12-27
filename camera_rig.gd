extends SpringArm3D

const HEIGHT := 1.65
const LOOK_AHEAD := 0.7
const FOLLOW := 9.0
const TURN_SPEED := 2.4
const MOUSE_SENSITIVITY := 0.003
const MIN_PITCH := deg_to_rad(-60)
const MAX_PITCH := deg_to_rad(20)
# Farther than this the player has been moved, not walked: jump instead of gliding.
const SNAP_DISTANCE := 12.0

var turn := 0.0
var tremor := 0.0

@onready var player: CharacterBody3D = get_parent()


func _ready() -> void:
	top_level = true
	global_position = player.global_position + Vector3.UP * HEIGHT
	# Starts behind the player.
	rotation.y = atan2(-player.facing.x, -player.facing.z)


func _input(event: InputEvent) -> void:
	if event is InputEventMouseMotion and not UI.in_menu and not UI.in_dialogue:
		# Unscaled, so that the size of the window does not change the sensitivity.
		var motion: Vector2 = event.screen_relative * MOUSE_SENSITIVITY * Game.sensitivity
		rotation.y -= motion.x
		rotation.x = clampf(rotation.x - motion.y * (-1.0 if Game.invert_y else 1.0), MIN_PITCH, MAX_PITCH)


func shake(strength: float) -> void:
	tremor = maxf(tremor, strength)


# The tremor runs in real time so that it is felt while a blow freezes the world.
func _process(delta: float) -> void:
	var real := delta / maxf(Engine.time_scale, 0.01)
	tremor = move_toward(tremor, 0.0, real * (0.4 + tremor * 3.0))
	$Camera3D.h_offset = randf_range(-1, 1) * tremor * 0.35
	$Camera3D.v_offset = randf_range(-1, 1) * tremor * 0.35


func _physics_process(delta: float) -> void:
	turn = lerpf(turn, Input.get_axis("camera_left", "camera_right"), 1.0 - exp(-10.0 * delta))
	rotation.y -= turn * TURN_SPEED * delta
	var ahead: Vector3 = Vector3(player.velocity.x, 0, player.velocity.z).limit_length(player.SPEED) / player.SPEED * LOOK_AHEAD
	var target: Vector3 = player.global_position + Vector3.UP * HEIGHT + ahead
	if global_position.distance_to(target) > SNAP_DISTANCE:
		global_position = target
	else:
		global_position = global_position.lerp(target, 1.0 - exp(-FOLLOW * delta))


# Turns towards a point of interest, holds the view and gives the previous tilt back.
func show_place(place: Vector3, tilt: float, hold: float) -> void:
	var offset := global_position - place
	var yaw := rotation.y + angle_difference(rotation.y, atan2(offset.x, offset.z))
	var tween := create_tween().set_trans(Tween.TRANS_SINE)
	tween.tween_property(self, "rotation", Vector3(tilt, yaw, 0), 1.2)
	tween.tween_interval(hold)
	tween.tween_property(self, "rotation:x", rotation.x, 1.5)
