extends SceneTree
# Copies the chosen CC0 sounds from OpenGameArt into sounds/ and synthesises the rest. SOUNDS is the download folder.
# godot --headless --path . --script tools/sounds.gd
const RATE := 22050
const PICK := {
	swing_1 = "sfx100v2_air_03", swing_2 = "sword.4", heavy_1 = "sfx100v2_air_02",
	cut_1 = "blade_01", cut_2 = "blade_02", cut_3 = "blade_03",
	wood_1 = "wood_breaking_01", wood_2 = "wood_hit_03", wood_3 = "wood_hit_07",
	step_1 = "sfx100v2_footstep_01", step_2 = "sfx100v2_footstep_02",
	roll_1 = "sfx100v2_items_02", hurt_1 = "hurt_04", hurt_2 = "grunt_02",
	growl_1 = "creature_monster_03", growl_2 = "creature_monster_04", lash_1 = "troll_01", lash_2 = "creature_hurt_01", die_1 = "creature_die_01",
	beast_hurt_1 = "monster_07", beast_attack_1 = "creature_roar_01", beast_die_1 = "monster_04", roar_1 = "monster_roar",
	stones_1 = "stones_03", crash_1 = "wood_slam_02",
	light_1 = "item_gem_01", coins_1 = "item_coins_02", hammer_1 = "metal_hit_01", hammer_2 = "metal_hit_04",
	drink_1 = "burble_01", heal_1 = "spell_01", rest_1 = "spell_02", move_1 = "item_wood_02", accept_1 = "item_misc_04",
}
var rng := RandomNumberGenerator.new()


func _initialize() -> void:
	rng.seed = 5
	var found := {}
	_find(OS.get_environment("SOUNDS") + "/", found)
	for sound in PICK:
		if found.has(PICK[sound]):
			var path: String = found[PICK[sound]]
			DirAccess.copy_absolute(path, ProjectSettings.globalize_path("res://sounds/%s.%s" % [sound, path.get_extension()]))
		else:
			push_error("missing " + PICK[sound])
	_write("thump_1", 0.8, func(t: float) -> float: return sin(TAU * (34.0 * t - 11.0 * exp(-t * 9.0))) * exp(-t * 6.0) + rng.randf_range(-0.4, 0.4) * exp(-t * 28.0))
	_write("bell_1", 5.0, func(t: float) -> float:
		var sum := 0.0
		for p in [[0.5, 0.5, 0.7], [1.0, 1.0, 0.9], [1.19, 0.7, 1.4], [1.56, 0.5, 1.7], [2.0, 0.6, 1.9], [2.74, 0.35, 3.0]]:
			sum += sin(TAU * 110.0 * p[0] * t) * p[1] * exp(-t * p[2])
		return sum * 0.35 * minf(t * 200.0, 1.0))
	_write("bloom_1", 6.0, func(t: float) -> float:
		var sum := 0.0
		var notes := [220.0, 277.18, 329.63, 440.0, 554.37, 659.25, 880.0]
		for i in notes.size():
			var local := t - i * 0.32
			if local > 0.0:
				sum += (sin(TAU * notes[i] * local) + 0.3 * sin(TAU * notes[i] * 2.003 * local)) * minf(local * 6.0, 1.0) * exp(-local * 0.75)
		return sum * 0.17 * minf((6.0 - t) * 2.0, 1.0))
	for n in 3:
		var base := 2600.0 + n * 700.0
		_write("bird_%d" % (n + 1), 0.9, func(t: float) -> float:
			var note := fmod(t, 0.15 + n * 0.05)
			return sin(TAU * (base * note + 4000.0 * note * note * (1 - n))) * sin(PI * minf(note / 0.09, 1.0)) * 0.35 * (1.0 if t < 0.7 else 0.0))
	_loop("wind", 8.0, 0.03, 0.0)
	_loop("gloom", 8.0, 0.012, 0.35)
	quit()


func _find(folder: String, found: Dictionary) -> void:
	for sub in DirAccess.get_directories_at(folder):
		_find(folder + sub + "/", found)
	for file in DirAccess.get_files_at(folder):
		if file.get_extension() in ["ogg", "wav"]:
			found[file.get_basename()] = folder + file


func _write(sound: String, seconds: float, wave: Callable) -> void:
	var samples := PackedFloat32Array()
	for i in int(seconds * RATE):
		samples.append(wave.call(float(i) / RATE))
	_save(sound, samples)


# Filtered noise whose end melts into its beginning, with an optional low hum.
func _loop(sound: String, seconds: float, softness: float, hum: float) -> void:
	var count := int(seconds * RATE)
	var fade := RATE
	var raw := PackedFloat32Array()
	var low := 0.0
	var lower := 0.0
	for i in count + fade:
		var t := float(i) / RATE
		low += (rng.randf_range(-1, 1) - low) * softness * (1.0 + 0.6 * sin(TAU * t / seconds * 2.0))
		lower += (low - lower) * 0.2
		raw.append(lower * 3.0 + hum * (sin(TAU * 41.0 * t) + 0.6 * sin(TAU * 61.5 * t) * sin(TAU * t / seconds)) * 0.4)
	var samples := PackedFloat32Array()
	for i in count:
		var mix := minf(float(i) / fade, 1.0)
		samples.append(raw[i] * mix + raw[i + count] * (1.0 - mix) if i < fade else raw[i])
	_save(sound, samples)


func _save(sound: String, samples: PackedFloat32Array) -> void:
	var data := PackedByteArray()
	data.resize(samples.size() * 2)
	for i in samples.size():
		data.encode_s16(i * 2, int(clampf(samples[i], -1.0, 1.0) * 32767))
	var stream := AudioStreamWAV.new()
	stream.format = AudioStreamWAV.FORMAT_16_BITS
	stream.mix_rate = RATE
	stream.data = data
	stream.save_to_wav("res://sounds/%s.wav" % sound)
