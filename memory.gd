extends Node3D
# What the tree gives back when it is touched: who the traveller was, and the slash of light. The world waits meanwhile.
# A child of the tree, which stands on flat ground: every place is measured from its foot.

const LINES := ["Eras tú. La misma espada, las mismas manos, y ningún miedo.", "«Mientras yo la sostenga —dijiste—, este árbol no se apaga.»"]
const GOLD := Color(1.0, 0.86, 0.58)
# How near the trunk the hand reaches it.
const TOUCH := 1.8
const GUARDIAN := Vector3(0.3, 0, 3.6)
const WITNESS := Vector3(-0.7, 0, 8.6)
# Where the camera is and where it looks, when each view begins and when it ends.
const BEHIND := [Vector3(0.7, 2.3, 12.4), Vector3(0.0, 0.5, 2.0), Vector3(0.4, 2.2, 11.6), Vector3(0.1, 0.5, 2.0)]
const BESIDE := [Vector3(3.0, 1.0, 6.5), Vector3(0.2, 1.2, 3.2), Vector3(2.6, 0.9, 6.2), Vector3(0.2, 1.3, 3.2)]

var camera := Camera3D.new()
var guardian: Puppet = preload("res://models/hero.tscn").instantiate()
var sword := preload("res://blade.gd").new()
var raised := 0.0

@onready var tree: Node3D = get_parent()
@onready var player: CharacterBody3D = UI.player


func _ready() -> void:
	guardian.position = GUARDIAN
	guardian.hide()
	add_child(guardian)
	guardian.get_node("Skeleton3D/Ranger_Head_Hood").hide()
	guardian.hold(sword, "hand_r", player.IN_HAND)
	camera.fov = 50.0
	add_child(camera)
	_play()


# The hand lifts the sword, and the blade stands upright and begins to shine.
func _process(_delta: float) -> void:
	guardian.lift(raised)
	var grip: Transform3D = sword.get_parent().global_transform * player.IN_HAND
	var upright := Basis(Vector3.RIGHT, -0.12)
	sword.global_transform = Transform3D(grip.basis.orthonormalized().slerp(upright, raised), grip.origin)
	sword.ignite(smoothstep(0.6, 1.0, raised))


func _play() -> void:
	var start := player.position
	var turned: float = player.model.rotation.y
	_stop(true)
	UI.full_screen = true
	await _touch()
	UI.curtain.color = GOLD
	await UI.fade(1.0, 0.8)

	tree.memory = 1.0
	player.global_position = to_global(WITNESS)
	player.model.rotation.y = PI
	player.model.loop("idle", 1.0, 0.0)
	guardian.rotation.y = PI
	guardian.loop("idle", 1.0, 0.0)
	guardian.show()
	_look(BEHIND, 7.0)
	camera.make_current()
	await _warm()
	Sound.play("bloom")
	await UI.fade(0.0, 1.2)
	await _tell(LINES[0])

	_look(BESIDE, 7.0)
	Sound.play("light", global_position, 0.6)
	var tween := create_tween().set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	tween.tween_property(self, "raised", 1.0, 1.5)
	await tween.finished
	await _tell(LINES[1])
	Sound.play("light")
	await UI.fade(1.0, 0.8)

	tree.memory = 0.0
	guardian.hide()
	player.position = start
	player.model.rotation.y = turned
	player.camera_rig.get_node("Camera3D").make_current()
	Game.has_slash = true
	Game.save()
	player.wake_blade()
	_stop(false)
	UI.full_screen = false
	UI.victory("Tajo de luz")
	UI.toast("Mantén el botón derecho o la K, y suelta cuando brille la espada", 7.0)
	await UI.fade(0.0, 1.0)
	UI.curtain.color = Color.BLACK
	queue_free()


# The world waits, but not the tree nor the hero.
func _stop(waiting: bool) -> void:
	get_tree().paused = waiting
	tree.process_mode = PROCESS_MODE_ALWAYS if waiting else PROCESS_MODE_INHERIT
	player.model.process_mode = tree.process_mode


# The hero goes to the trunk and lays a hand on it.
func _touch() -> void:
	var way := (global_position - player.global_position).slide(Vector3.UP).normalized()
	player.facing = way
	player.armed = 0.0
	player.sword.hide()
	player.sheathed.show()
	player.model.loop("cast", 1.0, 0.4)
	var tween := create_tween().set_parallel().set_trans(Tween.TRANS_SINE)
	var turn: float = player.model.rotation.y
	tween.tween_property(player.model, "rotation:y", turn + angle_difference(turn, atan2(way.x, way.z)), 0.5)
	var near := global_position - way * TOUCH
	tween.tween_property(player, "global_position", Vector3(near.x, player.global_position.y, near.z), 0.5)
	tween.chain().tween_callback(Sound.play.bind("light", global_position, 0.8))
	tween.tween_interval(0.7)
	await tween.finished


func _look(view: Array, seconds: float) -> void:
	var tween := create_tween()
	tween.tween_method(func(share: float) -> void:
		camera.look_at_from_position(to_global(view[0].lerp(view[2], share)), to_global(view[1].lerp(view[3], share))), 0.0, 1.0, seconds)


# Closing a line sets the world going again.
func _tell(line: String) -> void:
	await UI.say("Recuerdas", [line])
	_stop(true)


# Draws a slash behind the glare, so that the first one that is thrown does not make the game stumble.
func _warm() -> void:
	var slash: Node3D = preload("res://light_slash.tscn").instantiate()
	slash.set_script(null)
	slash.position = GUARDIAN + Vector3.UP
	add_child(slash)
	await get_tree().create_timer(0.3).timeout
	slash.queue_free()
