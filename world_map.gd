extends "res://minimap.gd"
# The whole map, with the north above: it is dragged or walked with the keys of the player, and zoomed with the wheel or those of the camera.

# Pixels per metre: from the whole land to a house that fills the hand.
const FARTHEST := 0.7
const NEAREST := 12.0
# Pixels per second with the keys.
const PAN := 700.0
# What the deep forest hides until the gorge is open.
const GATE := -318.0
const PLACES := {
	"Aldea de Alba": Vector2(0, -14), "Cascada": Vector2(-28, 88), "Lago": Vector2(-34, -78), "Bosque del Susurro": Vector2(0, -160),
	"Templo Marchito": Vector2(0, -262), "Raigal": Vector2(-13, -440), "Bosque Profundo": Vector2(4, -520),
}

# What is in the middle, in metres, and how many pixels each one takes.
var centre := Vector2.ZERO
var zoom := 3.0


func _ready() -> void:
	clip_contents = true
	texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	mouse_default_cursor_shape = Control.CURSOR_MOVE
	goal = UI.minimap.goal
	centre = Vector2(UI.player.global_position.x, UI.player.global_position.z)
	# It opens with the land from side to side.
	zoom = custom_minimum_size.x / LAND.size.x


func spot(place: Vector3) -> Vector2:
	return _at(Vector2(place.x, place.z))


func _at(place: Vector2) -> Vector2:
	return (place - centre) * zoom + size / 2.0


# What has been opened of the land.
func _land() -> Rect2:
	return LAND if Game.gorge_open else Rect2(LAND.position.x, GATE, LAND.size.x, LAND.end.y - GATE)


func _process(delta: float) -> void:
	centre += Input.get_vector("move_left", "move_right", "move_forward", "move_back") * PAN * delta / zoom
	var closer := Input.get_axis("camera_left", "camera_right")
	if closer:
		_zoom(exp(closer * 1.6 * delta), size / 2.0)
	var land := _land()
	centre = centre.clamp(land.position, land.end)
	queue_redraw()


# What is under that point stays there.
func _zoom(times: float, under: Vector2) -> void:
	var offset := under - size / 2.0
	var place := centre + offset / zoom
	zoom = clampf(zoom * times, FARTHEST, NEAREST)
	centre = place - offset / zoom


func _gui_input(event: InputEvent) -> void:
	if event is InputEventMouseMotion and event.button_mask & MOUSE_BUTTON_MASK_LEFT:
		centre -= event.relative / zoom
	elif event is InputEventMouseButton and event.pressed and event.button_index in [MOUSE_BUTTON_WHEEL_UP, MOUSE_BUTTON_WHEEL_DOWN]:
		_zoom(1.2 if event.button_index == MOUSE_BUTTON_WHEEL_UP else 1.0 / 1.2, event.position)


func _draw() -> void:
	draw_rect(Rect2(Vector2.ZERO, size), Color("0b0d0c"))
	var land := _land()
	var shown := Rect2((land.position - LAND.position) / LAND.size * PICTURE.get_size(), land.size / LAND.size * PICTURE.get_size())
	draw_texture_rect_region(PICTURE, Rect2(_at(land.position), land.size * zoom), shown, Color(0.9, 0.9, 0.9))
	var tree: Node3D = UI.player.get_node("../LightTree")
	if not Game.tree_restored:
		for withered in Geometry2D.intersect_polygons(_circle(spot(tree.global_position), BLIGHT * zoom), [_at(land.position), _at(Vector2(land.end.x, land.position.y)), _at(land.end), _at(Vector2(land.position.x, land.end.y))]):
			draw_colored_polygon(withered, Color(0.2, 0.05, 0.32, 0.6))

	for person: Node3D in get_tree().get_nodes_in_group("talkers"):
		if person.get("model") and person.global_position.y > Game.UNDERGROUND and land.has_point(Vector2(person.global_position.x, person.global_position.z)):
			_dot(spot(person.global_position), UI.PAPER)
	if Game.lost_light > 0:
		_dot(spot(Game.lost_place), Color("8fd8ff"))
	if is_instance_valid(goal):
		# Far away it stays at the edge, towards where it is.
		_rhombus(spot(goal.global_position).clamp(Vector2.ONE * 14.0, size - Vector2.ONE * 14.0))
	_arrow(spot(UI.player.global_position), 0.0)

	for place: String in PLACES:
		if land.has_point(PLACES[place]):
			var at := _at(PLACES[place]) - Vector2(UI.TITLE_FONT.get_string_size(place, HORIZONTAL_ALIGNMENT_LEFT, -1, 22).x / 2.0, 0)
			draw_string_outline(UI.TITLE_FONT, at, place, HORIZONTAL_ALIGNMENT_LEFT, -1, 22, 8, Color(0, 0, 0, 0.85))
			draw_string(UI.TITLE_FONT, at, place, HORIZONTAL_ALIGNMENT_LEFT, -1, 22, UI.GOLD)
