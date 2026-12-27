extends SpringArm3D

const HEIGHT := 2.1
const LOOK_AHEAD := 1.8
const FOLLOW := 5.0
const TURN_SPEED := 2.4
const MOUSE_SENSITIVITY := 0.003
const MIN_PITCH := deg_to_rad(-50)
const MAX_PITCH := deg_to_rad(10)
# Farther than this the player has been moved, not walked: jump instead of gliding.
const SNAP_DISTANCE := 12.0

var turn := 0.0
var mouse_turns := false

@onready var player: CharacterBody3D = get_parent()


func _ready() -> void:
	top_level = true
	global_position = player.global_position + Vector3.UP * HEIGHT
	use_mouse(true)


func _input(event: InputEvent) -> void:
	if event is InputEventMouseMotion and mouse_turns:
		rotation.y -= event.relative.x * MOUSE_SENSITIVITY
		rotation.x = clampf(rotation.x - event.relative.y * MOUSE_SENSITIVITY, MIN_PITCH, MAX_PITCH)
	elif event.is_action_pressed("ui_cancel"):
		use_mouse(false)
	elif event is InputEventMouseButton and event.pressed:
		use_mouse(true)


# Turning the camera hides the pointer and keeps it inside the window.
func use_mouse(on: bool) -> void:
	mouse_turns = on
	Input.mouse_mode = Input.MOUSE_MODE_CAPTURED if on else Input.MOUSE_MODE_VISIBLE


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
