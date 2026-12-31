extends Node3D
# The slash of light: runs over the ground, hurts each enemy once and ends on the first solid thing.

const SPEED := 24.0
const REACH := 15.0
# To each side of its way.
const HALF_WIDTH := 0.9
# Over the ground: under the chest of everyone and over low plants.
const HEIGHT := 0.75
# What it can climb or go down, in metres for each metre.
const SLOPE := 1.2
const FADE := 0.14

var way := Vector3.FORWARD
var damage := 1
var gone := 0.0
var struck := []
var ending := false


func _ready() -> void:
	$Blade.look_at(global_position + way)
	$Blade.rotate_object_local(Vector3.BACK, 0.22)
	$Blade.position.y = HEIGHT
	$Light.position.y = HEIGHT


func _physics_process(delta: float) -> void:
	if ending:
		return
	var step := minf(SPEED * delta, REACH - gone)
	var next := global_position + way * step
	var ground := _hit(next + Vector3.UP * HEIGHT, next + Vector3.DOWN * (step * SLOPE + 0.2))
	if ground:
		next.y = ground.position.y
	var wall := _hit(global_position + Vector3.UP * HEIGHT, next + Vector3.UP * HEIGHT)
	if wall and wall.collider.has_method("cut"):
		wall.collider.cut()
		wall = {}
	if next.y - global_position.y > step * SLOPE or wall:
		_end()
		return
	global_position = next
	gone += step
	for enemy in get_tree().get_nodes_in_group("enemies"):
		var offset: Vector3 = enemy.global_position - global_position
		if enemy not in struck and absf(offset.y) < 2.0 and Vector2(offset.x, offset.z).length() < enemy.BODY_RADIUS + HALF_WIDTH:
			struck.append(enemy)
			Game.sparks(enemy.global_position - way * enemy.BODY_RADIUS + Vector3.UP * 1.1, Color("ffe2b0"), 10, 6.0, 0.5)
			Sound.play("cut", enemy.global_position, 0.85)
			Game.hit_stop(0.07)
			enemy.take_damage(damage, way * 1.7)
	if gone >= REACH:
		_end()


# What is solid between two points; people and creatures are not.
func _hit(from: Vector3, to: Vector3) -> Dictionary:
	var ray := PhysicsRayQueryParameters3D.create(from, to, 1)
	var bodies := get_tree().get_nodes_in_group("enemies") + get_tree().get_nodes_in_group("talkers") + get_tree().get_nodes_in_group("player")
	ray.exclude = bodies.filter(func(b: Node) -> bool: return b is CollisionObject3D).map(func(b: CollisionObject3D) -> RID: return b.get_rid())
	return get_world_3d().direct_space_state.intersect_ray(ray)


func _end() -> void:
	ending = true
	var tween := create_tween().set_parallel()
	tween.tween_property($Blade, "transparency", 1.0, FADE)
	tween.tween_property($Light, "light_energy", 0.0, FADE)
	tween.chain().tween_callback(queue_free)
