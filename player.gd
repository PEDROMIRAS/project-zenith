extends CharacterBody3D

const SPEED := 5.0


func _physics_process(delta: float) -> void:
	var input := Input.get_vector("move_left", "move_right", "move_forward", "move_back")
	velocity.x = input.x * SPEED
	velocity.z = input.y * SPEED
	velocity += get_gravity() * delta
	move_and_slide()
	if input.x != 0.0:
		$Sprite3D.flip_h = input.x < 0.0
