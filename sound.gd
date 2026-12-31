extends Node
# Autoload "Sound": Sound.play("cut", place). Files are res://sounds/<name>_<n>.ogg, already at their loudness (tools/sounds.py);
# each play picks one of them.

const TAKES := {
	step_stone = 6, step_earth = 6, step_wood = 4, swing = 4, heavy = 2, cut = 2, wood = 4, crack = 4, roll = 3, hurt = 3, drink = 1,
	growl = 4, lash = 3, die = 2, beast_attack = 2, beast_hurt = 2, beast_die = 1, roar = 1, stones = 2, crash = 2, thump = 2,
	hammer = 3, coins = 2, door = 2, cluck = 3, caw = 2, splash = 2, pickup = 2, move = 1, accept = 1, light = 1, heal = 1, rest = 1, bell = 1, bloom = 1,
}
const VOICES := 16
# Beyond this distance from the listener nothing is heard.
const EARSHOT := 45.0
const LAKE := Vector3(-34, 0, -78)

var streams := {}
var flat: Array[AudioStreamPlayer] = []
var placed: Array[AudioStreamPlayer3D] = []
var next := 0
var around := {}
var river := AudioStreamPlayer3D.new()


func _ready() -> void:
	process_mode = PROCESS_MODE_ALWAYS
	AudioServer.add_bus_effect(0, AudioEffectHardLimiter.new())
	# Everything that is not a menu; it echoes a little under a roof.
	AudioServer.add_bus()
	AudioServer.set_bus_name(1, "World")
	var echo := AudioEffectReverb.new()
	echo.room_size = 0.35
	echo.damping = 0.7
	echo.wet = 0.12
	AudioServer.add_bus_effect(1, echo)
	AudioServer.set_bus_effect_enabled(1, 0, false)
	for sound in TAKES:
		streams[sound] = range(1, TAKES[sound] + 1).map(func(n: int) -> AudioStream: return load("res://sounds/%s_%d.ogg" % [sound, n]))
	for i in VOICES:
		flat.append(AudioStreamPlayer.new())
		add_child(flat[i])
		var voice := AudioStreamPlayer3D.new()
		# The camera follows from some metres behind: full volume up to there.
		voice.unit_size = 9.0
		voice.max_db = 0.0
		voice.max_distance = EARSHOT
		voice.panning_strength = 0.7
		voice.bus = "World"
		placed.append(voice)
		add_child(voice)
	for n in ["birds", "wind", "gloom", "river", "fire"]:
		# The fires of the scenes share this stream.
		around[n] = load("res://sounds/%s.ogg" % n)
		around[n].loop = true
	for n in ["birds", "wind", "gloom"]:
		var voice := AudioStreamPlayer.new()
		voice.stream = around[n]
		voice.volume_db = -80.0
		add_child(voice)
		voice.play()
		around[n] = voice
	river.stream = around.river
	river.unit_size = 14.0
	river.max_db = 0.0
	river.max_distance = 60.0
	river.position = LAKE
	river.volume_db = -80.0
	add_child(river)
	river.play()


func play(sound: String, place := Vector3.INF, pitch := 1.0) -> void:
	next = (next + 1) % VOICES
	var voice: Node = flat[next]
	if place != Vector3.INF:
		voice = placed[next]
		voice.position = place
	voice.stream = streams[sound].pick_random()
	voice.pitch_scale = pitch * randf_range(0.95, 1.05)
	voice.play()


# Birds, wind and water in the living valley, a low murmur in the withered land; 0 to 1.
func ambience(withered: float, delta: float) -> void:
	var indoors := get_viewport().get_camera_3d().global_position.y < Game.UNDERGROUND
	AudioServer.set_bus_effect_enabled(1, 0, indoors)
	var outside := 0.0 if indoors else 1.0
	for pair in [[around.birds, outside * (1.0 - withered)], [around.wind, maxf(outside, 0.15)], [around.gloom, withered], [river, outside]]:
		pair[0].volume_db = lerpf(pair[0].volume_db, linear_to_db(maxf(pair[1], 0.0001)), minf(delta * 2.0, 1.0))
