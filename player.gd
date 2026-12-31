extends CharacterBody3D

const SPEED := 6.5
const ACCELERATION := 45.0
# From the edge of the enemy, whatever its size.
const ATTACK_REACH := 1.4
# How far an attack turns by itself towards an enemy in front.
const AIM_REACH := 4.0
# Seconds of each clip: where it starts, where the edge meets the enemy and where the next blow may follow.
const COMBO := [
	{ clip = "swing_a", from = 0.06, hit = 0.22, end = 0.42, speed = 1.25, recovery = "swing_a_end", extra = 0, reach = 0.0, lunge = 5.0 },
	{ clip = "swing_b", from = 0.05, hit = 0.24, end = 0.45, speed = 1.25, recovery = "swing_b_end", extra = 0, reach = 0.0, lunge = 5.0 },
	{ clip = "swing_c", from = 0.22, hit = 0.68, end = 1.1, speed = 1.75, recovery = "", extra = 1, reach = 0.4, lunge = 7.0 },
]
# The blow that throws the slash of light, what it adds to the damage of the sword, how long it takes to charge and how
# fast one walks meanwhile.
const SLASH := { clip = "swing_b", from = 0.05, hit = 0.22, end = 0.45, speed = 1.1, recovery = "swing_b_end", extra = 1, reach = 0.0, lunge = 0.0, beam = true }
const SLASH_DAMAGE := 2
const CHARGE_TIME := 0.6
const GLEAM_TIME := 4.0
const CHARGE_PACE := 0.3
# Slashes that can be kept, and blows that must land to earn one.
const MAX_BEAMS := 2
const BLOWS_PER_BEAM := 3
# Time to continue the combo after a blow ends.
const COMBO_WINDOW := 0.45
const DODGE_SPEED := 11.0
const DODGE_TIME := 0.42
const DODGE_COOLDOWN := 0.7
# Metres per second upwards, and how much heavier than normal the player is: 1.2 m high, without floating.
const JUMP_SPEED := 6.2
const WEIGHT := 1.6
# In the air one hardly changes course.
const AIR_ACCELERATION := 14.0
# The jump forgives this long after leaving the ground and before touching it.
const JUMP_GRACE := 0.13
const MERCY_TIME := 0.8
const STAGGER_TIME := 0.32
const DRINK_TIME := 0.6
# How fast one walks while using something.
const DRINK_PACE := 0.75
# A key pressed in the middle of a blow, a roll or another drink waits this long for its turn.
const MEMORY := 0.6
const DRINK_HEALS := 3
const OIL_TIME := 60.0
# The sword goes to the back when nothing has threatened for this long.
const ARMED_TIME := 5.0
const DANGER := 11.0
const STRIDE := 2.1
const IN_HAND := Transform3D(Vector3(0, 1, 0), Vector3(0, 0, 1), Vector3(1, 0, 0), Vector3(-0.03, 0.09, 0))

var health := 5
var flasks := 2
var facing := Vector3.FORWARD
var dodge := 0.0
var dodge_cooldown := 0.0
# Time since the feet left the ground, and what is left of the last press of the jump.
var aloft := 0.0
var leap := 0.0
var mercy := 0.0
var stagger := 0.0
var drink := 0.0
# The item being used, and the one that waits.
var dose := ""
var wish := ""
var wish_time := 0.0
var oil := 0.0
var armed := 0.0
# The blow being given, as one of COMBO, and the second of its clip.
var swing := {}
var swing_time := 0.0
var struck := false
var queued := false
var combo := -1
var since_swing := 1.0
var walked := 0.0
# Slashes ready, blows towards the next one, whether the button waits for its turn and how long it has been charging.
var beams := MAX_BEAMS
var blows := 0
var aiming := false
var charge := 0.0
# Seconds that the blade still shines after the tree has woken it.
var gleam := 0.0

var sword := preload("res://blade.gd").new()
var sheathed := MeshInstance3D.new()

@onready var model: Puppet = $Model
@onready var camera_rig: Node3D = $CameraRig
@onready var fishing: Node3D = $Fishing


