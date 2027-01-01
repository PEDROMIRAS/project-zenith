extends CanvasLayer
# Autoload "UI": status, dialogue, menus and full screens. While a window is open the world waits.

signal advanced
signal chosen(index: int)
signal menu_closed

const GOLD := Color("d9b872")
const PAPER := Color("efe7d6")
const DIM := Color("a89f8e")
const INK := Color(0.035, 0.035, 0.05, 0.88)
const BLOOD := Color("a8322c")
const LETTERS_PER_SECOND := 55.0
# How long the bar of life is for each point of it: more life is a longer bar.
const POINT_LENGTH := 44
const TITLE_FONT := preload("res://fonts/Cinzel.ttf")
const TEXT_FONT := preload("res://fonts/AlegreyaSans-Medium.ttf")
const BOLD_FONT := preload("res://fonts/AlegreyaSans-Bold.ttf")

var player: CharacterBody3D
var boss: CharacterBody3D
var talker: Node3D
# Who is being talked to.
var partner: Node3D
var in_dialogue := false
var in_menu := false
# The title and death screens hide the status and block the pause menu.
var full_screen := false
var area := ""
var shown_light := 0.0

var status := Control.new()
var life := ProgressBar.new()
# Behind the life: what the last blows took, which takes longer to go.
var lost_life := ProgressBar.new()
var life_text: Label
var quick := HBoxContainer.new()
# The slashes of light that are ready, under the life.
var beams := HBoxContainer.new()
var minimap := preload("res://minimap.gd").new()
var fishing_bar := preload("res://fishing_bar.gd").new()
var light_label: Label
var objective: Label
var prompt: PanelContainer
var prompt_text: Label
var toasts := VBoxContainer.new()
var area_title: Label
var boss_box := VBoxContainer.new()
var boss_bar := ProgressBar.new()
var wound := TextureRect.new()
var window: PanelContainer
var speaker: Label
var speech: Label
var hint: Label
var options := VBoxContainer.new()
var menu := ColorRect.new()
var menu_box := VBoxContainer.new()
# Figures as tall as capitals.
var figures := FontVariation.new()
# The bag, alone or beside an open chest, and what it tells about the chosen item.
var bag := PanelContainer.new()
var bag_body: HBoxContainer
var item_model: MeshInstance3D
var item_name: Label
var item_effect: Label
var item_text: Label
# A picture of each item, taken once.
var pictures := {}
var curtain := ColorRect.new()
var verdict: Label


func _ready() -> void:
	process_mode = PROCESS_MODE_ALWAYS
	layer = 10
	var root := Control.new()
	root.theme = _theme()
	root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(root)
	root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)

	_wound(root)
	root.add_child(status)
	status.mouse_filter = Control.MOUSE_FILTER_IGNORE
	status.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_status()
	_menu(root)
	curtain.color = Color.BLACK
	curtain.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(curtain)
	curtain.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	curtain.modulate.a = 0.0
	# Above the curtain: dreams are told in the dark.
	_window(root)
	verdict = _label(root, "", 64, GOLD, TITLE_FONT)
	verdict.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	verdict.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	verdict.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	verdict.modulate.a = 0.0
	_point()


# --- building blocks

func _theme() -> Theme:
	var theme := Theme.new()
	theme.default_font = TEXT_FONT
	theme.default_font_size = 22
	theme.set_color("font_color", "Label", PAPER)
	for state in { normal = Color.TRANSPARENT, hover = Color(GOLD, 0.16), pressed = Color(GOLD, 0.3), focus = Color(GOLD, 0.16), disabled = Color.TRANSPARENT }:
		var box := StyleBoxFlat.new()
		box.bg_color = { normal = Color.TRANSPARENT, hover = Color(GOLD, 0.16), pressed = Color(GOLD, 0.3), focus = Color(GOLD, 0.16), disabled = Color.TRANSPARENT }[state]
		box.border_width_left = 3
		box.border_color = GOLD if state in ["hover", "focus", "pressed"] else Color.TRANSPARENT
		box.set_content_margin_all(8)
		box.content_margin_left = 16
		box.content_margin_right = 16
		theme.set_stylebox(state, "Button", box)
	for state in ["font_color", "font_hover_color", "font_focus_color", "font_pressed_color"]:
		theme.set_color(state, "Button", PAPER if state == "font_color" else Color("fff3d6"))
	theme.set_color("font_disabled_color", "Button", Color(DIM, 0.55))
	theme.set_stylebox("panel", "PanelContainer", _box(INK, 24))
	theme.set_stylebox("background", "ProgressBar", _box(Color(0, 0, 0, 0.6), 0))
	theme.set_stylebox("slider", "HSlider", _box(Color(DIM, 0.4), 3))
	theme.set_stylebox("grabber_area", "HSlider", _box(GOLD, 3))
	theme.set_stylebox("grabber_area_highlight", "HSlider", _box(GOLD, 3))
	return theme


