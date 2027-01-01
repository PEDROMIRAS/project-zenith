extends StaticBody3D
# Alba, guardian of the tree of light: gives the quest, lets the traveller rest and strengthens them.

const NAME := "Alba"
const OFFER := [
	"Has abierto los ojos. Te encontré al pie del camino, sin nombre y sin memoria.",
	"Soy Alba. Guardo el árbol de luz de este valle… lo que queda de él.",
	"Se marchita en el viejo templo, al norte, tras el bosque. Una bestia vela sus raíces negras. Si el árbol cae, caeremos con él.",
	"Los que encuentres en el camino fueron vecinos nuestros. Libéralos, y trae contigo la luz que dejen.",
]
const REMINDER := ["Sigue el sendero hacia el norte. Cuando un cuerpo arda en oro, va a golpear: rueda."]
const THANKS := ["Lo he sentido en las manos. El árbol ha despertado.", "Tú ya habías hecho esto antes, viajero. Aunque no lo recuerdes, él sí te recuerda."]
const AFTER := ["El valle respira. Pero hay otros árboles, y otras guardianas que ya no contestan.", "Detrás del templo, la roca se abre hacia el bosque profundo. Las raíces que cierran ese paso no son de aquí, y el acero no les hace nada."]

@onready var player: CharacterBody3D = get_tree().get_first_node_in_group("player")
@onready var model: Puppet = $Model


func _ready() -> void:
	model.loop("idle")
	_cheer()


func _cheer() -> void:
	model.feel("joy" if Game.tree_restored else "sorrow")


func _process(delta: float) -> void:
	var offset := player.global_position - global_position
	offset.y = 0.0
	if offset.length() < 6.0:
		model.face(offset, delta * 0.4)


func invitation() -> String:
	return "Hablar con Alba"


func interact() -> void:
	model.loop("talk", 1.0, 0.3)
	_cheer()
	# Also covers defeating the beast before accepting the quest.
	if Game.quest != Game.Quest.COMPLETED and get_tree().get_nodes_in_group("quest_target").is_empty():
		await UI.say(NAME, THANKS)
		Game.quest = Game.Quest.COMPLETED
		Game.save()
	elif Game.quest == Game.Quest.NOT_STARTED:
		await UI.say(NAME, OFFER)
		Game.quest = Game.Quest.ACTIVE
		Game.save()
	else:
		await _offer(NAME, "El fuego está encendido. ¿Qué necesitas?", AFTER if Game.quest == Game.Quest.COMPLETED else REMINDER, Game.rest)
	model.loop("idle", 1.0, 0.3)


# What every guardian does for the traveller.
func _offer(who: String, question: String, lines: Array, rest: Callable) -> void:
	var cost := Game.price("life")
	var strengthen := "Fortalecer el vigor   ✦ %d" % cost if cost > 0 else "Fortalecer el vigor   (al máximo)"
	match await UI.choose(who, question, ["Descansar", strengthen, "Hablar", "Seguir mi camino"], [1] if cost < 0 or Game.light < cost else []):
		0:
			# Heals, refills the flasks and saves; the creatures come back.
			await UI.resting(rest)
		1:
			Game.buy("life")
			player.health = Game.max_health()
			Sound.play("heal")
			Game.sparks(player.global_position + Vector3.UP, Color("ffc860"), 40, 4.0)
			UI.toast("Vigor aumentado")
		2:
			await UI.say(who, lines)
