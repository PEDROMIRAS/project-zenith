extends Node3D
# A chest for what does not fit in the bag. All of them open onto the same things (Game.stored).


func invitation() -> String:
	return "Abrir el cofre"


func interact() -> void:
	_turn(-1.9)
	UI.chest()
	await UI.menu_closed
	_turn(0.0)
	Game.save()


func _turn(angle: float) -> void:
	Sound.play("door", global_position, 1.35)
	create_tween().set_trans(Tween.TRANS_SINE).tween_property($Lid, "rotation:x", angle, 0.45)