func _box(color: Color, margin: int) -> StyleBoxFlat:
	var box := StyleBoxFlat.new()
	box.bg_color = color
	box.border_color = Color(GOLD, 0.55)
	if margin > 3:
		box.set_border_width_all(1)
	box.set_content_margin_all(margin)
	return box


func _label(parent: Node, text: String, size: int, color := PAPER, font: Font = TEXT_FONT) -> Label:
	var label := Label.new()
	label.text = text
	label.add_theme_font_override("font", font)
	label.add_theme_font_size_override("font_size", size)
	label.add_theme_color_override("font_color", color)
	label.add_theme_color_override("font_shadow_color", Color(0, 0, 0, 0.75))
	label.add_theme_constant_override("shadow_offset_y", 2)
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	parent.add_child(label)
	return label


func _button(parent: Node, text: String, action: Callable) -> Button:
	var button := Button.new()
	button.text = text
	button.alignment = HORIZONTAL_ALIGNMENT_LEFT
	button.pressed.connect(func() -> void:
		Sound.play("accept")
		# Once the button has finished: the action may delete it.
		action.call_deferred())
	button.focus_entered.connect(Sound.play.bind("move"))
	button.mouse_entered.connect(button.grab_focus)
	parent.add_child(button)
	return button


# --- status

func _status() -> void:
	figures.base_font = BOLD_FONT
	figures.opentype_features = { TextServerManager.get_primary_interface().name_to_tag("lnum"): 1 }
	var frame := _box(Color(0, 0, 0, 0.65), 4)
	frame.set_expand_margin_all(2)
	lost_life.add_theme_stylebox_override("background", frame)
	lost_life.add_theme_stylebox_override("fill", _box(Color("e8c9a0"), 0))
	life.add_theme_stylebox_override("background", StyleBoxEmpty.new())
	life.add_theme_stylebox_override("fill", _box(BLOOD, 0))
	for bar: ProgressBar in [lost_life, life]:
		bar.step = 0.0
		bar.show_percentage = false
	status.add_child(lost_life)
	lost_life.position = Vector2(32, 28)
	lost_life.add_child(life)
	life.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	life_text = _label(life, "", 17, PAPER, figures)
	life_text.add_theme_constant_override("outline_size", 5)
	life_text.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.8))
	life_text.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	life_text.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	life_text.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	lost_life.add_child(beams)
	beams.position = Vector2(0, 32)
	for i in 2:
		var beam := ProgressBar.new()
		beam.custom_minimum_size = Vector2(POINT_LENGTH, 6)
		beam.max_value = 1.0
		beam.step = 0.0
		beam.show_percentage = false
		beam.add_theme_stylebox_override("background", _box(Color(0, 0, 0, 0.65), 0))
		beam.add_theme_stylebox_override("fill", _box(GOLD, 0))
		beams.add_child(beam)
	_quick()

	status.add_child(minimap)
	minimap.set_anchors_and_offsets_preset(Control.PRESET_TOP_RIGHT)
	minimap.position += Vector2(-36 - minimap.RADIUS, 34 + minimap.RADIUS)

	status.add_child(fishing_bar)
	fishing_bar.set_anchors_and_offsets_preset(Control.PRESET_CENTER)
	fishing_bar.position += Vector2(130, -10)

	objective = _label(status, "", 20)
	objective.set_anchors_and_offsets_preset(Control.PRESET_TOP_RIGHT)
	objective.grow_horizontal = Control.GROW_DIRECTION_BEGIN
	objective.offset_right = -32
	objective.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT

	light_label = _label(status, "", 30, GOLD, TITLE_FONT)
	light_label.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_RIGHT)
	light_label.grow_horizontal = Control.GROW_DIRECTION_BEGIN
	light_label.grow_vertical = Control.GROW_DIRECTION_BEGIN
	light_label.offset_right = -32
	light_label.offset_bottom = -24

	prompt = PanelContainer.new()
	prompt.add_theme_stylebox_override("panel", _box(INK, 10))
	status.add_child(prompt)
	prompt.set_anchors_and_offsets_preset(Control.PRESET_CENTER_BOTTOM)
	prompt.grow_horizontal = Control.GROW_DIRECTION_BOTH
	prompt.grow_vertical = Control.GROW_DIRECTION_BEGIN
	prompt.offset_bottom = -120
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 10)
	prompt.add_child(row)
	_label(row, "E", 22, GOLD, BOLD_FONT)
	prompt_text = _label(row, "", 22)

	status.add_child(toasts)
	toasts.set_anchors_and_offsets_preset(Control.PRESET_CENTER_BOTTOM)
	toasts.grow_horizontal = Control.GROW_DIRECTION_BOTH
	toasts.grow_vertical = Control.GROW_DIRECTION_BEGIN
	toasts.offset_bottom = -180

	area_title = _label(status, "", 46, GOLD, TITLE_FONT)
	area_title.set_anchors_and_offsets_preset(Control.PRESET_CENTER_TOP)
	area_title.grow_horizontal = Control.GROW_DIRECTION_BOTH
	area_title.offset_top = 120
	area_title.modulate.a = 0.0

	status.add_child(boss_box)
	boss_box.set_anchors_and_offsets_preset(Control.PRESET_CENTER_BOTTOM)
	boss_box.grow_horizontal = Control.GROW_DIRECTION_BOTH
	boss_box.grow_vertical = Control.GROW_DIRECTION_BEGIN
	boss_box.offset_bottom = -44
	boss_box.hide()
	_label(boss_box, "La Bestia del Templo", 24, PAPER, TITLE_FONT)
	boss_bar.custom_minimum_size = Vector2(550, 14)
	boss_bar.show_percentage = false
	boss_bar.add_theme_stylebox_override("background", _box(Color(0, 0, 0, 0.65), 0))
	boss_bar.add_theme_stylebox_override("fill", _box(Color("8d3bb0"), 0))
	boss_box.add_child(boss_bar)


