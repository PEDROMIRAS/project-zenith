extends StaticBody3D
# A neighbour: works, strolls, comments on what happens and, some of them, trade.

const PEOPLE := {
	tobar = {
		name = "Tobar", role = "el herrero", mood = "stern", trade = "sword", clip = "chop", tool = "hammer",
		greet = "Ese filo ha visto más años que yo. Trae luz y lo despierto.",
		lines = ["El hierro del valle se ha vuelto quebradizo desde que el árbol enfermó.", "La bestia no se asusta con los golpes. Aprende cuándo descansa y castígala ahí."],
		after = ["¿Lo oyes? El yunque vuelve a cantar. El hierro sabe que hay luz."],
		barks = ["¡Aparta de las chispas!", "Un golpe más…", "El fuego nunca miente."], after_barks = ["¡Hoy el hierro obedece!"],
	},
	nerea = {
		name = "Nerea", role = "la boticaria", mood = "sorrow", trade = "flasks", goods = ["oil"], clip = "idle",
		greet = "Savia de árbol joven. Amarga, pero cierra las heridas.",
		lines = ["Bebe cuando la bestia esté lejos o en el suelo. Con prisas, la savia se derrama.", "Los marchitos no sufren. O eso me digo cada noche."],
		after = ["La savia corre clara otra vez. Mira el color: parece miel."],
		barks = ["Tres hojas, ni una más.", "Que no hierva…"], after_barks = ["¡Savia fresca!"],
	},
	iria = {
		name = "Iria", role = "la mercadera", mood = "joy", trade = "charm", goods = ["apple"], clip = "idle",
		greet = "Manzanas, zanahorias… y algo que no enseño a cualquiera.",
		lines = ["Mi carro era de los que cruzaban las cuatro tierras. Ahora no cruza nadie.", "El ámbar guarda la luz que otros pierden. No me preguntes de dónde lo saqué."],
		after = ["Si el camino se abre, seré la primera en recorrerlo."],
		barks = ["¡Manzanas del valle!", "¡Últimas zanahorias!", "Mira, mira sin miedo."], after_barks = ["¡Hoy invito yo!"],
	},
	bruna = {
		name = "Bruna", role = "la tabernera", mood = "joy", goods = ["stew"], clip = "idle",
		greet = "El guiso está caliente y el cuarto del fondo, libre. La cama son diez de luz.",
		lines = ["Siéntate donde quieras. Sobran sillas desde el invierno pasado.", "Alba no ha bajado a cenar en un mes. Dice que alguien tiene que vigilar el fuego."],
		after = ["Esta noche la casa paga. ¡Y habrá música, si alguien recuerda cómo se toca!"],
		barks = ["¡Sopa caliente!", "Esas botas, fuera de mi suelo."], after_barks = ["¡Hoy se canta!"],
	},
	elio = {
		name = "Elio", role = "el labrador", mood = "sorrow", clip = "harvest",
		lines = ["El trigo aún aguanta. Pero cada mañana la linde morada está un palmo más cerca.", "Dicen que antes había guardianes en cada tierra. Cinco, uno por árbol."],
		after = ["¡La linde ha retrocedido! He visto brotes donde ayer había ceniza."],
		barks = ["Buena espiga.", "Que no llueva hoy."], after_barks = ["¡Brotes nuevos!"],
	},
	aldara = {
		name = "Aldara", role = "la más vieja", mood = "sorrow", clip = "sit",
		lines = ["Tu cara… No. Aquel guardián murió hace cien años, y yo era una niña.", "Hubo un dios al que dejamos de rezar. A los dioses olvidados no les queda más que el hambre."],
		after = ["Cien años, y no has envejecido un día. No me lo expliques. Déjame creerlo."],
		barks = ["Qué frío hace al norte.", "Ya no cantan los mirlos."], after_barks = ["Escucha: los mirlos."],
	},
	bren = {
		name = "Bren", role = "el centinela", mood = "stern", clip = "arms", armed = true,
		lines = ["Más allá de este punto no respondo de nadie. Si algo brilla en oro, rueda.", "Fui al templo una vez. Volví yo solo.", "Encadena tres golpes: el tercero los derriba."],
		after = ["La espada ya me pesa de más. Por primera vez en años, el norte no me mira."],
		barks = ["Ojos abiertos.", "Todo quieto… de momento."], after_barks = ["El norte está en calma."],
	},
	lia = {
		name = "Lía", role = "la cazadora", mood = "stern", clip = "idle",
		path = [Vector2(6, 9), Vector2(1.5, 24), Vector2(-4, 12), Vector2(-9, 1), Vector2(0.5, -12), Vector2(7, 2)],
		lines = ["Los últimos ciervos se han ido al sur, junto a la cascada. En el bosque del norte quedan cosas que caminan como nosotros.", "Lucha en los claros. Entre los árboles no los ves venir."],
		after = ["Los ciervos han vuelto al bosque del norte. ¡Los he visto junto al sendero!"],
		barks = ["Huele a tierra seca.", "Hoy no salgo."], after_barks = ["¡Mañana salgo de caza!"],
	},
	mateo = {
		name = "Mateo", role = "el pescador", mood = "sorrow", clip = "lean",
		lines = ["Los peces ya casi no suben a la superficie. Algo les tira desde abajo.", "Si oyes al bosque callarse de golpe, no sigas andando."],
		after = ["¡Han vuelto a saltar! Llévate uno. Bueno, cuando pique."],
		barks = ["Paciencia…", "Hoy pican poco."], after_barks = ["¡Mira cómo saltan!"],
	},
	vecino = {
		name = "Oto", role = "un vecino", mood = "sorrow", clip = "sit_talk",
		lines = ["Mi hermano salió a por leña y volvió con ramas en la cabeza. Si lo ves… sé rápido."],
		after = ["Lo enterramos bajo el roble. Gracias por devolvérmelo."],
		barks = ["Otra ronda, Bruna.", "Antes éramos cuarenta."], after_barks = ["¡Por el viajero!"],
	},
	vecina = {
		name = "Sabela", role = "una vecina", mood = "sorrow", clip = "sit_talk",
		lines = ["Dicen que fuiste tú quien apareció en el camino. ¿De verdad no recuerdas nada?"],
		after = ["Anoche dejé la ventana abierta. Hacía años que no me atrevía."],
		barks = ["¿Has oído eso?", "No bebas tanto."], after_barks = ["¡Salud!"],
	},
	breixo = {
		name = "Breixo", role = "el músico", mood = "sorrow", clip = "sit",
		lines = ["Tenía un laúd. Lo quemamos en febrero: era él o los niños.", "Sé una canción de cinco guardianes. Me falta la última estrofa. Nadie la canta igual."],
		after = ["He empezado a tallar otro laúd. Y ya tengo la última estrofa: esta noche la has escrito tú."],
		barks = ["Cinco velaban, cinco…", "Acércate al fuego."], after_barks = ["¡La última estrofa!"],
	},
	dora = {
		name = "Dora", role = "la forastera", mood = "stern", clip = "sit_talk",
		lines = ["Vengo de la costa. Allí el árbol aún está en pie, pero su guardiana no abre la puerta.", "En el bosque he visto brillar cosas entre las hojas. No me atreví a pararme."],
		after = ["Contaré esto en la costa. Puede que así ella abra."],
		barks = ["La costa ya no es lo que era.", "¿Otra vez guiso?"], after_barks = ["Mañana me pongo en camino."],
	},
	moza = {
		name = "Uxía", role = "la aguadora", mood = "joy", clip = "idle", stride = "carry",
		path = [Vector2(5.4, -4.2), Vector2(0.5, 2), Vector2(-3.5, 10), Vector2(-2, 23), Vector2(2.5, 23), Vector2(3, 6)],
		lines = ["El agua del pozo sabe a hierro. Tobar dice que son manías.", "Si vas al norte, no bebas del lago."],
		after = ["¡Prueba el agua! Dulce. ¡Dulce!"],
		barks = ["¡Paso, que pesa!", "Un viaje más."], after_barks = ["¡Agua dulce!"],
	},
	# Those of Raigal have a tree of their own: that of the valley changes nothing for them.
	roi = {
		name = "Roi", role = "el leñador", mood = "stern", clip = "chop", tool = "axe", raigal = true,
		lines = ["Aquí solo cortamos lo que ya ha caído. Lo que está en pie, está mirando.", "Los abetos grandes son más viejos que el pueblo. A esos se les pide permiso hasta para pasar.", "Si vas a las ruinas, no pises el barranco de noche. Yo lo bajé una vez, y subí con el pelo de este color."],
		after = ["He plantado tres abetos. No los veré grandes. Me da igual."],
		barks = ["Madera buena. Seca.", "¡Ojo, que salta!", "Otro más para el fuego."], after_barks = ["¡Hoy planto, no corto!"],
	},
	antia = {
		name = "Antía", role = "la resinera", mood = "stern", goods = ["oil"], clip = "idle", raigal = true,
		greet = "Resina de abeto viejo. Arde en la espada como un candil, y huele mejor que el de la botica de abajo.",
		lines = ["Sangro los abetos en luna nueva. Ya no dan ámbar: dan algo más oscuro.", "¿Alba sigue sin dormir? Cuando éramos niñas le pasaba igual. Dile que Antía pregunta por ella."],
		after = ["Mira esta gota. Mírala a contraluz. Dorada."],
		barks = ["Que no toque el fuego…", "Despacio. Gota a gota."], after_barks = ["¡Resina clara!"],
	},
	maruxa = {
		name = "Maruxa", role = "la cocinera", mood = "joy", goods = ["stew", "apple"], clip = "idle", raigal = true,
		greet = "Setas, raíces y paciencia. ¿Te sirvo, o vienes a mirar?",
		lines = ["Hace treinta años que no sube nadie del valle. Y te pones a mi lado del caldero como si supieras dónde está el cucharón.", "Hedra no come con nosotros. Dice que no tiene hambre. Le dejo el plato igual, y por la mañana está limpio."],
		after = ["¡Hoy hay para repetir! No sé de dónde han salido tantas setas."],
		barks = ["¡Quien tenga hambre, que venga!", "Le falta sal.", "No metas el dedo."], after_barks = ["¡A la mesa todos!"],
	},
	brais = {
		name = "Brais", role = "el vigía", mood = "stern", clip = "arms", armed = true, raigal = true,
		lines = ["Más allá no hay vallas. Hay ciervos que ya no son ciervos.", "Cuando el ciervo baje la cabeza, ponte delante de un abeto. Y luego, quítate.", "Embiste recto y no sabe parar. Un tronco le duele más que tu espada."],
		after = ["Anoche pasó un ciervo por aquí. De los de verdad. Bajé la lanza."],
		barks = ["Algo se mueve ahí.", "No te alejes del fuego.", "Recto. Siempre embisten recto."], after_barks = ["Hoy no se mueve nada malo."],
	},
	fiz = {
		name = "Fiz", role = "el que recuerda", mood = "sorrow", clip = "sit", raigal = true,
		lines = ["Cinco árboles, cinco guardianas… y cinco que los velaban. De esos ya no habla nadie. Yo tampoco debería.", "Mi abuelo vio hundirse el árbol. Decía que uno de los que velaban bajó con él, abrazado al tronco.", "Tienes las manos de alguien que ha sostenido algo muy pesado."],
		after = ["Ya lo sé. No hace falta que digas nada. Siéntate un rato."],
		barks = ["Calla. ¿No lo oyes respirar?", "Acércate, que la lumbre es larga."], after_barks = ["Ya no respira: canta."],
	},
	noa = {
		name = "Noa", role = "la rastreadora", mood = "joy", clip = "idle", raigal = true,
		path = [Vector2(-6.5, -419), Vector2(-16, -420.5), Vector2(-20, -421.5), Vector2(-25, -428), Vector2(-20.5, -437), Vector2(-9, -438), Vector2(-3, -427)],
		lines = ["¿Has venido por el desfiladero? ¿Y las raíces? … ¿Las has cortado? ¡Roi, que las ha cortado!", "Mi hermano dice que no me aleje. Pero entre los abetos grandes hay ámbar, y él no lo ha visto.", "El barranco se cruza por el camino. Si te caes, sigue el fondo hasta la cuesta."],
		after = ["¡He llegado hasta el valle! ¡Hay un lago! ¡Nadie me había dicho lo del lago!"],
		barks = ["Huellas nuevas…", "¿Cómo es el valle?"], after_barks = ["¡Mañana vuelvo al lago!"],
	},
}
const PACE := 1.35
const BARK_DISTANCE := 7.0
const BARK_TIME := 3.2
# Height of the benches, and from there to the bone of the thigh.
const SEAT := 0.42
const THIGH := 0.08

