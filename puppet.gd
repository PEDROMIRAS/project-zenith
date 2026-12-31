class_name Puppet
extends Node3D
# A 3D character of models/: plays its clips, turns, blinks, talks, flashes and holds things.

# How each vowel leaves the mouth: open and round. Lips meet on the rest of LIPS, and other letters barely part them.
const VOWELS := { "a": [1.0, 0.0], "e": [0.6, 0.0], "i": [0.35, 0.0], "o": [0.55, 0.8], "u": [0.15, 1.0] }
const ACCENTS := { "á": "a", "é": "e", "í": "i", "ó": "o", "ú": "u" }
const LIPS := "mpbv .,:;…¿?¡!\n"
const LETTERS_PER_SECOND := 15.0
# Where the wrist goes to use something, from the joint of the head, and where the elbow points, from the chest.
const TO_MOUTH := Vector3(0.08, -0.09, 0.2)
const TO_CHEST := Vector3(0.1, -0.36, 0.34)
const TO_ELBOW := Vector3(0.7, -0.5, 0.35)
# Where the right hand goes when it lifts something, from the feet.
const ALOFT := Vector3(-0.33, 1.83, 0.17)
const IN_FIST := Transform3D(Vector3(-0.876, -0.375, 0.303), Vector3(-0.009, 0.64, 0.768), Vector3(-0.482, 0.67, -0.564), Vector3(0, 0.08, 0.03))

var overlay := ShaderMaterial.new()
var glowing := false
# The parts of the head that change shape, and how much of each shape they show.
var features := []
var shapes := { open = 0.0, round = 0.0, joy = 0.0, stern = 0.0, sorrow = 0.0 }
var mood := ""
var words := ""
var said := 0.0
# The left arm when it uses something, made the first time, and what it holds.
var arm: TwoBoneIK3D
var wrist: Node3D
var used: MeshInstance3D
# The right arm when it lifts something, made the first time.
var lifting: TwoBoneIK3D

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


# Raises something in the left hand while the rest of the body carries on; with null the hand goes back.
# To be called every frame.
func use(thing: Mesh, delta: float, to_mouth := true) -> void:
	if thing and arm == null:
		_make_arm()
	if arm == null:
		return
	if thing and used.mesh != thing:
		used.mesh = thing
		var bounds := thing.get_aabb()
		used.transform = IN_FIST.scaled_local(Vector3.ONE * minf(1.0, 0.13 / bounds.get_longest_axis_size())).translated_local(-bounds.get_center())
		var head := skeleton.get_bone_global_rest(skeleton.find_bone("Head"))
		wrist.position = head.affine_inverse() * (head.origin + (TO_MOUTH if to_mouth else TO_CHEST))
	arm.influence = move_toward(arm.influence, 1.0 if thing else 0.0, delta * 7.0)
	arm.active = arm.influence > 0.0
	used.visible = arm.influence > 0.3


func _make_arm() -> void:
	wrist = Node3D.new()
	used = MeshInstance3D.new()
	hold(wrist, "Head")
	arm = _bend("l", wrist, TO_ELBOW)
	hold(used, "hand_l", IN_FIST)


# Raises the right hand over the head, from 0 to 1.
func lift(amount: float) -> void:
	if lifting == null:
		var target := Node3D.new()
		skeleton.add_child(target)
		target.position = ALOFT
		lifting = _bend("r", target, TO_ELBOW * Vector3(-1, 1, 1))
	lifting.influence = amount
	lifting.active = amount > 0.0


# An arm that takes its hand to a place, with the elbow towards a point measured from the chest.
func _bend(side: String, target: Node3D, to_elbow: Vector3) -> TwoBoneIK3D:
	var limb := TwoBoneIK3D.new()
	limb.influence = 0.0
	skeleton.add_child(limb)
	limb.setting_count = 1
	limb.set_root_bone_name(0, "upperarm_" + side)
	limb.set_middle_bone_name(0, "lowerarm_" + side)
	limb.set_end_bone_name(0, "hand_" + side)
	var elbow := Node3D.new()
	var chest := skeleton.get_bone_global_rest(skeleton.find_bone("spine_03"))
	hold(elbow, "spine_03", chest.affine_inverse() * Transform3D(Basis.IDENTITY, chest.origin + to_elbow))
	limb.set_target_node(0, limb.get_path_to(target))
	limb.set_pole_node(0, limb.get_path_to(elbow))
	return limb


func hold(thing: Node3D, bone: String, where := Transform3D.IDENTITY) -> void:
	var grip := BoneAttachment3D.new()
	skeleton.add_child(grip)
	grip.bone_name = bone
	grip.add_child(thing)
	thing.transform = where