func _ready() -> void:
	health = Game.max_health()
	flasks = Game.max_flasks()
	UI.player = self
	sheathed.mesh = sword.mesh
	model.hold(sword, "hand_r", IN_HAND)
	model.hold(sheathed, "spine_03", on_back())
	$Trail.sword = sword
	if Game.rested:
		position = Game.BED_PLACE if Game.at_inn else Game.REST_PLACE
		facing = Vector3.BACK if Game.at_inn else Vector3(-0.6, 0, -1).normalized()
	model.face(facing)
	if Game.lost_light > 0:
		var orb: Node3D = preload("res://light_orb.tscn").instantiate()
		orb.amount = Game.lost_light
		orb.lost = true
		get_parent().add_child.call_deferred(orb)
		orb.position = Game.lost_place


# The button may be let go behind a menu, and nothing must be thrown on coming back.
func _notification(what: int) -> void:
	if what == NOTIFICATION_PAUSED and is_node_ready():
		_drop_charge()


func on_back() -> Transform3D:
	var bone: Transform3D = model.skeleton.get_bone_global_rest(model.skeleton.find_bone("spine_03"))
	# Hilt over the right shoulder, blade down across the back.
	var blade := Vector3(0.45, -0.88, 0.0).normalized()
	return bone.affine_inverse() * Transform3D(Basis(blade.cross(Vector3.BACK), blade, Vector3.BACK), Vector3(-0.17, 1.62, -0.13))


func _physics_process(delta: float) -> void:
	velocity += get_gravity() * WEIGHT * delta
	if not is_on_floor():
		aloft += delta
	else:
		if aloft > 0.3:
			_land()
		aloft = 0.0
	if health <= 0:
		_slide(Vector3.ZERO, delta)
		return
	var input := Input.get_vector("move_left", "move_right", "move_forward", "move_back")
	var direction := Vector3(input.x, 0, input.y).rotated(Vector3.UP, camera_rig.rotation.y)
	dodge -= delta
	dodge_cooldown -= delta
	leap -= delta
	mercy -= delta
	stagger -= delta
	armed -= delta
	since_swing += delta
	wish_time -= delta
	for item: String in Game.QUICK:
		if Input.is_action_just_pressed(Game.QUICK[item]):
			wish = item
			wish_time = MEMORY
	if oil > 0.0:
		oil -= delta
		if oil <= 0.0:
			UI.toast("El aceite de la espada se ha consumido")
	if fishing.state:
		_slide(Vector3.ZERO, delta)
		_animate(delta)
		return
	if get_tree().get_nodes_in_group("enemies").any(func(e): return e.global_position.distance_to(global_position) < DANGER):
		armed = maxf(armed, 1.0)

	if Input.is_action_just_pressed("jump"):
		leap = JUMP_GRACE
	if Input.is_action_just_pressed("slash") and Game.has_slash:
		aiming = beams > 0
		if not aiming:
			UI.toast("La espada no tiene luz. Acierta tres golpes.")
	elif charge == 0.0 and not Input.is_action_pressed("slash"):
		aiming = false
	if dodge <= 0.0 and stagger <= 0.0:
		if leap > 0.0 and aloft < JUMP_GRACE:
			_jump(direction)
		elif Input.is_action_just_pressed("dodge") and dodge_cooldown <= 0.0 and aloft < JUMP_GRACE:
			_roll(direction)
		elif charge > 0.0 or aiming and swing.is_empty() and drink <= 0.0 and aloft < JUMP_GRACE:
			_charge(delta)
		elif not swing.is_empty():
			_swing(direction, delta)
		elif drink > 0.0:
			_drink(direction, delta)
		elif wish_time > 0.0:
			wish_time = 0.0
			use(wish)
		elif Input.is_action_pressed("attack"):
			attack(direction)
		elif direction != Vector3.ZERO:
			facing = direction.normalized()

	var motion := direction * SPEED
	if dodge > 0.0:
		motion = facing * DODGE_SPEED
	elif stagger > 0.0:
		motion = Vector3.ZERO
	elif not swing.is_empty():
		motion = facing * swing.lunge if not struck and not _touching() else Vector3.ZERO
	elif charge > 0.0:
		motion *= CHARGE_PACE
	elif drink > 0.0:
		motion *= DRINK_PACE
	_slide(motion, delta)
	_animate(delta)