# The flask and the items that have a key of their own, always in the same place.
func _quick() -> void:
	status.add_child(quick)
	quick.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_LEFT)
	quick.grow_vertical = Control.GROW_DIRECTION_BEGIN
	quick.offset_left = 32
	quick.offset_bottom = -28
	quick.add_theme_constant_override("separation", 6)
	for item: String in Game.QUICK:
		var slot := Panel.new()
		slot.custom_minimum_size = Vector2(58, 58)
		slot.add_theme_stylebox_override("panel", _box(INK, 4))
		quick.add_child(slot)
		# Fills up while the item is being used.
		var fill := ColorRect.new()
		fill.name = "Fill"
		fill.color = Color(GOLD, 0.45)
		slot.add_child(fill)
		fill.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		_picture(slot, item)
		_label(slot, InputMap.action_get_events(Game.QUICK[item])[0].as_text_physical_keycode(), 16, GOLD, figures).position = Vector2(5, 0)
		var count := _label(slot, "", 17, PAPER, figures)
		count.name = "Count"
		count.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_RIGHT, Control.PRESET_MODE_MINSIZE, 5)
		count.grow_horizontal = Control.GROW_DIRECTION_BEGIN
		count.grow_vertical = Control.GROW_DIRECTION_BEGIN


func _wound(root: Control) -> void:
	var gradient := GradientTexture2D.new()
	gradient.gradient = Gradient.new()
	gradient.gradient.set_color(0, Color(BLOOD, 0.0))
	gradient.gradient.set_offset(0, 0.55)
	gradient.gradient.set_color(1, Color(BLOOD, 0.75))
	gradient.fill = GradientTexture2D.FILL_RADIAL
	gradient.fill_from = Vector2(0.5, 0.5)
	gradient.fill_to = Vector2(1.05, 0.5)
	wound.texture = gradient
	wound.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(wound)
	wound.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	wound.modulate.a = 0.0


func _bars(delta: float) -> void:
	lost_life.custom_minimum_size = Vector2(POINT_LENGTH * Game.max_health(), 22)
	life.max_value = Game.max_health()
	lost_life.max_value = life.max_value
	life.value = move_toward(life.value, player.health, 14.0 * delta)
	life_text.text = "%d %%" % roundi(100.0 * life.ratio)
	lost_life.value = maxf(life.value, move_toward(lost_life.value, life.value, 1.6 * delta))


func _process(delta: float) -> void:
	if in_dialogue and partner:
		player.camera_rig.close_up(partner.model, delta)
	status.visible = not full_screen and is_instance_valid(player) and player.is_inside_tree() and not in_menu
	if not status.visible:
		return
	_bars(delta)
	beams.visible = Game.has_slash
	for i in player.MAX_BEAMS:
		beams.get_child(i).value = player.beams - i + float(player.blows) / player.BLOWS_PER_BEAM
	quick.visible = not in_dialogue
	for i in Game.QUICK.size():
		var item: String = Game.QUICK.keys()[i]
		var slot := quick.get_child(i)
		var carried: int = player.flasks if item == "flask" else Game.items.get(item, 0)
		slot.modulate.a = 1.0 if carried else 0.4
		slot.get_node("Count").text = "%d/%d" % [carried, Game.max_flasks()] if item == "flask" else str(carried)
		slot.get_node("Fill").anchor_top = player.drink / player.DRINK_TIME if player.drink > 0.0 and player.dose == item else 1.0
	minimap.visible = not in_dialogue and player.global_position.y > Game.UNDERGROUND
	objective.offset_top = 2 * minimap.RADIUS + 52 if minimap.visible else 26.0
	if shown_light != Game.light:
		shown_light = move_toward(shown_light, Game.light, maxf(30.0, absf(shown_light - Game.light) * 4.0) * delta)
	light_label.text = "✦ %d" % roundi(shown_light)
	# The last point of life beats at the edges of the screen.
	var pulse := 0.3 + 0.12 * sin(Time.get_ticks_msec() * 0.005) if player.health == 1 else 0.0
	wound.modulate.a = move_toward(wound.modulate.a, pulse, delta * 1.6)

	var beast: Node3D = get_tree().get_first_node_in_group("quest_target")
	minimap.goal = player.get_node_or_null("../NPC")
	match Game.quest:
		Game.Quest.NOT_STARTED:
			objective.text = "Habla con la guardiana de la aldea"
		Game.Quest.ACTIVE:
			objective.text = "Derrota a la bestia del templo" if beast else "Vuelve con Alba"
			if beast:
				minimap.goal = beast
		Game.Quest.COMPLETED:
			objective.text = ""
			minimap.goal = null
	if Game.tree_restored and not Game.has_slash:
		objective.text = "Toca el árbol de luz"
		minimap.goal = player.get_node_or_null("../LightTree")
	elif Game.gorge_open and not Game.met_hedra:
		objective.text = "Busca a la guardiana del Bosque Profundo"
		minimap.goal = player.get_node_or_null("../Hedra")

	talker = null if in_dialogue else player.fishing if player.fishing.state else _nearest_talker()
	prompt_text.text = talker.invitation() if talker else ""
	prompt.visible = prompt_text.text != ""

	var here := Game.area_at(player.global_position)
	if here != area:
		area = here
		_announce(area)

	boss_box.visible = is_instance_valid(boss) and boss.awake()
	if boss_box.visible:
		boss_bar.max_value = boss.MAX_HEALTH
		boss_bar.value = lerpf(boss_bar.value, boss.health, 1.0 - exp(-12.0 * delta))


