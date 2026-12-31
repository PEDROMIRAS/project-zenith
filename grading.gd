extends WorldEnvironment
# The colour of each place, as in a film: the tint of its shadows, of what lies between and of its lights.

# Shadows, middle and lights (grey is untouched), contrast, saturation, exposure and fill light.
const VALLEY := [Color(0.0, 0.008, 0.03), Color(0.505, 0.495, 0.475), Color(1.0, 0.985, 0.94), 1.12, 1.12, 1.1, 1.0]
const FOREST := [Color(0.0, 0.014, 0.022), Color(0.475, 0.5, 0.475), Color(1.0, 0.98, 0.88), 1.14, 1.08, 1.18, 1.05]
const DEEP := [Color(0.0, 0.012, 0.03), Color(0.44, 0.49, 0.485), Color(0.97, 1.0, 0.93), 1.16, 0.95, 1.05, 0.85]
const WITHERED := [Color(0.004, 0.0, 0.03), Color(0.47, 0.475, 0.53), Color(0.96, 0.97, 1.0), 1.16, 1.0, 1.1, 0.8]
const HEALED := [Color(0.018, 0.008, 0.0), Color(0.53, 0.5, 0.43), Color(1.0, 0.97, 0.85), 1.1, 1.15, 1.15, 1.15]
const MEMORY := [Color(0.03, 0.014, 0.0), Color(0.57, 0.5, 0.37), Color(1.0, 0.95, 0.76), 1.05, 0.85, 1.25, 1.35]
const INDOORS := [Color(0.012, 0.004, 0.0), Color(0.5, 0.47, 0.42), Color(1.0, 0.96, 0.86), 1.15, 1.1, 1.05, 1.0]

var ramp := Gradient.new()

@onready var tree: Node3D = $"../LightTree"


func _ready() -> void:
	# Conversations and memories stop the world, not its colours.
	process_mode = PROCESS_MODE_ALWAYS
	ramp.offsets = [0.0, 0.5, 1.0]
	ramp.interpolation_mode = Gradient.GRADIENT_INTERPOLATE_CUBIC
	var curve := GradientTexture1D.new()
	curve.gradient = ramp
	environment.adjustment_color_correction = curve


func _process(_delta: float) -> void:
	var look := blend(look_at_place(get_viewport().get_camera_3d().global_position, tree.near, tree.gloom), MEMORY, tree.memory)
	# Changing the ramp draws its texture again: only when it can be told.
	for i in 3:
		if not ramp.get_color(i).is_equal_approx(look[i]):
			ramp.set_color(i, look[i])
	environment.adjustment_contrast = look[3]
	environment.adjustment_saturation = look[4]
	environment.tonemap_exposure = look[5]
	environment.ambient_light_energy = look[6]


# How a place looks: "near" is how close the tree of light is, and "gloom" how much of that is still withered.
static func look_at_place(place: Vector3, near: float, gloom: float) -> Array:
	if place.y < Game.UNDERGROUND:
		return INDOORS
	var look := blend(blend(VALLEY, FOREST, forest(place)), DEEP, smoothstep(-340.0, -375.0, place.z))
	return blend(look, blend(HEALED, WITHERED, gloom / maxf(near, 0.001)), near)


# How deep in the forest a place is. It ends at the temple, which has a look of its own.
static func forest(place: Vector3) -> float:
	return smoothstep(-100.0, -130.0, place.z)


static func blend(from: Array, to: Array, share: float) -> Array:
	return range(from.size()).map(func(i: int) -> Variant: return lerp(from[i], to[i], share))