@export var who := "tobar"

var person: Dictionary
var model: Puppet
var next_line := 0
var next_stop := 0
var pause := 0.0
var until_bark := randf_range(2.0, 9.0)
var last_beat := 0.0

@onready var player: CharacterBody3D = get_tree().get_first_node_in_group("player")


func _ready() -> void:
	person = PEOPLE[who]
	model = load("res://models/%s.tscn" % who).instantiate()
	add_child(model)
	_cheer()
	model.loop(person.clip)
	model.animation.seek(randf() * model.animation.current_animation_length)
	if person.has("tool"):
		_carry("res://props/meshes/%s.res" % person.tool, "hand_r", player.IN_HAND)
	elif person.has("armed"):
		_carry("res://models/meshes/hero_sword.res", "spine_03", player.on_back())
	if person.clip.begins_with("sit"):
		$CollisionShape3D.position.y = 0.6
		_sit()


# The clips sit in the air, behind the feet: the thighs are brought onto the bench where this person stands.
func _sit() -> void:
	model.animation.advance(0.0)
	var bones := model.skeleton
	var hip := to_local(bones.global_transform * bones.get_bone_global_pose(bones.find_bone("thigh_l")).origin)
	var knee := to_local(bones.global_transform * bones.get_bone_global_pose(bones.find_bone("calf_l")).origin)
	model.position = Vector3(0, SEAT + THIGH - minf(hip.y, knee.y), -hip.z)


