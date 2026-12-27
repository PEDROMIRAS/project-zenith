extends Node3D
# The valley seen from above behind the title menu.

const CENTER := Vector3(0, 2, -4)

var angle := 2.4


func _ready() -> void:
	Game.load_save()
	var world: Node = load(Game.WORLD).instantiate()
	add_child(world)
	UI.player = null
	world.get_node("Player").process_mode = PROCESS_MODE_DISABLED
	world.get_node("Player").hide()
	$Camera3D.make_current()
	UI.title_menu()
	UI.curtain.modulate.a = 1.0
	UI.fade(0.0, 1.5)


func _process(delta: float) -> void:
	angle += delta * 0.03
	$Camera3D.position = CENTER + Vector3(sin(angle) * 16.0, 7.0, cos(angle) * 16.0)
	$Camera3D.look_at(CENTER + Vector3.UP * 2.5)
