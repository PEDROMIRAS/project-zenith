extends SceneTree
# Shrinks the textures of the packs and writes them where the game expects them. PACKS as in characters.gd.
var packs := OS.get_environment("PACKS") + "/"

func _initialize() -> void:
	var clothes := packs + "x_modular-character-outfits-fantasy/Modular Character Outfits - Fantasy[Standard]/Textures/"
	var bodies := packs + "x_universal-base-characters/Universal Base Characters[Standard]/"
	for kind in ["Peasant", "Ranger"]:
		for n in ["", "_2", "_3"]:
			shrink(clothes + "%s/T_%s%s_BaseColor.png" % [kind, kind, n], "%s%s" % [kind.to_lower(), n], 2048)
		shrink(clothes + "%s/T_%s_ORM.png" % [kind, kind], kind.to_lower() + "_orm", 1024)
		shrink(clothes + "%s/T_%s_Normal.png" % [kind, kind], kind.to_lower() + "_normal", 1024)
	# The green of the ranger becomes the blue of the hero and the white of Alba.
	dye("ranger", "ranger_hero", func(c: Color) -> Color: return Color.from_hsv(0.6, c.s * 0.62, c.v * 0.72))
	dye("ranger", "ranger_alba", func(c: Color) -> Color: return Color.from_hsv(0.11, c.s * 0.16, minf(c.v * 1.7, 0.93)))
	var props := packs + "x_fantasy-props-megakit/Exports/glTF/T_Trim_"
	for kind in ["Props", "Metal", "Furniture", "Cloth"]:
		shrink(props + kind + "_BaseColor.png", "trim_" + kind.to_lower(), 1024)
		shrink(props + kind + "_ORM.png", "trim_%s_orm" % kind.to_lower(), 1024)
		shrink(props + kind + "_Normal.png", "trim_%s_normal" % kind.to_lower(), 1024)
	var base := bodies + "Base Characters/Textures/"
	shrink(base + "T_Superhero_Male_Ligh.png", "skin_male", 1024)
	shrink(base + "T_Superhero_Female_Light_BaseColor.png", "skin_female", 1024)
	shrink(base + "T_Superhero_Male_Normal.png", "skin_male_normal", 1024)
	shrink(base + "T_Superhero_Female_Normal.png", "skin_female_normal", 1024)
	shrink(base + "T_Eye_Brown.png", "eyes", 256)
	for n in ["1", "2"]:
		shrink(bodies + "Hairstyles/Textures/T_Hair_%s_BaseColor.png" % n, "hair_" + n, 512)
		shrink(bodies + "Hairstyles/Textures/T_Hair_%s_Normal.png" % n, "hair_%s_normal" % n, 512)
	creatures()
	quit()

func shrink(from: String, to: String, size: int) -> void:
	var image := Image.load_from_file(from)
	if image == null:
		push_error("missing " + from)
		return
	image.resize(mini(size, image.get_width()), mini(size, image.get_height()), Image.INTERPOLATE_LANCZOS)
	image.save_webp("res://models/textures/%s.webp" % to, true, 0.92)


func dye(from: String, to: String, change: Callable) -> void:
	var image := Image.load_from_file("res://models/textures/%s.webp" % from)
	image.resize(1024, 1024, Image.INTERPOLATE_LANCZOS)
	for y in image.get_height():
		for x in image.get_width():
			var c := image.get_pixel(x, y)
			if c.h > 0.2 and c.h < 0.5 and c.s > 0.12:
				image.set_pixel(x, y, change.call(c))
	image.save_webp("res://models/textures/%s.webp" % to, true, 0.92)


# Bark, glowing veins and bone for the creatures; the bark comes from Poly Haven (CC0).
func creatures() -> void:
	shrink(packs + "ph/pine_bark_diff.jpg", "bark", 1024)
	shrink(packs + "ph/pine_bark_nor.jpg", "bark_normal", 1024)
	var cells := FastNoiseLite.new()
	cells.noise_type = FastNoiseLite.TYPE_CELLULAR
	cells.cellular_return_type = FastNoiseLite.RETURN_DISTANCE2_SUB
	cells.frequency = 0.012
	cells.domain_warp_enabled = true
	var patches := FastNoiseLite.new()
	patches.frequency = 0.006
	var stains := FastNoiseLite.new()
	stains.frequency = 0.02
	stains.fractal_octaves = 5
	var veins := Image.create(512, 512, false, Image.FORMAT_RGB8)
	var bone := Image.create(512, 512, false, Image.FORMAT_RGB8)
	for y in 512:
		for x in 512:
			var line := 1.0 - smoothstep(0.0, 0.09, cells.get_noise_2d(x, y) + 1.0)
			veins.set_pixel(x, y, Color.WHITE * line * smoothstep(0.0, 0.3, patches.get_noise_2d(x, y)))
			bone.set_pixel(x, y, Color("c2b595").lerp(Color("77644e"), clampf(stains.get_noise_2d(x, y) * 1.1 + 0.2, 0.0, 0.6)))
	veins.save_webp("res://models/textures/veins.webp", true, 0.9)
	bone.save_webp("res://models/textures/bone.webp", true, 0.9)
