extends CharacterBody3D

@export var speed := 6.2
@export var sprint_speed := 9.2
@export var ball_path: NodePath
var ball: RigidBody3D
var visual: Node3D
var kick_cooldown := 0.0
var dribble_timer := 0.0
var skeleton: Skeleton3D
var gait_time := 0.0
var bone_ids := {}

const ARM_REST_ANGLE := 1.12
const MOCAP_RETARGETER_SCRIPT = preload("res://scripts/mocap_retargeter.gd")

func _ready() -> void:
	ball = get_node_or_null(ball_path) as RigidBody3D
	visual = get_node_or_null("Visual")
	if visual:
		skeleton = _find_skeleton(visual)
		if skeleton:
			_cache_bones()
			_apply_idle_pose()
		call_deferred("_load_mocap_later")

func _physics_process(delta: float) -> void:
	kick_cooldown = maxf(0.0, kick_cooldown - delta)
	dribble_timer = maxf(0.0, dribble_timer - delta)
	var stick := Input.get_vector("move_left", "move_right", "move_forward", "move_back", 0.16)
	var direction := Vector3(stick.x, 0.0, stick.y)
	var moving := direction.length() > 0.08
	var running := Input.get_action_strength("sprint") > 0.1 or Input.is_key_pressed(KEY_SHIFT)
	var desired := direction * (sprint_speed if running else speed)
	var acceleration := 27.0 if moving else 23.0
	velocity.x = move_toward(velocity.x, desired.x, acceleration * delta)
	velocity.z = move_toward(velocity.z, desired.z, acceleration * delta)
	if not is_on_floor():
		velocity.y -= 22.0 * delta
	else:
		velocity.y = 0.0
	if moving:
		look_at(global_position + direction, Vector3.UP)
	move_and_slide()
	_handle_ball_control(direction, moving)
	if Input.is_action_just_pressed("kick"):
		_kick(13.0)
	if Input.is_action_just_pressed("power_kick"):
		_kick(24.0)
	_update_animation(delta, moving, running)

func _handle_ball_control(direction: Vector3, moving: bool) -> void:
	if ball == null or not moving or dribble_timer > 0.0:
		return
	var offset := ball.global_position - global_position
	var flat_offset := Vector2(offset.x, offset.z)
	var flat_direction := Vector2(direction.x, direction.z).normalized()
	var distance := flat_offset.length()
	if distance > 2.15 or flat_offset.dot(flat_direction) < -0.45:
		return
	# Encosta na bola com o pé: impulso curto, sem prender a bola ao corpo.
	if distance > 0.88:
		var target := global_position + direction.normalized() * 1.12
		var to_target := Vector3(target.x - ball.global_position.x, 0.0, target.z - ball.global_position.z)
		if to_target.length() > 0.18:
			var touch := to_target.normalized() * clampf(to_target.length() * 2.15, 1.0, 3.8)
			ball.sleeping = false
			ball.apply_central_impulse(touch)
			ball.linear_velocity = ball.linear_velocity.limit_length(9.0)
	dribble_timer = 0.16

func _kick(power: float) -> void:
	if kick_cooldown > 0.0 or ball == null:
		return
	var offset := ball.global_position - global_position
	var forward := -global_transform.basis.z
	var flat_offset := Vector2(offset.x, offset.z)
	var flat_forward := Vector2(forward.x, forward.z)
	if flat_offset.length() > 3.0 or flat_offset.dot(flat_forward) < -0.9:
		return
	kick_cooldown = 0.34
	ball.sleeping = false
	var aim := (forward + Vector3.UP * (0.12 if power < 18.0 else 0.2)).normalized()
	ball.apply_central_impulse(aim * power)
	ball.linear_velocity = ball.linear_velocity.limit_length(25.0)

func _update_animation(delta: float, moving: bool, running: bool) -> void:
	if skeleton == null:
		return
	gait_time += delta * (11.0 if running else 7.0)
	_procedural_pose(moving, running)

func _procedural_pose(moving: bool, running: bool) -> void:
	var amount := 0.72 if running else 0.5
	var swing := sin(gait_time) * amount if moving else 0.0
	var knee_left := maxf(0.0, -swing) * 0.72
	var knee_right := maxf(0.0, swing) * 0.72
	# Este modelo usa nomes thigh_l/calf_l e upperarm_l, não nomes Mixamo.
	_set_bone_rotation("thigh_l", Quaternion(Vector3.RIGHT, swing))
	_set_bone_rotation("thigh_r", Quaternion(Vector3.RIGHT, -swing))
	_set_bone_rotation("calf_l", Quaternion(Vector3.RIGHT, knee_left))
	_set_bone_rotation("calf_r", Quaternion(Vector3.RIGHT, knee_right))
	# Ombros em repouso ficam junto ao tronco; braços balançam ao correr.
	_set_bone_rotation("upperarm_l", Quaternion(Vector3.FORWARD, ARM_REST_ANGLE - swing * 0.38))
	_set_bone_rotation("upperarm_r", Quaternion(Vector3.FORWARD, -ARM_REST_ANGLE + swing * 0.38))
	_set_bone_rotation("lowerarm_l", Quaternion(Vector3.FORWARD, 0.12))
	_set_bone_rotation("lowerarm_r", Quaternion(Vector3.FORWARD, -0.12))

func _apply_idle_pose() -> void:
	_set_bone_rotation("thigh_l", Quaternion.IDENTITY)
	_set_bone_rotation("thigh_r", Quaternion.IDENTITY)
	_set_bone_rotation("calf_l", Quaternion.IDENTITY)
	_set_bone_rotation("calf_r", Quaternion.IDENTITY)
	_set_bone_rotation("upperarm_l", Quaternion(Vector3.FORWARD, ARM_REST_ANGLE))
	_set_bone_rotation("upperarm_r", Quaternion(Vector3.FORWARD, -ARM_REST_ANGLE))
	_set_bone_rotation("lowerarm_l", Quaternion(Vector3.FORWARD, 0.12))
	_set_bone_rotation("lowerarm_r", Quaternion(Vector3.FORWARD, -0.12))

func _cache_bones() -> void:
	bone_ids.clear()
	for i in range(skeleton.get_bone_count()):
		bone_ids[skeleton.get_bone_name(i).to_lower()] = i

func _set_bone_rotation(bone_name: String, rotation: Quaternion) -> void:
	if skeleton == null:
		return
	if bone_ids.has(bone_name):
		skeleton.set_bone_pose_rotation(int(bone_ids[bone_name]), rotation)

func _find_skeleton(node: Node) -> Skeleton3D:
	if node is Skeleton3D:
		return node as Skeleton3D
	for child in node.get_children():
		var found := _find_skeleton(child)
		if found:
			return found
	return null

func _load_mocap_later() -> void:
	# A pose procedural deste atleta usa o esqueleto real do GLB.
	# Não importar clipes FBX incompatíveis nem sobrescrever a pose do modelo.
	await get_tree().process_frame
	if skeleton == null:
		push_warning("SUA MARCA FC: esqueleto do jogador não encontrado.")
		return
	_apply_idle_pose()
