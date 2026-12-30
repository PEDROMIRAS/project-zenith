extends MeshInstance3D
# The lake mirrors what stands around it: a second camera looks from under the water, as if the valley hung upside down.
# Layer 2 is what that camera must not see: the water itself and the withering filter.

# From this far the water only mirrors the sky, and the second camera rests.
const REACH := 70.0
# Pixels of the screen for each one of the mirror.
const COARSE := 3

@onready var view: SubViewport = $Mirror
@onready var camera: Camera3D = $Mirror/Camera3D
@onready var water: ShaderMaterial = mesh.surface_get_material(0)
@onready var world: Environment = get_world_3d().environment


func _ready() -> void:
	# After every other camera has moved.
	process_priority = 100
	# The same sky and light; what belongs to the lens is added later, on the water.
	var plain: Environment = world.duplicate()
	plain.ssao_enabled = false
	plain.volumetric_fog_enabled = false
	plain.glow_enabled = false
	plain.adjustment_enabled = false
	plain.tonemap_mode = Environment.TONE_MAPPER_LINEAR
	plain.tonemap_exposure = 1.0
	camera.environment = plain
	water.set_shader_parameter("mirror", view.get_texture())


func _process(_delta: float) -> void:
	var eye := get_viewport().get_camera_3d()
	var away := (eye.global_position - global_position).slide(Vector3.UP).length()
	var strength := 1.0 - smoothstep(REACH - 20.0, REACH, away)
	var seen: bool = strength > 0.0 and eye.global_position.y > global_position.y and $Watch.is_on_screen()
	view.render_target_update_mode = SubViewport.UPDATE_ALWAYS if seen else SubViewport.UPDATE_DISABLED
	if not seen:
		return
	view.size = get_window().size / COARSE
	camera.global_transform = reflected(eye.global_transform, global_position.y)
	camera.fov = eye.fov
	camera.h_offset = -eye.h_offset
	camera.v_offset = eye.v_offset
	camera.environment.fog_light_color = world.fog_light_color
	water.set_shader_parameter("mirrored", strength)


# Upside down about the water. A camera cannot be a mirror image, so its picture comes out turned left to right.
static func reflected(eye: Transform3D, height: float) -> Transform3D:
	var flip := Transform3D(Basis.from_scale(Vector3(1, -1, 1)), Vector3(0, 2.0 * height, 0))
	return flip * eye * Transform3D(Basis.from_scale(Vector3(-1, 1, 1)), Vector3.ZERO)
