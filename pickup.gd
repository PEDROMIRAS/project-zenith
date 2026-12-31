extends Node3D
# Something lying on the ground, waiting to be picked up.

@export var item := "apple"
# Only what the valley hides has one: it is found once per game.
@export var id := ""


func _ready() -> void:
	if id and id in Game.taken:
		queue_free()
		return
	$Mesh.mesh = load("res://props/meshes/item_%s.res" % item)
	$Mesh.scale = Vector3.ONE * Game.ITEMS[item].size


func _process(delta: float) -> void:
	$Mesh.rotation.y += delta * 0.8


func invitation() -> String:
	return "Recoger: %s" % Game.ITEMS[item].title


func interact() -> void:
	if not Game.fits(item):
		UI.toast("No te caben más. Deja alguna en un cofre.")
		return
	remove_from_group("talkers")
	Game.add_item(item)
	if id:
		Game.taken.append(id)
	Sound.play("pickup")
	UI.toast("%s   (I: inventario)" % Game.ITEMS[item].title)
	queue_free()
