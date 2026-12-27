extends CPUParticles3D
# A fire whose light trembles.

var time := randf() * 10.0


func _process(delta: float) -> void:
	time += delta
	$Light.light_energy = 2.6 + 0.5 * sin(time * 9.0) * sin(time * 5.3) + 0.25 * sin(time * 23.0)