func _slide(motion: Vector3, delta: float) -> void:
	var grip := ACCELERATION * 3.0 if dodge > 0.0 else ACCELERATION if aloft < JUMP_GRACE else AIR_ACCELERATION
	var flat := Vector3(velocity.x, 0, velocity.z).move_toward(motion, grip * delta)
	velocity.x = flat.x
	velocity.z = flat.z
	move_and_slide()


# --- attack

func attack(direction := Vector3.ZERO) -> void:
	combo = (combo + 1) % COMBO.size() if since_swing < COMBO_WINDOW else 0
	swing = COMBO[combo]
	swing_time = swing.from
	struck = false
	queued = false
	armed = ARMED_TIME
	drink = 0.0
	if direction != Vector3.ZERO:
		facing = direction.normalized()
	_aim()
	model.act(swing.clip, swing.speed, swing.from)
	Sound.play("heavy" if swing.extra else "swing")


func _swing(direction: Vector3, delta: float) -> void:
	swing_time += delta * swing.speed
	if Input.is_action_just_pressed("attack"):
		queued = true
	if not struck and swing_time >= swing.hit:
		struck = true
		if swing.has("beam"):
			_launch()
		else:
			_strike()
	elif swing_time >= swing.end:
		var recovery: String = swing.recovery
		swing = {}
		since_swing = 0.0
		if wish_time <= 0.0 and (queued or Input.is_action_pressed("attack")):
			attack(direction)
		elif direction == Vector3.ZERO and recovery:
			model.act(recovery, 1.4)


# Turns to the enemy in front that needs the smallest turn.
func _aim() -> void:
	var best := 0.35
	for enemy in get_tree().get_nodes_in_group("enemies"):
		var offset := _flat(enemy.global_position - global_position)
		if offset.length() - enemy.BODY_RADIUS < AIM_REACH and facing.dot(offset.normalized()) > best:
			best = facing.dot(offset.normalized())
			facing = offset.normalized()


func _strike() -> void:
	var landed := false
	for enemy in get_tree().get_nodes_in_group("enemies"):
		var offset := _flat(enemy.global_position - global_position)
		if offset.length() - enemy.BODY_RADIUS > ATTACK_REACH + swing.reach or facing.dot(offset.normalized()) < 0.2:
			continue
		landed = true
		var way := offset.normalized()
		Game.sparks(enemy.global_position - way * enemy.BODY_RADIUS + Vector3.UP * 1.2, Color("ffd9a0"), 26 if swing.extra else 16, 8.0)
		enemy.take_damage(Game.damage() + swing.extra + int(oil > 0.0), way * (1.7 if swing.extra else 1.0))
	if not landed:
		get_tree().call_group("thick_roots", "resist", self)
	else:
		_earn()
		Sound.play("cut", global_position)
		Sound.play("wood", global_position, 0.8 if swing.extra else 1.0)
		camera_rig.shake(0.3 if swing.extra else 0.14)
		Game.hit_stop(0.11 if swing.extra else 0.06)


# --- the slash of light

# Three blows that land bring one back.
func _earn() -> void:
	if not Game.has_slash or beams >= MAX_BEAMS:
		return
	blows += 1
	if blows >= BLOWS_PER_BEAM:
		blows = 0
		beams += 1
		Sound.play("light", global_position)


func _charge(delta: float) -> void:
	facing = Vector3.FORWARD.rotated(Vector3.UP, camera_rig.rotation.y)
	armed = ARMED_TIME
	if Input.is_action_pressed("slash"):
		if charge < CHARGE_TIME and charge + delta >= CHARGE_TIME:
			Sound.play("light", global_position, 0.7)
		charge += delta
		return
	var ready := charge >= CHARGE_TIME
	_drop_charge()
	if ready:
		swing = SLASH
		swing_time = swing.from
		struck = false
		queued = false
		combo = -1
		model.act(swing.clip, swing.speed, swing.from)
		Sound.play("heavy")


