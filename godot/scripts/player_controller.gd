extends CharacterBody3D

@export var speed := 5.8
@export var sprint_speed := 8.2
@export var ball_path: NodePath

var ball: RigidBody3D
var kick_cooldown := 0.0
var touch_cooldown := 0.0
var facing := Vector3(0.0, 0.0, -1.0)

func _ready() -> void:
	ball = get_node_or_null(ball_path) as RigidBody3D

func _physics_process(delta: float) -> void:
	kick_cooldown = maxf(0.0, kick_cooldown - delta)
	touch_cooldown = maxf(0.0, touch_cooldown - delta)

	var stick := Input.get_vector("move_left", "move_right", "move_forward", "move_back", 0.16)
	var direction := Vector3(stick.x, 0.0, stick.y)
	var moving := direction.length() > 0.08
	var running := Input.get_action_strength("sprint") > 0.1 or Input.is_key_pressed(KEY_SHIFT)
	var top_speed := sprint_speed if running else speed
	var desired := direction.normalized() * top_speed if moving else Vector3.ZERO
	var acceleration := 22.0 if moving else 18.0
	velocity.x = move_toward(velocity.x, desired.x, acceleration * delta)
	velocity.z = move_toward(velocity.z, desired.z, acceleration * delta)

	if not is_on_floor():
		velocity.y -= 22.0 * delta
	else:
		velocity.y = 0.0

	if moving:
		facing = direction.normalized()
		look_at(global_position + facing, Vector3.UP)

	move_and_slide()
	_handle_ball_touch(moving, running)

	if Input.is_action_just_pressed("kick"):
		_kick(12.5)
	if Input.is_action_just_pressed("power_kick"):
		_kick(22.0)

func _handle_ball_touch(moving: bool, running: bool) -> void:
	if ball == null or not moving or touch_cooldown > 0.0:
		return

	var offset := ball.global_position - global_position
	var flat_offset := Vector2(offset.x, offset.z)
	var forward_2d := Vector2(facing.x, facing.z)
	var distance := flat_offset.length()
	if distance > 2.0 or flat_offset.dot(forward_2d) < -0.2:
		return

	var player_speed := Vector2(velocity.x, velocity.z).length()
	var pace := clampf(player_speed / sprint_speed, 0.0, 1.0)
	var preferred_gap := 0.72 + pace * (0.48 if running else 0.22)
	var target := global_position + facing * preferred_gap
	var correction := Vector3(target.x - ball.global_position.x, 0.0, target.z - ball.global_position.z)
	var correction_length := correction.length()

	if correction_length > 0.16:
		ball.sleeping = false
		var touch_strength := clampf(correction_length * (1.8 + pace * 1.2), 0.35, 2.4)
		ball.apply_central_impulse(correction.normalized() * touch_strength)
		ball.linear_velocity = ball.linear_velocity.limit_length(6.8 if running else 4.8)

	touch_cooldown = lerpf(0.19, 0.105, pace)

func _kick(power: float) -> void:
	if kick_cooldown > 0.0 or ball == null:
		return

	var offset := ball.global_position - global_position
	var flat_offset := Vector2(offset.x, offset.z)
	var forward_2d := Vector2(facing.x, facing.z)
	if flat_offset.length() > 2.6 or flat_offset.dot(forward_2d) < -0.75:
		return

	kick_cooldown = 0.38
	ball.sleeping = false
	var aim := (facing + Vector3.UP * (0.10 if power < 18.0 else 0.18)).normalized()
	ball.apply_central_impulse(aim * power)
	ball.linear_velocity = ball.linear_velocity.limit_length(24.0)
