extends Node
# Autoload "Sound": Sound.play("hit", place). Files are res://sounds/<name>_<n>; each play picks one of them.

# Number of recordings and gain in dB of each sound.
const SOUNDS := {
	swing = [2, -4], heavy = [1, 0], cut = [3, 6], wood = [3, -2], step = [2, 5], roll = [1, 0], hurt = [2, -2],
	growl = [2, 3], lash = [2, -3], die = [1, -4], beast_hurt = [1, -6], beast_attack = [1, -2], beast_die = [1, 2], roar = [1, 4],
	stones = [1, 4], crash = [1, 0], thump = [1, 0], bell = [1, -2], bloom = [1, 0], light = [1, 0], coins = [1, 4],
	hammer = [2, -8], drink = [1, 2], heal = [1, -5], rest = [1, -3], move = [1, 0], accept = [1, 0], bird = [3, -16],
}
const VOICES := 20
# Beyond this distance from the listener nothing is heard.
const EARSHOT := 45.0

var streams := {}
var voices: Array[AudioStreamPlayer] = []
var next := 0
var wind := AudioStreamPlayer.new()
var gloom := AudioStreamPlayer.new()
var until_bird := 3.0


func _ready() -> void:
	process_mode = PROCESS_MODE_ALWAYS
	for sound in SOUNDS:
		streams[sound] = []
		for i in SOUNDS[sound][0]:
			var path := "res://sounds/%s_%d" % [sound, i + 1]
			streams[sound].append(load(path + (".ogg" if ResourceLoader.exists(path + ".ogg") else ".wav")))
	for i in VOICES:
		voices.append(AudioStreamPlayer.new())
		add_child(voices[i])
	for loop in [[wind, "wind"], [gloom, "gloom"]]:
		loop[0].stream = load("res://sounds/%s.wav" % loop[1])
		loop[0].volume_db = -80.0
		add_child(loop[0])
		loop[0].play()


func play(sound: String, place := Vector3.INF, pitch := 1.0) -> void:
	var gain: float = SOUNDS[sound][1]
	if place != Vector3.INF:
		var camera := get_viewport().get_camera_3d()
		var distance := camera.global_position.distance_to(place) if camera else 0.0
		if distance > EARSHOT:
			return
		# The camera follows from about ten metres; nothing gets louder than that.
		gain -= maxf(0.0, distance - 10.0) * 0.8
	var voice := voices[next]
	next = (next + 1) % VOICES
	voice.stream = streams[sound].pick_random()
	voice.volume_db = gain
	voice.pitch_scale = pitch * randf_range(0.93, 1.07)
	voice.play()


# Wind and birds in the living valley, a low hum in the withered land; 0 to 1.
func ambience(withered: float, delta: float) -> void:
	var indoors := get_viewport().get_camera_3d().global_position.y < Game.UNDERGROUND
	wind.volume_db = lerpf(wind.volume_db, -34.0 if indoors else -14.0, delta * 2.0)
	gloom.volume_db = lerpf(gloom.volume_db, linear_to_db(maxf(withered, 0.0001)) - 8.0, delta * 2.0)
	until_bird -= delta
	if until_bird <= 0.0:
		until_bird = randf_range(2.0, 7.0)
		if withered < 0.3 and not indoors:
			play("bird", Vector3.INF, randf_range(0.85, 1.2))