func _nearest_talker() -> Node3D:
	var nearest: Node3D = null
	var best := 2.6
	for candidate: Node3D in get_tree().get_nodes_in_group("talkers"):
		var distance := candidate.global_position.distance_to(player.global_position)
		if distance < best:
			best = distance
			nearest = candidate
	return nearest


func _announce(text: String) -> void:
	area_title.text = text
	var tween := create_tween()
	tween.tween_property(area_title, "modulate:a", 1.0, 1.0).from(0.0)
	tween.tween_interval(1.8)
	tween.tween_property(area_title, "modulate:a", 0.0, 1.2)


func hurt() -> void:
	wound.modulate.a = 1.0


func toast(text: String, seconds := 2.4) -> void:
	var label := _label(toasts, text, 22, GOLD)
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.add_theme_constant_override("outline_size", 6)
	label.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.8))
	var tween := label.create_tween()
	tween.tween_interval(seconds)
	tween.tween_property(label, "modulate:a", 0.0, 0.6)
	tween.tween_callback(label.queue_free)


# --- dialogue

func _window(root: Control) -> void:
	window = PanelContainer.new()
	root.add_child(window)
	window.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_WIDE)
	window.grow_vertical = Control.GROW_DIRECTION_BEGIN
	window.anchor_left = 0.18
	window.anchor_right = 0.82
	window.offset_bottom = -44
	window.hide()
	var column := VBoxContainer.new()
	column.add_theme_constant_override("separation", 8)
	window.add_child(column)
	speaker = _label(column, "", 24, GOLD, TITLE_FONT)
	speech = _label(column, "", 25)
	speech.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	speech.custom_minimum_size = Vector2(300, 68)
	column.add_child(options)
	hint = _label(column, "E  Continuar", 17, DIM)
	hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT


func _open(who: String) -> void:
	in_dialogue = true
	get_tree().paused = true
	speaker.text = who
	window.show()
	_point()
	if partner:
		partner.model.process_mode = Node.PROCESS_MODE_ALWAYS


func _close() -> void:
	in_dialogue = false
	get_tree().paused = false
	window.hide()
	_point()
	if partner:
		partner.model.speak("")
	_part.call_deferred()


# Once nothing else is said, the view goes back to the player.
func _part() -> void:
	if not in_dialogue and is_instance_valid(partner) and is_instance_valid(player):
		partner.model.process_mode = Node.PROCESS_MODE_INHERIT
		player.camera_rig.step_back()
	if not in_dialogue:
		partner = null


func say(who: String, lines: Array) -> void:
	_open(who)
	options.hide()
	hint.show()
	for line: String in lines:
		_type(line)
		await advanced
	_close()


# Shows the options below a line and returns the index of the one taken; the last one means leaving.
func choose(who: String, text: String, choices: Array, disabled := []) -> int:
	_open(who)
	_type(text)
	hint.hide()
	options.show()
	for child in options.get_children():
		child.free()
	for i in choices.size():
		_button(options, choices[i], chosen.emit.bind(i)).disabled = i in disabled
	for button: Button in options.get_children():
		if not button.disabled:
			button.grab_focus.call_deferred()
			break
	var answer: int = await chosen
	_close()
	return answer