# The awakening of the tree changes every face.
func _cheer() -> void:
	model.feel("joy" if _relieved() else person.mood)


# Whether their tree is awake.
func _relieved() -> bool:
	return Game.tree_restored and not person.has("raigal")


func _carry(path: String, bone: String, where: Transform3D) -> void:
	var thing := MeshInstance3D.new()
	thing.mesh = load(path)
	model.hold(thing, bone, where)


func _physics_process(delta: float) -> void:
	var offset := player.global_position - global_position
	offset.y = 0.0
	var near := offset.length() < 2.6
	if person.has("path"):
		_stroll(offset, near, delta)
	elif person.clip == "idle":
		model.face(offset.rotated(Vector3.UP, -global_rotation.y) if offset.length() < 5.0 else Vector3.BACK, delta * 0.25)
	if person.clip == "harvest" and not model.animation.is_playing():
		model.act("harvest")
	elif person.has("tool"):
		_hammer()
	_bark(offset.length(), delta)


func _stroll(offset: Vector3, near: bool, delta: float) -> void:
	pause -= delta
	var stop: Vector2 = person.path[next_stop]
	var way := Vector3(stop.x - global_position.x, 0, stop.y - global_position.z)
	if near or pause > 0.0:
		model.loop("idle")
		if near:
			model.face(offset.rotated(Vector3.UP, -global_rotation.y), delta * 0.4)
	elif way.length() < 0.3:
		next_stop = (next_stop + 1) % person.path.size()
		pause = randf_range(1.5, 5.0)
	else:
		global_position += way.normalized() * PACE * delta
		model.face(way.rotated(Vector3.UP, -global_rotation.y), delta * 0.4)
		model.loop(person.get("stride", "walk"), PACE / 1.5)


