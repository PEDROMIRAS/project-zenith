extends "res://npc.gd"
# Hedra, guardian of the deep forest: older than Alba and harder. She knows the traveller, and does not say so.

const HEDRA := "Hedra"
const WELCOME := [
	"Llegas tarde.",
	"No preguntes para qué. Lo sabrás cuando te importe.",
	"Soy Hedra. Esto es Raigal, lo que queda del bosque con alguien dentro. Ese fuego no se ha apagado nunca, y no va a ser hoy.",
	"Nuestro árbol no cayó: se hundió. Está debajo de las ruinas, al final del camino, y de noche se le oye respirar.",
	"La que te manda es joven y te habrá hablado con dulzura. Yo no tengo de eso. Tengo leña, y un sitio donde caer sin que te coman.",
]
const TALK := [
	"Las ruinas eran nuestra plaza. Las raíces tiraron de ella hacia abajo en una noche.",
	"Todavía no sé cómo se llega hasta él. Cuando lo sepa, serás el primero a quien se lo diga. Otra vez.",
]


func _cheer() -> void:
	model.feel("stern")


func invitation() -> String:
	return "Hablar con Hedra" if Game.met_hedra else "Hablar con la guardiana"


func interact() -> void:
	model.loop("talk", 1.0, 0.3)
	_cheer()
	if Game.met_hedra:
		await _offer(HEDRA, "El fuego es de todos. ¿Qué quieres?", TALK, Game.rest.bind(true))
	else:
		await UI.say(HEDRA, WELCOME)
		Game.met_hedra = true
		Game.save()
	model.loop("idle", 1.0, 0.3)