func _drop_charge() -> void:
	charge = 0.0
	aiming = false
	sword.ignite(0.0)


func _launch() -> void:
	beams -= 1
	var slash: Node3D = preload("res://light_slash.tscn").instantiate()
	slash.way = facing
	slash.damage = Game.damage() + SLASH_DAMAGE
	slash.position = global_position
	get_parent().add_child(slash)
	camera_rig.shake(0.2)


# The tree gives the slash: the sword comes to the hand, shining.
func wake_blade() -> void:
	beams = MAX_BEAMS
	armed = ARMED_TIME
	gleam = GLEAM_TIME


func _touching() -> bool:
	return get_tree().get_nodes_in_group("enemies").any(func(e): return _flat(e.global_position - global_position).length() < e.BODY_RADIUS + 0.75)


# Turns to the water with free hands; from here on fishing.gd leads.
func begin_fishing(way: Vector3) -> void:
	facing = way
	armed = 0.0
	swing = {}
	drink = 0.0
	_drop_charge()


# --- jump, roll, flask and wounds

func _jump(direction: Vector3) -> void:
	if direction != Vector3.ZERO:
		facing = direction.normalized()
	_raise(3, 0.4)
	velocity.y = JUMP_SPEED
	leap = 0.0
	aloft = JUMP_GRACE
	swing = {}
	_drop_charge()
	model.act("jump", 1.6)
	Sound.play("swing", global_position, 0.7)


func _land() -> void:
	Sound.play("step_" + _ground())
	_raise(4, 0.5)
	if swing.is_empty() and dodge <= 0.0 and stagger <= 0.0 and health > 0:
		model.act("jump_end", 1.4)

func _roll(direction: Vector3) -> void:
	if direction != Vector3.ZERO:
		facing = direction.normalized()
	dodge = DODGE_TIME
	dodge_cooldown = DODGE_COOLDOWN
	swing = {}
	_drop_charge()
	drink = 0.0
	model.face(facing)
	model.act("roll", 0.95 / DODGE_TIME, 0.08)
	Sound.play("roll")
	_raise(5, 0.6)


# The flask or something from the bag. It takes a moment without stopping the legs, and a blow or a roll interrupts it.
func use(item: String) -> void:
	if health <= 0:
		return
	if item == "flask" and flasks <= 0:
		UI.toast("No te quedan tragos. Descansa junto a Alba.")
	elif item != "flask" and not Game.items.has(item):
		UI.toast("No llevas «%s»" % Game.ITEMS[item].title)
	elif _heals(item) and health >= Game.max_health():
		UI.toast("No tienes heridas que curar")
	else:
		dose = item
		swing = {}
		queued = false
		drink = DRINK_TIME
		Sound.play("drink")


func _heals(item: String) -> int:
	return DRINK_HEALS if item == "flask" else Game.ITEMS[item].get("heals", 0)


# The healing comes at the end: a blow before that wastes the moment but not the flask.
func _drink(direction: Vector3, delta: float) -> void:
	drink -= delta
	if direction != Vector3.ZERO:
		facing = direction.normalized()
	if Input.is_action_just_pressed("attack"):
		queued = true
	if drink > 0.0:
		return
	if dose == "flask":
		flasks -= 1
	elif Game.spend_item(dose):
		Game.light += Game.ITEMS[dose].get("light", 0)
		if dose == "oil":
			oil = OIL_TIME
			armed = ARMED_TIME
	else:
		return
	health = mini(health + _heals(dose), Game.max_health())
	Sound.play("heal")
	Game.sparks(global_position + Vector3.UP, Color("ffc860"), 24, 3.0)
	if queued:
		attack(direction)


