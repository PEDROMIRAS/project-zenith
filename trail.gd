extends MeshInstance3D
# The arc of light that the edge of the sword leaves behind.

const LIFE := 0.13
const STEPS := 4
const BLADE := [Vector3(0, 0.28, 0), Vector3(0, 0.92, 0)]

var sword: MeshInstance3D
var cutting := false
# Oldest first: [low point, high point, age].
var marks := []
var ribbon := ImmediateMesh.new()


func _ready() -> void:
	mesh = ribbon
	top_level = true
	global_transform = Transform3D.IDENTITY


func _process(delta: float) -> void:
	for mark in marks:
		mark[2] += delta
	marks = marks.filter(func(mark): return mark[2] < LIFE)
	if cutting and delta > 0.0:
		marks.append([sword.global_transform * BLADE[0], sword.global_transform * BLADE[1], 0.0])
	ribbon.clear_surfaces()
	if marks.size() < 3:
		return
	ribbon.surface_begin(Mesh.PRIMITIVE_TRIANGLE_STRIP)
	for i in marks.size() - 1:
		var around := [marks[maxi(i - 1, 0)], marks[i], marks[i + 1], marks[mini(i + 2, marks.size() - 1)]]
		for step in STEPS:
			var t := float(step) / STEPS
			var fade := (1.0 - lerpf(marks[i][2], marks[i + 1][2], t) / LIFE) * 0.55
			for side in 2:
				ribbon.surface_set_color(Color(0.8, 0.9, 1.0, fade * (0.15 if side == 0 else 1.0)))
				ribbon.surface_add_vertex(around[1][side].cubic_interpolate(around[2][side], around[0][side], around[3][side], t))
	ribbon.surface_end()
