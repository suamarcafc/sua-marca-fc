extends CharacterBody3D

@export var speed := 5.2
@export var sprint_speed := 7.4
@export var ball_path: NodePath
var ball: RigidBody3D
var visual: Node3D
var kick_cooldown := 0.0

func _ready() -> void:
	ball = get_node_or_null(ball_path) as RigidBody3D
	visual = get_node_or_null("Visual")

func _physics_process(delta: float) -> void:
	kick_cooldown = maxf(0.0, kick_cooldown - delta)
	var input := Input.get_vector("move_left", "move_right", "move_forward", "move_back")
	var direction := Vector3(input.x, 0, input.y)
	if direction.length() > 1.0:
		direction = direction.normalized()
	var target_speed := sprint_speed if Input.is_key_pressed(KEY_SHIFT) else speed
	velocity.x = move_toward(velocity.x, direction.x * target_speed, 18.0 * delta)
	velocity.z = move_toward(velocity.z, direction.z * target_speed, 18.0 * delta)
	if not is_on_floor():
		velocity.y -= 20.0 * delta
	else:
		velocity.y = 0.0
	if direction.length() > 0.05:
		look_at(global_position + direction, Vector3.UP)
	move_and_slide()
	if Input.is_action_just_pressed("kick"):
		_kick(8.0)
	if Input.is_action_just_pressed("power_kick"):
		_kick(14.0)

func _kick(power: float) -> void:
	if kick_cooldown > 0.0 or ball == null:
		return
	var offset := ball.global_position - global_position
	if offset.length() > 2.0:
		return
	kick_cooldown = 0.55
	var forward := -global_transform.basis.z
	var impulse_direction := (forward + Vector3.UP * 0.12).normalized()
	ball.apply_central_impulse(impulse_direction * power)
