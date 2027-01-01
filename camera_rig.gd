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
# Metres to the player: the nearest, the farthest and what each notch of the wheel moves.
const NEAREST := 2.2
const FARTHEST := 9.5
const NOTCH := 0.7
# Closer than this the player is not drawn.
const HIDE := 0.9
# From the face of the one who talks to the camera.
const CLOSE := 1.3

# Static: resting loads the valley again, and the camera must stay where the player left it.
static var reach := 6.5

var turn := 0.0
var tremor := 0.0
# The camera of the conversations.
var portrait := Camera3D.new()
var framing: Tween

@onready var player: CharacterBody3D = get_parent()


func _ready() -> void:
	top_level = true
	spring_length = reach
	portrait.top_level = true
	portrait.attributes = CameraAttributesPractical.new()
	portrait.attributes.dof_blur_far_enabled = true
	portrait.attributes.dof_blur_far_distance = 2.2
	portrait.attributes.dof_blur_far_transition = 3.0
	portrait.attributes.dof_blur_amount = 0.06
	add_child(portrait)
	global_position = player.global_position + Vector3.UP * HEIGHT
	# Starts behind the player.
	rotation.y = atan2(-player.facing.x, -player.facing.z)


func _input(event: InputEvent) -> void:
	if event is InputEventMouseButton and event.pressed and not UI.in_menu and not UI.in_dialogue and not UI.full_screen:
		if event.button_index in [MOUSE_BUTTON_WHEEL_UP, MOUSE_BUTTON_WHEEL_DOWN]:
			reach = clampf(reach + (-NOTCH if event.button_index == MOUSE_BUTTON_WHEEL_UP else NOTCH), NEAREST, FARTHEST)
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
	spring_length = lerpf(spring_length, reach, 1.0 - exp(-10.0 * delta))
	turn = lerpf(turn, Input.get_axis("camera_left", "camera_right"), 1.0 - exp(-10.0 * delta))
	rotation.y -= turn * TURN_SPEED * delta
	var ahead: Vector3 = Vector3(player.velocity.x, 0, player.velocity.z).limit_length(player.SPEED) / player.SPEED * LOOK_AHEAD
	var target: Vector3 = player.global_position + Vector3.UP * HEIGHT + ahead
	if global_position.distance_to(target) > SNAP_DISTANCE:
		global_position = target
	else:
		global_position = global_position.lerp(target, 1.0 - exp(-FOLLOW * delta))
	# With the back to a wall it would see the head from inside.
	if $Camera3D.current:
		player.model.visible = get_hit_length() > HIDE


# Goes to the face of someone, from the side where the player stands, and stays with it. Called on every frame
# by the dialogue, because this node stops with the world.
func close_up(model: Puppet, delta: float) -> void:
	if framing:
		framing.kill()
	if not portrait.current:
		portrait.global_transform = $Camera3D.global_transform
		portrait.fov = $Camera3D.fov
		portrait.make_current()
	var bone := model.skeleton.find_bone("Head")
	var face: Vector3 = model.skeleton.global_transform * model.skeleton.get_bone_global_pose(bone).origin + Vector3.UP * 0.06
	var ahead := model.global_basis.z.slide(Vector3.UP).normalized()
	var side := signf(ahead.cross(player.global_position - face).y)
	var way := ahead.rotated(Vector3.UP, 0.42 * (side if side else 1.0)) + Vector3.UP * 0.05
	var wall := get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(face, face + way * CLOSE, 2))
	var place: Vector3 = wall.position - way * 0.15 if wall else face + way * CLOSE
	# Aims below the face, which stays above the window of the words.
	var view := Transform3D(Basis.looking_at(face + Vector3.DOWN * 0.25 - place), place)
	var share := 1.0 - exp(-6.0 * delta)
	portrait.global_transform = portrait.global_transform.interpolate_with(view, share)
	portrait.fov = lerpf(portrait.fov, 38.0, share)
	_clear_view()


# The player often stands where the camera goes.
func _clear_view(_moment := 0.0) -> void:
	player.model.visible = (portrait.global_position - player.global_position).slide(Vector3.UP).length() > 1.0


func step_back() -> void:
	framing = create_tween().set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	framing.tween_property(portrait, "global_transform", $Camera3D.global_transform, 0.45)
	framing.parallel().tween_property(portrait, "fov", $Camera3D.fov, 0.45)
	framing.parallel().tween_method(_clear_view, 0.0, 1.0, 0.45)
	framing.tween_callback(player.model.show)
	framing.tween_callback($Camera3D.make_current)


# Turns towards a point of interest, holds the view and gives the previous tilt back.
func show_place(place: Vector3, tilt: float, hold: float) -> void:
	var offset := global_position - place
	var yaw := rotation.y + angle_difference(rotation.y, atan2(offset.x, offset.z))
	var tween := create_tween().set_trans(Tween.TRANS_SINE)
	tween.tween_property(self, "rotation", Vector3(tilt, yaw, 0), 1.2)
	tween.tween_interval(hold)
	tween.tween_property(self, "rotation:x", rotation.x, 1.5)