# The anvil rings when the hammer comes down, and the wood under the axe.
func _hammer() -> void:
	var beat := model.animation.current_animation_position
	if beat >= 0.5 and last_beat < 0.5:
		Sound.play("hammer" if person.tool == "hammer" else "wood", global_position)
		if person.tool == "hammer":
			Game.sparks(global_transform * (model.basis.z * 0.95 + Vector3.UP * 1.05), Color("ffb050"), 12, 4.0, 0.3)
	last_beat = beat


func _bark(distance: float, delta: float) -> void:
	until_bark -= delta
	if until_bark > 0.0 or distance > BARK_DISTANCE:
		return
	until_bark = randf_range(9.0, 18.0)
	$Bark.text = person.after_barks.pick_random() if _relieved() else person.barks.pick_random()
	_cheer()
	model.speak($Bark.text)
	var tween := create_tween()
	tween.tween_property($Bark, "modulate:a", 1.0, 0.3)
	tween.parallel().tween_property($Bark, "outline_modulate:a", 0.8, 0.3)
	tween.tween_interval(BARK_TIME)
	tween.tween_property($Bark, "modulate:a", 0.0, 0.5)
	tween.parallel().tween_property($Bark, "outline_modulate:a", 0.0, 0.5)


func invitation() -> String:
	return "Hablar con %s, %s" % [person.name, person.role]


