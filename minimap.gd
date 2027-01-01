extends Control
# The valley around the player, turned like the camera. Its picture is taken by tools/map.gd.

const PICTURE := preload("res://terrain/map.webp")
# What the picture shows: x and z of its corner, and its size, in metres.
const LAND := Rect2(-105, -645, 210, 840)
const RADIUS := 86.0
# Metres from the player to the rim.
const REACH := 45.0
const BLIGHT := preload("res://light_tree.gd").BLIGHT

# Where the quest leads, or null.
var goal: Node3D


func _process(_delta: float) -> void:
	queue_redraw()


# Where a place of the valley falls, from the centre of the map.
func spot(place: Vector3) -> Vector2:
	var offset := place - UI.player.global_position
	return Vector2(offset.x, offset.z).rotated(UI.player.camera_rig.rotation.y) * RADIUS / REACH


func _draw() -> void:
	# The world may have been left behind in this same frame.
	if not is_instance_valid(UI.player) or not UI.player.is_inside_tree():
		return
	var turn: float = UI.player.camera_rig.rotation.y
	var here := Vector2(UI.player.global_position.x, UI.player.global_position.z)
	var disc := _circle(Vector2.ZERO, RADIUS)
	var uvs := PackedVector2Array()
	for point in disc:
		uvs.append((here + point.rotated(-turn) * REACH / RADIUS - LAND.position) / LAND.size)
	draw_circle(Vector2.ZERO, RADIUS + 5.0, UI.INK, true, -1.0, true)
	draw_colored_polygon(disc, Color(0.9, 0.9, 0.9), uvs, PICTURE)
	var tree: Node3D = UI.player.get_node_or_null("../LightTree")
	if tree and not Game.tree_restored:
		for withered in Geometry2D.intersect_polygons(disc, _circle(spot(tree.global_position), BLIGHT * RADIUS / REACH)):
			draw_colored_polygon(withered, Color(0.2, 0.05, 0.32, 0.6))
	draw_arc(Vector2.ZERO, RADIUS, 0, TAU, 96, UI.GOLD, 2.0, true)

	for person: Node3D in get_tree().get_nodes_in_group("talkers"):
		# Doors, beds and things to pick up have no model; the rooms of the inn lie under the valley.
		if person.get("model") and person.global_position.y > Game.UNDERGROUND:
			_mark(person.global_position, UI.PAPER)
	for enemy: Node3D in get_tree().get_nodes_in_group("enemies"):
		_mark(enemy.global_position, Color("e8503a"))
	if Game.lost_light > 0:
		_mark(Game.lost_place, Color("8fd8ff"), true)

	var north := Vector2.UP.rotated(turn) * RADIUS
	draw_circle(north, 10.0, Color(UI.INK, 1.0), true, -1.0, true)
	draw_string(UI.BOLD_FONT, north + Vector2(-10, 5), "N", HORIZONTAL_ALIGNMENT_CENTER, 20, 15, UI.GOLD)
	if is_instance_valid(goal):
		_rhombus(spot(goal.global_position).limit_length(RADIUS))
	_arrow(Vector2.ZERO, turn)


# Where the quest leads.
func _rhombus(at: Vector2) -> void:
	for size: float in [9.0, 6.5]:
		draw_colored_polygon([at + Vector2(0, -size), at + Vector2(size, 0), at + Vector2(0, size), at + Vector2(-size, 0)], UI.GOLD if size < 9.0 else Color.BLACK)


# The player, looking ahead.
func _arrow(at: Vector2, turn: float) -> void:
	var ahead := Vector2(UI.player.facing.x, UI.player.facing.z).rotated(turn).normalized()
	for size: float in [11.0, 8.0]:
		draw_colored_polygon([at + ahead * size, at + (ahead * -0.7 + ahead.orthogonal() * 0.75) * size, at + ahead * -0.3 * size, at + (ahead * -0.7 - ahead.orthogonal() * 0.75) * size], Color.WHITE if size < 11.0 else Color.BLACK)


# A dot, if it is near; what must always be found stays at the rim.
func _mark(place: Vector3, color: Color, always := false) -> void:
	var at := spot(place)
	if at.length() > RADIUS - 5.0:
		if not always:
			return
		at = at.limit_length(RADIUS)
	_dot(at, color)


func _dot(at: Vector2, color: Color) -> void:
	draw_circle(at, 5.0, Color.BLACK, true, -1.0, true)
	draw_circle(at, 3.5, color, true, -1.0, true)


func _circle(centre: Vector2, radius: float) -> PackedVector2Array:
	var points := PackedVector2Array()
	for i in 64:
		points.append(centre + Vector2.from_angle(TAU * i / 64) * radius)
	return points
