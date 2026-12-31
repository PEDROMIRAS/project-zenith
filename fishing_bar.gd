extends Control
# The fight with a fish (fishing.gd), beside the player: the zone that is held up, the fish, and how near it is to being caught.

const TALL := 300.0
const WIDE := 50.0

var icon := Control.new()


func _ready() -> void:
	mouse_filter = MOUSE_FILTER_IGNORE
	icon.mouse_filter = MOUSE_FILTER_IGNORE
	icon.size = Vector2(100, 100)
	add_child(icon)
	UI._picture(icon, "fish")
	hide()


func _process(_delta: float) -> void:
	var fishing: Node3D = UI.player.get_node("Fishing") if is_instance_valid(UI.player) and UI.player.is_inside_tree() else null
	visible = fishing != null and fishing.state in [fishing.BITE, fishing.REEL]
	icon.visible = visible and fishing.state == fishing.REEL
	if visible:
		icon.position = Vector2(WIDE / 2, (0.5 - fishing.fish) * TALL) - icon.size / 2
		queue_redraw()


func _draw() -> void:
	# The world may have been left behind in this same frame.
	if not is_instance_valid(UI.player) or not UI.player.is_inside_tree():
		return
	var fishing: Node3D = UI.player.get_node("Fishing")
	if fishing.state == fishing.BITE:
		var head := get_viewport().get_camera_3d().unproject_position(UI.player.global_position + Vector3.UP * 2.3) - global_position
		draw_string_outline(UI.TITLE_FONT, head - Vector2(50, 0), "!", HORIZONTAL_ALIGNMENT_CENTER, 100, 72, 12, Color(0, 0, 0, 0.8))
		draw_string(UI.TITLE_FONT, head - Vector2(50, 0), "!", HORIZONTAL_ALIGNMENT_CENTER, 100, 72, UI.GOLD)
		return
	draw_style_box(UI._box(UI.INK, 10), Rect2(-10, -TALL / 2 - 10, WIDE + 40, TALL + 20))
	var top := Color("2f5a66")
	var deep := Color("0c1c26")
	draw_polygon([Vector2(0, -TALL / 2), Vector2(WIDE, -TALL / 2), Vector2(WIDE, TALL / 2), Vector2(0, TALL / 2)], [top, top, deep, deep])
	var zone := Rect2(0, (0.5 - fishing.zone - fishing.ZONE) * TALL, WIDE, fishing.ZONE * TALL)
	draw_rect(zone, Color(UI.GOLD, 0.6 if fishing.inside() else 0.25))
	draw_rect(zone, UI.GOLD, false, 2.0)
	draw_rect(Rect2(WIDE + 8, -TALL / 2, 12, TALL), Color(0, 0, 0, 0.6))
	draw_rect(Rect2(WIDE + 8, (0.5 - fishing.won) * TALL, 12, fishing.won * TALL), UI.BLOOD.lerp(Color("8fb35a"), fishing.won))
