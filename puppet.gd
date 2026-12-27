class_name Puppet
extends Node3D
# A 3D character of models/: plays its clips, turns, blinks, talks, flashes and holds things.

# How each vowel leaves the mouth: open and round. Lips meet on the rest of LIPS, and other letters barely part them.
const VOWELS := { "a": [1.0, 0.0], "e": [0.6, 0.0], "i": [0.35, 0.0], "o": [0.55, 0.8], "u": [0.15, 1.0] }
const ACCENTS := { "á": "a", "é": "e", "í": "i", "ó": "o", "ú": "u" }
const LIPS := "mpbv .,:;…¿?¡!\n"
const LETTERS_PER_SECOND := 15.0

var overlay := ShaderMaterial.new()
var glowing := false
# The parts of the head that change shape, and how much of each shape they show.
var features := []
var shapes := { open = 0.0, round = 0.0, joy = 0.0, stern = 0.0, sorrow = 0.0 }
var mood := ""
var words := ""
var said := 0.0

@onready var animation: AnimationPlayer = $AnimationPlayer
@onready var skeleton: Skeleton3D = $Skeleton3D


func _ready() -> void:
	overlay.shader = preload("res://glow.gdshader")
	features = skeleton.get_children().filter(func(c): return c is MeshInstance3D and c.find_blend_shape_by_name("blink") >= 0)
	set_process(not features.is_empty())
	if features:
		_blink()


func _process(delta: float) -> void:
	var goal := { open = 0.0 }
	if said < words.length():
		var letter := words[int(said)].to_lower()
		var mouth: Array = VOWELS.get(ACCENTS.get(letter, letter), [0.0 if letter in LIPS else 0.2, 0.0])
		goal = { open = mouth[0], round = mouth[1] }
		said += delta * LETTERS_PER_SECOND
	goal[mood] = 0.9 if said < words.length() else 0.6
	for shape: String in shapes:
		var amount := lerpf(shapes[shape], goal.get(shape, 0.0), 1.0 - exp(-(22.0 if shape in ["open", "round"] else 5.0) * delta))
		if absf(amount - shapes[shape]) > 0.0005:
			shapes[shape] = amount
			_show(shape, amount)


# joy, stern, sorrow or nothing.
func feel(new_mood: String) -> void:
	mood = new_mood


# Moves the lips along the words, at the pace of speech; an empty text shuts the mouth.
func speak(text: String) -> void:
	words = text
	said = 0.0


func _blink() -> void:
	var tween := create_tween()
	tween.tween_interval(randf_range(1.5, 6.0))
	tween.tween_method(func(amount: float) -> void: _show("blink", amount), 0.0, 1.0, 0.07)
	tween.tween_method(func(amount: float) -> void: _show("blink", amount), 1.0, 0.0, 0.13)
	tween.finished.connect(_blink)


func _show(shape: String, amount: float) -> void:
	for part: MeshInstance3D in features:
		part.set_blend_shape_value(part.find_blend_shape_by_name(shape), amount)


# Keeps a clip going; calling it every frame is fine.
func loop(clip: String, speed := 1.0, blend := 0.18) -> void:
	if animation.assigned_animation != clip or not animation.is_playing():
		animation.play(clip, blend)
	animation.speed_scale = speed


# Plays a clip once, from the given second.
func act(clip: String, speed := 1.0, from := 0.0, blend := 0.07) -> void:
	animation.stop(true)
	animation.play(clip, blend)
	animation.seek(from, false)
	animation.speed_scale = speed


# Freezes on one moment of a clip.
func pose(clip: String, moment: float) -> void:
	if animation.assigned_animation != clip or animation.speed_scale != 0.0:
		act(clip, 0.0, moment, 0.3)


func face(direction: Vector3, delta := INF) -> void:
	if direction != Vector3.ZERO:
		rotation.y = lerp_angle(rotation.y, atan2(direction.x, direction.z), 1.0 - exp(-16.0 * delta))


func glow(color: Color) -> void:
	overlay.set_shader_parameter("glow", color)
	if glowing != (color.a > 0.0):
		glowing = color.a > 0.0
		for mesh in skeleton.find_children("*", "MeshInstance3D", true, false):
			mesh.material_overlay = overlay if glowing else null


func hold(thing: Node3D, bone: String, where := Transform3D.IDENTITY) -> void:
	var grip := BoneAttachment3D.new()
	skeleton.add_child(grip)
	grip.bone_name = bone
	grip.add_child(thing)
	thing.transform = where