func _type(text: String) -> void:
	speech.text = text
	speech.visible_ratio = 0.0
	if partner:
		partner.model.speak(text.get_slice("\n", 0))
	var tween := speech.create_tween()
	speech.set_meta("tween", tween)
	tween.tween_property(speech, "visible_ratio", 1.0, text.length() / LETTERS_PER_SECOND)


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("inventory") or event.is_action_pressed("map"):
		if not in_menu and not in_dialogue and not full_screen and is_instance_valid(player) and player.health > 0:
			if event.is_action("map"):
				world_map()
			else:
				inventory()
		return
	if event.is_action_pressed("ui_cancel"):
		if in_dialogue:
			if options.visible:
				chosen.emit(options.get_child_count() - 1)
		elif in_menu and not full_screen:
			close_menu()
		elif not full_screen and is_instance_valid(player) and player.health > 0:
			pause_menu()
	# The click counts when it is released: still pressed, it would be a blow once the world goes on.
	elif event.is_action_pressed("interact") or in_dialogue and event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT and not event.pressed:
		if in_dialogue:
			if speech.visible_ratio < 1.0:
				speech.get_meta("tween").kill()
				speech.visible_ratio = 1.0
			elif not options.visible:
				Sound.play("move")
				advanced.emit()
			elif event.is_action_pressed("interact") and get_viewport().gui_get_focus_owner() is Button and not get_viewport().gui_get_focus_owner().disabled:
				get_viewport().gui_get_focus_owner().pressed.emit()
		elif talker and not in_menu and not full_screen and player.health > 0:
			partner = talker if talker.get("model") else null
			talker.interact()


# --- menus

func _menu(root: Control) -> void:
	menu.color = Color(0.02, 0.02, 0.035, 0.72)
	root.add_child(menu)
	menu.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	menu.add_child(menu_box)
	menu_box.set_anchors_and_offsets_preset(Control.PRESET_CENTER_LEFT)
	menu_box.grow_vertical = Control.GROW_DIRECTION_BOTH
	menu_box.offset_left = 110
	menu_box.custom_minimum_size.x = 420
	menu_box.add_theme_constant_override("separation", 6)
	menu.add_child(bag)
	bag.add_theme_stylebox_override("panel", _box(INK, 30))
	bag.set_anchors_and_offsets_preset(Control.PRESET_CENTER)
	bag.grow_horizontal = Control.GROW_DIRECTION_BOTH
	bag.grow_vertical = Control.GROW_DIRECTION_BOTH
	menu.hide()


# A small world of its own, lit for looking at an item.
func _stage(model: MeshInstance3D, size: int) -> SubViewport:
	var view := SubViewport.new()
	view.size = Vector2i(size, size)
	view.own_world_3d = true
	view.transparent_bg = true
	view.msaa_3d = Viewport.MSAA_4X
	var camera := Camera3D.new()
	# From afar: up close the materials dissolve.
	camera.position.z = 8.0
	camera.fov = 9.0
	camera.environment = Environment.new()
	camera.environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	camera.environment.ambient_light_color = Color("8d86a0")
	camera.environment.ambient_light_energy = 0.6
	view.add_child(camera)
	var lamp := DirectionalLight3D.new()
	lamp.rotation_degrees = Vector3(-40, 35, 0)
	lamp.light_color = Color("ffdca8")
	lamp.light_energy = 1.5
	view.add_child(lamp)
	view.add_child(model)
	return view


# Shows an item centred, as large as any other.
func _fit(model: MeshInstance3D, item: String) -> void:
	model.mesh = load("res://props/meshes/item_%s.res" % item)
	var bounds := model.mesh.get_aabb()
	model.scale = Vector3.ONE * 0.8 / bounds.get_longest_axis_size()
	# Tilted, to see what is in a bowl.
	model.rotation_degrees.x = 25
	model.position = -(model.basis * bounds.get_center())


func _picture(parent: Control, item: String) -> void:
	if not pictures.has(item):
		var model := MeshInstance3D.new()
		_fit(model, item)
		var view := _stage(model, 192)
		view.render_target_update_mode = SubViewport.UPDATE_ONCE
		add_child(view)
		pictures[item] = view.get_texture()
	var picture := TextureRect.new()
	picture.texture = pictures[item]
	picture.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	picture.mouse_filter = Control.MOUSE_FILTER_IGNORE
	parent.add_child(picture)
	picture.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)


func _page(title: String, size := 40) -> void:
	for child in menu_box.get_children():
		child.free()
	_label(menu_box, title, size, GOLD, TITLE_FONT)
	var line := ColorRect.new()
	line.color = Color(GOLD, 0.5)
	line.custom_minimum_size.y = 1
	menu_box.add_child(line)
	in_menu = true
	bag.hide()
	menu_box.show()
	menu.show()
	_point()


func _focus_first() -> void:
	for child in menu_box.get_children():
		if child is Button and not child.disabled:
			child.grab_focus()
			return


func close_menu() -> void:
	in_menu = false
	menu.hide()
	Game.save_settings()
	if not full_screen:
		get_tree().paused = false
	_point()
	menu_closed.emit()


# --- the bag and the chest