func interact() -> void:
	_cheer()
	model.loop("sit_talk" if person.clip.begins_with("sit") else person.clip if person.clip in ["arms", "lean"] else "talk", 1.0, 0.3)
	await _attend()
	model.loop(person.clip, 1.0, 0.3)


func _attend() -> void:
	while person.has("trade") or person.has("goods"):
		var text: String = person.greet
		var offers := []
		var sales: Array[Callable] = []
		var blocked := []
		if person.has("trade"):
			var upgrade: Dictionary = Game.UPGRADES[person.trade]
			var cost := Game.price(person.trade)
			text += "\n%s: %s." % [upgrade.title, upgrade.effect.to_lower()]
			offers.append("%s   ✦ %d" % [upgrade.title, cost] if cost > 0 else "%s   (no queda nada que mejorar)" % upgrade.title)
			sales.append(_sell_upgrade)
			if cost < 0 or Game.light < cost:
				blocked.append(0)
		for item in person.get("goods", []):
			var about: Dictionary = Game.ITEMS[item]
			if Game.light < about.price or not Game.fits(item):
				blocked.append(offers.size())
			offers.append("%s   ✦ %d   (%s)" % [about.title, about.price, Game.effect(item).to_lower() if Game.fits(item) else "no te caben más"])
			sales.append(_sell_item.bind(item))
		var answer: int = await UI.choose(person.name, text, offers + ["Hablar", "Hasta luego"], blocked)
		if answer > sales.size():
			return
		if answer == sales.size():
			break
		sales[answer].call()
	await _talk()


func _sell_upgrade() -> void:
	if Game.buy(person.trade):
		Sound.play("coins")
		UI.toast("%s: nivel %d" % [Game.UPGRADES[person.trade].title, Game.levels[person.trade]])
		if person.trade == "flasks":
			player.flasks += 1


func _sell_item(item: String) -> void:
	if Game.buy_item(item):
		Sound.play("coins")
		UI.toast("%s: llevas %d" % [Game.ITEMS[item].title, Game.items[item]])


# One thing at a time, so that coming back is worth it.
func _talk() -> void:
	var lines: Array = person.after if _relieved() else person.lines
	await UI.say(person.name, [lines[next_line % lines.size()]])
	next_line += 1
