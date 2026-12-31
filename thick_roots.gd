extends StaticBody3D
# The roots that close the way out of the valley. They do not die with the light of the tree: steel bounces off, and the slash of light cuts them.

# How far to each side of them they are felt by a sword, and across the way.
const DEPTH := 2.2
const WIDTH := 5.0

var told := false


func _ready() -> void:
	if Game.gorge_open:
		queue_free()


# The sword of someone in front of them.
func resist(player: CharacterBody3D) -> void:
	var place := to_local(player.global_position)
	var way := global_basis.z * -signf(place.z)
	if absf(place.z) > DEPTH or absf(place.x) > WIDTH or player.facing.dot(way) < 0.4:
		return
	Game.sparks(player.global_position + player.facing * 0.9 + Vector3.UP * 1.2, Color("ffd9a0"), 14, 7.0, 0.6)
	Sound.play("wood", player.global_position, 0.65)
	player.camera_rig.shake(0.22)
	Game.hit_stop(0.07)
	if not told:
		told = true
		UI.toast("El acero rebota. Estas raíces piden luz" if Game.has_slash else "El acero rebota")


# The slash goes through: what is above the cut falls and withers, and the stumps sink.
func cut() -> void:
	if Game.gorge_open:
		return
	Game.gorge_open = true
	Game.save()
	$CollisionShape3D.set_deferred("disabled", true)
	Sound.play("crash", global_position)
	Sound.play("lash", global_position, 0.6)
	UI.player.camera_rig.shake(0.35)
	for side in [-2.4, 0.0, 2.4]:
		Game.sparks(to_global(Vector3(side, 0.9, 0)), Color("ffe2b0"), 12, 6.0, 0.5)
		Game.puff(to_global(Vector3(side, 0.2, 0)), Game.EARTH, 6, 1.0)
	var tween := create_tween().set_parallel().set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	tween.tween_property($High, "position:y", -0.9, 0.38)
	tween.tween_property($High, "rotation:x", 0.2, 0.38)
	tween.tween_property($High, "position:y", -6.5, 1.1).set_delay(0.38)
	tween.tween_property($Low, "position:y", -1.8, 1.0).set_delay(0.38)
	tween.chain().tween_callback(queue_free)
