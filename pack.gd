extends Node3D
# Three creatures that come to the forest once the tree is healed, for whoever carries the slash of light.

const ENEMY := preload("res://enemy.tscn")
# Where each one stands, from the middle.
const PLACES := [Vector3(0, 0, 1.6), Vector3(-1.5, 0, -0.9), Vector3(1.5, 0, -0.9)]


func _ready() -> void:
	if Game.tree_restored:
		wake.call_deferred()


func wake() -> void:
	var data: Object = $"../Terrain3D".data
	for i in PLACES.size():
		var enemy: CharacterBody3D = ENEMY.instantiate()
		enemy.name = "%s_%d" % [name, i + 1]
		enemy.position = position + PLACES[i]
		enemy.position.y = data.get_height(enemy.position) + 0.1
		add_sibling(enemy)