func inventory(back := close_menu) -> void:
	_open_bag("Inventario", back, "Llevas hasta %d de cada cosa; el resto se guarda en un cofre.   ·   Clic o Intro: usar   ·   Tab: cerrar" % Game.STACK)
	var figure := VBoxContainer.new()
	figure.custom_minimum_size.x = 215
	figure.add_theme_constant_override("separation", 3)
	bag_body.add_child(figure)
	for row in [["Vida", "%d %%" % roundi(100.0 * player.health / Game.max_health())], ["Daño", str(Game.damage())], ["Tragos", "%d de %d" % [player.flasks, Game.max_flasks()]], []] \
			+ [["Espada", ["mellada", "afilada", "de guardián"][Game.levels.sword]]] + ([["Amuleto", "de ámbar"]] if Game.levels.charm else []) \
			+ ([["Poder", "tajo de luz"]] if Game.has_slash else []) + ([["Descanso", "sueño reparador"]] if Game.comfort else []):
		if row.is_empty():
			figure.add_child(_line())
			continue
		var pair := HBoxContainer.new()
		figure.add_child(pair)
		_label(pair, row[0], 20, DIM).size_flags_horizontal = Control.SIZE_EXPAND_FILL
		_label(pair, row[1], 20, PAPER, figures)
	_grid("Bolsa", Game.items, func(item: String) -> void:
		if _usable(item):
			close_menu()
			player.use(item))
	_details(300)
	if Game.items.is_empty():
		item_text.text = "No llevas nada. Los vecinos venden, y el valle esconde."
	_focus_slot()


# The land from above, as large as the window allows.
func world_map(back := close_menu) -> void:
	_open_bag("Mapa", back, "Arrastra, WASD o flechas: recorrerlo   ·   Rueda, Q y R: ampliar y reducir   ·   M, Tab o Esc: cerrar")
	var map := preload("res://world_map.gd").new()
	map.custom_minimum_size = menu.size - Vector2(160, 240)
	bag_body.add_child(map)


# A chest: each click takes one thing across, and with Shift all of them.
func chest() -> void:
	_open_bag("Cofre", close_menu, "Clic o Intro: pasar uno   ·   con Mayús: pasar todos   ·   Tab: cerrar")
	_chest()
	_focus_slot()


func _chest() -> void:
	for child in bag_body.get_children():
		child.free()
	_grid("Bolsa", Game.items, _pass.bind(true))
	_grid("Cofre", Game.stored, _pass.bind(false))
	_details(250)
	if Game.items.is_empty() and Game.stored.is_empty():
		item_text.text = "Lo que dejes aquí te espera en cualquiera de tus cofres."


func _pass(item: String, to_chest: bool) -> void:
	if Game.move_item(item, to_chest, 999 if Input.is_key_pressed(KEY_SHIFT) else 1) == 0:
		toast("No te caben más en la bolsa")
		return
	_chest()
	_focus_slot(item, 0 if to_chest else 1)


# An empty window for the bag, over the world stopped.
func _open_bag(title: String, back: Callable, help: String) -> void:
	get_tree().paused = true
	in_menu = true
	menu_box.hide()
	for child in bag.get_children():
		child.free()
	var column := VBoxContainer.new()
	column.add_theme_constant_override("separation", 16)
	bag.add_child(column)
	var head := HBoxContainer.new()
	head.add_theme_constant_override("separation", 24)
	column.add_child(head)
	_label(head, title, 34, GOLD, TITLE_FONT).size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_label(head, "✦ %d" % Game.light, 26, GOLD, TITLE_FONT)
	_button(head, "Cerrar", back).name = "Close"
	column.add_child(_line())
	bag_body = HBoxContainer.new()
	bag_body.add_theme_constant_override("separation", 30)
	column.add_child(bag_body)
	column.add_child(_line())
	_label(column, help, 18, DIM)
	bag.show()
	menu.show()
	_point()


func _line() -> ColorRect:
	var line := ColorRect.new()
	line.color = Color(GOLD, 0.35)
	line.custom_minimum_size.y = 1
	return line


# Twelve places, those with something first.
func _grid(title: String, things: Dictionary, action: Callable) -> void:
	var column := VBoxContainer.new()
	column.add_theme_constant_override("separation", 10)
	bag_body.add_child(column)
	_label(column, title, 20, DIM)
	var grid := GridContainer.new()
	grid.name = "Grid"
	grid.columns = 4
	grid.add_theme_constant_override("h_separation", 8)
	grid.add_theme_constant_override("v_separation", 8)
	column.add_child(grid)
	var held := Game.ITEMS.keys().filter(func(item: String) -> bool: return things.has(item))
	for i in 12:
		if i >= held.size():
			var empty := Panel.new()
			empty.custom_minimum_size = Vector2(88, 88)
			empty.add_theme_stylebox_override("panel", _frame(Color(DIM, 0.18), Color(0, 0, 0, 0.25)))
			grid.add_child(empty)
			continue
		var item: String = held[i]
		var slot := _button(grid, "", action.bind(item))
		slot.set_meta("item", item)
		slot.custom_minimum_size = Vector2(88, 88)
		slot.tooltip_text = ""
		for state in ["normal", "hover", "pressed", "focus"]:
			slot.add_theme_stylebox_override(state, _frame(Color(DIM, 0.45), Color(0, 0, 0, 0.45)) if state == "normal" else _frame(GOLD, Color(GOLD, 0.14)))
		slot.focus_entered.connect(_show_item.bind(item))
		_picture(slot, item)
		if things[item] > 1:
			var count := _label(slot, str(things[item]), 20, GOLD if things == Game.items and not Game.fits(item) else PAPER, figures)
			count.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_RIGHT, Control.PRESET_MODE_MINSIZE, 7)
			count.grow_horizontal = Control.GROW_DIRECTION_BEGIN
			count.grow_vertical = Control.GROW_DIRECTION_BEGIN


