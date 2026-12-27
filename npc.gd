extends StaticBody3D

enum Quest { NOT_STARTED, ACTIVE, COMPLETED }

const TALK_REACH := 2.0
const OFFER: Array[String] = [
	"¡Un viajero! Soy Alba, la guardiana del árbol de luz.",
	"El árbol se muere en el viejo templo, más allá del bosque. Si cae, el valle entero caerá con él.",
	"Una bestia alimenta las raíces oscuras. Derrótala y vuelve conmigo.",
]
const REMINDER: Array[String] = ["Sigue el camino hacia el norte. Si una criatura brilla en amarillo, apártate."]
const THANKS: Array[String] = ["Lo he sentido, viajero: el árbol ha despertado.", "Las raíces se retiran. El valle respira de nuevo."]
const AFTER: Array[String] = ["La luz ha vuelto al valle. Gracias, viajero."]

var quest := Quest.NOT_STARTED
var lines: Array[String] = []

@onready var player: CharacterBody3D = get_tree().get_first_node_in_group("player")


func _process(_delta: float) -> void:
	$Prompt.visible = lines.is_empty() and _player_is_near()
	match quest:
		Quest.NOT_STARTED:
			$HUD/Objective.text = ""
		Quest.ACTIVE:
			$HUD/Objective.text = "Misión: vuelve con Alba" if _target_defeated() else "Misión: derrota a la bestia del templo"
		Quest.COMPLETED:
			$HUD/Objective.text = "Misión completada"


func _unhandled_input(event: InputEvent) -> void:
	if not event.is_action_pressed("interact"):
		return
	if not lines.is_empty():
		lines.pop_front()
		_show_line()
	elif _player_is_near():
		lines = _talk()
		_show_line()


func _talk() -> Array[String]:
	if quest == Quest.COMPLETED:
		return AFTER.duplicate()
	# Also covers defeating the creature before accepting the quest.
	if _target_defeated():
		quest = Quest.COMPLETED
		return THANKS.duplicate()
	if quest == Quest.ACTIVE:
		return REMINDER.duplicate()
	quest = Quest.ACTIVE
	return OFFER.duplicate()


func _show_line() -> void:
	var talking := not lines.is_empty()
	get_tree().paused = talking
	$HUD/Dialogue.visible = talking
	if talking:
		$HUD/Dialogue/Text.text = "Alba: %s\n[E] Continuar" % lines[0]


func _player_is_near() -> bool:
	return global_position.distance_to(player.global_position) <= TALK_REACH


func _target_defeated() -> bool:
	return get_tree().get_nodes_in_group("quest_target").is_empty()