func take_damage(amount: int, from := Vector3.INF) -> void:
	if health <= 0 or dodge > 0.0 or mercy > 0.0:
		return
	health -= amount
	fishing.stop()
	mercy = MERCY_TIME
	stagger = STAGGER_TIME
	swing = {}
	_drop_charge()
	drink = 0.0
	armed = ARMED_TIME
	if from != Vector3.INF:
		var push := _flat(global_position - from).normalized()
		velocity += push * 7.0
	UI.hurt()
	model.speak("aaah")
	Sound.play("hurt")
	camera_rig.shake(0.45)
	Game.hit_stop(0.08)
	if health <= 0:
		model.act("death", 1.2)
		UI.fallen(Game.fall.bind(global_position))
	else:
		model.act("hit_head" if combo % 2 else "hit")


func _animate(delta: float) -> void:
	model.face(facing, delta)
	model.feel("stern" if armed > 0.0 else "")
	sword.visible = armed > 0.0
	sheathed.visible = not sword.visible
	# Dim until it is ready, so that one sees when to let go.
	gleam = maxf(0.0, gleam - delta)
	sword.ignite(1.0 if charge >= CHARGE_TIME or swing.has("beam") and not struck else maxf(0.3 * charge / CHARGE_TIME, minf(gleam, 1.0)))
	$Trail.cutting = not swing.is_empty() and swing_time < swing.hit + 0.16
	model.glow(Color(1, 0.3, 0.25, 0.55 * clampf(stagger / STAGGER_TIME, 0.0, 1.0)))
	if drink > 0.0:
		# Only what heals goes to the mouth.
		model.use(load("res://props/meshes/item_%s.res" % dose), delta, _heals(dose) > 0)
	else:
		model.use(null, delta)
	if dodge > 0.0 or stagger > 0.0 or not swing.is_empty():
		return
	if aloft >= JUMP_GRACE:
		if model.animation.assigned_animation != "jump" or not model.animation.is_playing():
			model.loop("air")
		return
	var pace := Vector2(velocity.x, velocity.z).length()
	if pace > 0.4:
		var running := pace > 3.4
		# Backwards when one walks away from where one looks.
		var ahead := -1.0 if charge > 0.0 and velocity.dot(facing) < -0.4 else 1.0
		model.loop("sprint" if running else "walk", ahead * pace / (6.4 if running else 1.6))
		walked += pace * delta
		if walked > STRIDE * (1.0 if running else 0.4) and is_on_floor():
			walked = 0.0
			Sound.play("step_" + _ground())
			if running:
				_raise(2, 0.3)
	elif not model.animation.is_playing() or not model.animation.assigned_animation.ends_with("_end"):
		model.loop("hold" if fishing.state else "guard" if armed > 0.0 else "idle", 1.0, 0.25)


func in_water() -> bool:
	return global_position.y < water() and global_position.y > Game.UNDERGROUND


# The surface of the water where the player is, if there is any.
func water() -> float:
	var here := Vector2(global_position.x, global_position.z)
	if here.distance_to(Game.POOL) < Game.POOL_RADIUS:
		return Game.POOL_WATER
	return Game.WATER if here.distance_to(Game.LAKE) < Game.LAKE_RADIUS else -INF


# Dust under the feet, or drops in the lake; the boards of the inn are clean.
func _raise(amount: int, size: float) -> void:
	if in_water():
		Game.sparks(Vector3(global_position.x, water(), global_position.z), Color(0.4, 0.5, 0.55), amount * 8, 3.5, 0.3)
	elif is_on_floor() and _ground() != "wood":
		Game.puff(global_position - facing * 0.2, Game.EARTH if _ground() == "earth" else Game.STONE, amount, size)


# What is under the feet: boards in the tavern, earth on the terrain and stone on anything built.
func _ground() -> String:
	if global_position.y < Game.UNDERGROUND:
		return "wood"
	var floor_hit := get_last_slide_collision()
	return "stone" if floor_hit and not floor_hit.get_collider() is Terrain3D else "earth"


func _flat(vector: Vector3) -> Vector3:
	return Vector3(vector.x, 0, vector.z)