func _frame(edge: Color, inside: Color) -> StyleBoxFlat:
	var box := StyleBoxFlat.new()
	box.bg_color = inside
	box.border_color = edge
	box.set_border_width_all(1)
	return box


func _details(width: float) -> void:
	var column := VBoxContainer.new()
	column.custom_minimum_size.x = width
	bag_body.add_child(column)
	var frame := SubViewportContainer.new()
	frame.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	column.add_child(frame)
	item_model = MeshInstance3D.new()
	frame.add_child(_stage(item_model, 170))
	item_name = _label(column, "", 24, GOLD, TITLE_FONT)
	item_effect = _label(column, "", 19)
	item_text = _label(column, "", 19, DIM)
	for text: Label in [item_name, item_effect, item_text]:
		text.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		text.custom_minimum_size.x = width
		text.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER


# The place of an item, or the nearest thing that can be pointed at. Side: 0 the bag, 1 the chest.
func _focus_slot(item := "", side := 0) -> void:
	var slots := bag_body.find_children("*", "Button", true, false)
	var own := slots.filter(func(slot: Button) -> bool: return slot.get_meta("item") == item)
	# When it is on both sides, the first is that of the bag.
	var target: Button = bag.find_child("Close", true, false) if slots.is_empty() else slots[0]
	if not own.is_empty():
		target = own[0] if side == 0 else own[-1]
	target.grab_focus()


func _usable(item: String) -> bool:
	return not Game.ITEMS[item].has("keepsake")


func _show_item(item: String) -> void:
	var about: Dictionary = Game.ITEMS[item]
	_fit(item_model, item)
	item_name.text = about.title
	item_effect.text = Game.effect(item)
	item_text.text = about.text


func pause_menu() -> void:
	get_tree().paused = true
	_page("Pausa")
	_button(menu_box, "Continuar", close_menu)
	_button(menu_box, "Inventario", inventory.bind(pause_menu))
	_button(menu_box, "Mapa", world_map.bind(pause_menu))
	_button(menu_box, "Ajustes", settings_menu.bind(pause_menu))
	_button(menu_box, "Controles", controls_menu.bind(pause_menu))
	_button(menu_box, "Guardar y volver al título", func() -> void:
		Game.save()
		close_menu()
		get_tree().change_scene_to_file(Game.TITLE))
	_focus_first()


func settings_menu(back: Callable) -> void:
	_page("Ajustes")
	_slider("Sensibilidad del ratón", 0.2, 3.0, "sensitivity")
	_slider("Volumen", 0.0, 1.0, "volume")
	var invert := _button(menu_box, "", func() -> void: Game.invert_y = not Game.invert_y)
	var name_invert := func() -> void: invert.text = "Invertir el eje vertical: %s" % ("sí" if Game.invert_y else "no")
	invert.pressed.connect(name_invert, CONNECT_DEFERRED)
	name_invert.call()
	_button(menu_box, "Pantalla completa", func() -> void:
		var full := DisplayServer.window_get_mode() == DisplayServer.WINDOW_MODE_FULLSCREEN
		DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_WINDOWED if full else DisplayServer.WINDOW_MODE_FULLSCREEN))
	_button(menu_box, "Atrás", func() -> void:
		Game.save_settings()
		back.call())
	_focus_first()


func _slider(text: String, low: float, high: float, setting: String) -> void:
	_label(menu_box, text, 20, DIM)
	var slider := HSlider.new()
	slider.min_value = low
	slider.max_value = high
	slider.step = 0.05
	slider.value = Game.get(setting)
	slider.custom_minimum_size.y = 26
	slider.value_changed.connect(func(value: float) -> void:
		Game.set(setting, value)
		if setting == "volume":
			AudioServer.set_bus_volume_db(0, linear_to_db(value)))
	menu_box.add_child(slider)


