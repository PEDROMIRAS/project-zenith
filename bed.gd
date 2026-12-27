extends Node3D
# A bed at the inn. Sleeping heals, saves, strengthens until the next fall and brings back pieces of the past.

const PRICE := 10


func invitation() -> String:
	return "Dormir"


func interact() -> void:
	var blocked := [0] if Game.light < PRICE else []
	if await UI.choose("El cuarto de Bruna", "Sábanas limpias y una vela. Dormir cura, guarda la partida y da un punto más de vida hasta que caigas. Las criaturas vuelven.", ["Dormir   ✦ %d" % PRICE, "Ahora no"], blocked) == 0:
		Game.light -= PRICE
		UI.sleeping()