func controls_menu(back: Callable) -> void:
	_page("Controles")
	var grid := GridContainer.new()
	grid.columns = 2
	grid.add_theme_constant_override("h_separation", 36)
	menu_box.add_child(grid)
	for row in [["WASD o flechas", "Moverse"], ["Ratón, Q y R", "Girar la cámara"], ["Rueda del ratón", "Acercar o alejar la cámara"], ["Clic izquierdo o J", "Atacar; encadena tres golpes"]] + ([["Clic derecho o K", "Mantener y soltar: tajo de luz"]] if Game.has_slash else []) + [["Espacio", "Saltar"], ["Mayús", "Rodar"], ["F", "Beber del frasco"], ["1 a 4", "Usar un objeto"], ["I o Tab", "Inventario"], ["M", "Mapa"], ["E", "Hablar, abrir, pescar y continuar"], ["Esc", "Pausa"]]:
		_label(grid, row[0], 21, GOLD)
		_label(grid, row[1], 21)
	_button(menu_box, "Atrás", back)
	_focus_first()


func title_menu() -> void:
	full_screen = true
	area = ""
	menu.color.a = 0.0
	_page("Zenith", 92)
	_label(menu_box, "La luz que cae", 26, PAPER)
	if Game.has_save():
		_button(menu_box, "Continuar", func() -> void:
			if Game.load_save():
				_start()
			else:
				toast_error("La partida guardada no se puede leer. Empieza una nueva."))
	_button(menu_box, "Nueva partida", func() -> void:
		if Game.has_save():
			_page("¿Empezar de nuevo?")
			_label(menu_box, "La partida guardada se perderá.", 21)
			_button(menu_box, "Empezar de nuevo", _start_new)
			_button(menu_box, "Volver", title_menu)
			_focus_first()
		else:
			_start_new())
	_button(menu_box, "Ajustes", settings_menu.bind(title_menu))
	_button(menu_box, "Controles", controls_menu.bind(title_menu))
	if not OS.has_feature("web"):
		_button(menu_box, "Salir", get_tree().quit)
	_focus_first()


func toast_error(text: String) -> void:
	_label(menu_box, text, 20, Color("e08a7a"))


func _start_new() -> void:
	Game.new_game()
	_start()


func _start() -> void:
	Game.save_settings()
	in_menu = false
	# Nothing else can be chosen while it darkens.
	menu_box.propagate_call("set_disabled", [true])
	await fade(1.0, 0.5)
	menu.hide()
	menu.color.a = 0.72
	full_screen = false
	_point()
	get_tree().change_scene_to_file(Game.WORLD)
	fade(0.0, 1.2)


# --- full screens

func fade(darkness: float, seconds: float) -> void:
	var tween := create_tween()
	tween.tween_property(curtain, "modulate:a", darkness, seconds)
	await tween.finished


func _verdict(text: String, color: Color) -> void:
	verdict.text = text
	verdict.add_theme_color_override("font_color", color)
	create_tween().tween_property(verdict, "modulate:a", 1.0, 0.8).from(0.0)


# Darkens, lets the world start again and opens the eyes.
func fallen(change: Callable) -> void:
	await get_tree().create_timer(1.0).timeout
	Sound.play("bell")
	_verdict("Has caído", BLOOD.lightened(0.25))
	await fade(1.0, 1.8)
	await _reopen(change)


# Through a door: the world waits in the dark.
func passage(change: Callable) -> void:
	full_screen = true
	get_tree().paused = true
	await fade(1.0, 0.35)
	get_tree().paused = false
	await _reopen(change)


func sleeping() -> void:
	full_screen = true
	Sound.play("rest")
	await fade(1.0, 1.4)
	await say("Sueñas", Game.dream())
	await _reopen(Game.sleep)
	toast("Has dormido bien: tu vida máxima aumenta")


func resting(change: Callable) -> void:
	full_screen = true
	Sound.play("rest")
	await fade(1.0, 0.7)
	await _reopen(change)


func _reopen(change: Callable) -> void:
	change.call()
	create_tween().tween_property(verdict, "modulate:a", 0.0, 0.5)
	await get_tree().create_timer(0.4).timeout
	full_screen = false
	await fade(0.0, 0.9)


func victory(text: String) -> void:
	_verdict(text, GOLD)
	await get_tree().create_timer(3.0).timeout
	create_tween().tween_property(verdict, "modulate:a", 0.0, 1.2)


# The pointer belongs to the camera unless something has to be chosen.
func _point() -> void:
	var free := in_menu or in_dialogue
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE if free else Input.MOUSE_MODE_CAPTURED


# A browser takes the pointer back on its own; a click returns it to the camera.
func _input(event: InputEvent) -> void:
	if event is InputEventMouseButton and event.pressed and not in_menu and not in_dialogue and not full_screen:
		_point()
	# Here, before the buttons: they would take Tab to move between them.
	elif (event.is_action_pressed("inventory") or event.is_action_pressed("map")) and in_menu and bag.visible:
		close_menu()
		get_viewport().set_input_as_handled()


# Closing the window is leaving: what was won since the last rest is kept.
func _notification(what: int) -> void:
	if what == NOTIFICATION_WM_CLOSE_REQUEST and not full_screen and is_instance_valid(player) and player.health > 0:
		Game.save()
