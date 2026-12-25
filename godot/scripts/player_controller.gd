extends CharacterBody3D

@export var speed := 5.8
@export var sprint_speed := 8.2
@export var ball_path: NodePath

const NORMAL_TOUCH_GAP := 0.78
const SPRINT_TOUCH_GAP := 1.18
const MAX_CONTROL_DISTANCE := 1.72
const NORMAL_KICK_DURATION := 0.42
const POWER_KICK_DURATION := 0.58

var ball: RigidBody3D
var kick_cooldown := 0.0
var touch_cooldown := 0.0
var facing := Vector3(0.0, 0.0, -1.0)

var skeleton: Skeleton3D
var base_bone_rotations: Dictionary = {}
var left_hip_bones: Array[int] = []
var right_hip_bones: Array[int] = []
var left_knee_bones: Array[int] = []
var right_knee_bones: Array[int] = []
var left_arm_bones: Array[int] = []
var right_arm_bones: Array[int] = []
var left_elbow_bones: Array[int] = []
var right_elbow_bones: Array[int] = []
var spine_bones: Array[int] = []
var kick_bones: Array[int] = []
var kick_knee_bones: Array[int] = []

var gait_time := 0.0
var kick_time := -1.0
var kick_duration := NORMAL_KICK_DURATION
var kick_is_power := false

func _ready() -> void:
	ball = get_node_or_null(ball_path) as RigidBody3D
	rotation = Vector3(0.0, rotation.y, 0.0)
	var visual := get_node_or_null("Visual") as Node3D
	if visual != null:
		visual.rotation = Vector3.ZERO
	_cache_skeleton()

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
		rotation.y = atan2(facing.x, facing.z)

	# O corpo físico só pode inclinar/rotacionar no eixo vertical.
	rotation.x = 0.0
	rotation.z = 0.0

	move_and_slide()
	_handle_ball_touch(moving, running)
	_apply_procedural_pose(delta, moving, running)

	if Input.is_action_just_pressed("kick"):
		_kick(14.0, false)
	if Input.is_action_just_pressed("power_kick"):
		_kick(24.0, true)

func _cache_skeleton() -> void:
	var visual := get_node_or_null("Visual") as Node3D
	if visual == null:
		return
	skeleton = _find_skeleton(visual)
	if skeleton == null:
		push_warning("SUA MARCA FC: Skeleton3D não encontrado no modelo do jogador.")
		return

	for bone_index in range(skeleton.get_bone_count()):
		var bone_name := skeleton.get_bone_name(bone_index).to_lower().replace(" ", "")
		if _is_center_or_root_bone(bone_name):
			continue
		var side := _bone_side(bone_name)

		if _has_any(bone_name, ["upleg", "thigh", "hip"]) and not _has_any(bone_name, ["hipbone", "hips"]):
			_add_bone(left_hip_bones if side == "left" else right_hip_bones, bone_index, side)
		elif _has_any(bone_name, ["leg", "calf", "shin", "knee"]) and not _has_any(bone_name, ["upleg", "thigh"]):
			_add_bone(left_knee_bones if side == "left" else right_knee_bones, bone_index, side)
		elif _has_any(bone_name, ["upperarm", "shoulder", "arm"]) and not _has_any(bone_name, ["forearm", "lowerarm", "hand"]):
			_add_bone(left_arm_bones if side == "left" else right_arm_bones, bone_index, side)
		elif _has_any(bone_name, ["forearm", "lowerarm", "elbow"]):
			_add_bone(left_elbow_bones if side == "left" else right_elbow_bones, bone_index, side)
		elif _has_any(bone_name, ["spine", "chest", "torso", "neck"]):
			spine_bones.append(bone_index)

		if side == "right" and _has_any(bone_name, ["upleg", "thigh", "hip"]):
			kick_bones.append(bone_index)
		if side == "right" and _has_any(bone_name, ["leg", "calf", "shin", "knee"]) and not _has_any(bone_name, ["upleg", "thigh"]):
			kick_knee_bones.append(bone_index)


	# Fallback para modelos cujos ossos não tenham nomes Left/Right.
	if left_hip_bones.is_empty() and right_hip_bones.is_empty():
		for i in range(skeleton.get_bone_count()):
			var n := skeleton.get_bone_name(i).to_lower()
			if not _is_center_or_root_bone(n) and _has_any(n, ["upleg", "thigh"]):
				if left_hip_bones.is_empty():
					left_hip_bones.append(i)
				else:
					right_hip_bones.append(i)
	if kick_bones.is_empty():
		kick_bones = right_hip_bones.duplicate()
	if kick_knee_bones.is_empty():
		kick_knee_bones = right_knee_bones.duplicate()

	# Evita que o movimento de chute aplique rotação também no tronco.
	for bone_index in spine_bones:
		kick_bones.erase(bone_index)
	_filter_center_bones(spine_bones)
	_filter_center_bones(left_hip_bones)
	_filter_center_bones(right_hip_bones)
	_filter_center_bones(kick_bones)

	# Guarda a pose original de cada osso.
	base_bone_rotations.clear()
	for bone_index in range(skeleton.get_bone_count()):
		base_bone_rotations[bone_index] = skeleton.get_bone_pose_rotation(bone_index)

	print("SUA MARCA FC | Rig: left_hip=", left_hip_bones, " right_hip=", right_hip_bones, " left_knee=", left_knee_bones, " right_knee=", right_knee_bones)

func _add_bone(target: Array[int], bone_index: int, side: String) -> void:
	if (side == "left" or side == "right") and not _is_center_or_root_bone(skeleton.get_bone_name(bone_index).to_lower()):
		target.append(bone_index)

func _is_center_or_root_bone(bone_name: String) -> bool:
	var normalized := bone_name.to_lower().replace(".", "_").replace(":", "_").replace("/", "_").replace("-", "_")
	var parts := normalized.split("_", false)
	for part in parts:
		if part == "pelvis" or part == "hips" or part == "root":
			return true
	return normalized == "pelvis" or normalized == "hips" or normalized == "root"

func _filter_center_bones(indices: Array[int]) -> void:
	for i in range(indices.size() - 1, -1, -1):
		if _is_center_or_root_bone(skeleton.get_bone_name(indices[i]).to_lower()):
			indices.remove_at(i)

func _bone_side(bone_name: String) -> String:
	# Reconhece "left/right" como prefixo/sufixo e marcadores laterais
	# delimitados; não confunde nomes como leg, shoulder ou root.
	var left_side := (
		bone_name.begins_with("left") or bone_name.ends_with("left")
		or bone_name.contains("_left") or bone_name.contains(".left")
		or bone_name.contains(":left") or bone_name.contains("/left")
		or bone_name.begins_with("l_") or bone_name.begins_with("l.")
		or bone_name.ends_with("_l") or bone_name.ends_with(".l")
		or bone_name.contains(":l_") or bone_name.contains(":l.")
	)
	var right_side := (
		bone_name.begins_with("right") or bone_name.ends_with("right")
		or bone_name.contains("_right") or bone_name.contains(".right")
		or bone_name.contains(":right") or bone_name.contains("/right")
		or bone_name.begins_with("r_") or bone_name.begins_with("r.")
		or bone_name.ends_with("_r") or bone_name.ends_with(".r")
		or bone_name.contains(":r_") or bone_name.contains(":r.")
	)
	if left_side:
		return "left"
	if right_side:
		return "right"
	return ""

func _has_any(value: String, fragments: Array) -> bool:
	for fragment in fragments:
		if value.contains(String(fragment)):
			return true
	return false

func _find_skeleton(node: Node) -> Skeleton3D:
	if node is Skeleton3D:
		return node as Skeleton3D
	for child in node.get_children():
		var found := _find_skeleton(child)
		if found != null:
			return found
	return null

func _apply_procedural_pose(delta: float, moving: bool, running: bool) -> void:
	if skeleton == null:
		return

	_restore_procedural_bones()

	var horizontal_speed := Vector2(velocity.x, velocity.z).length()
	var moving_blend := clampf(horizontal_speed / maxf(speed, 0.01), 0.0, 1.0)
	if moving:
		gait_time += delta * (9.0 if running else 6.6)
	else:
		gait_time += delta * 1.8


	var breath := sin(gait_time * 0.55) * 0.025
	_rotate_bones(spine_bones, Vector3.FORWARD, breath)

	var stride := sin(gait_time) * (0.62 if running else 0.42) * moving_blend
	var knee_bend := maxf(0.0, sin(gait_time + PI * 0.5)) * (0.72 if running else 0.42) * moving_blend
	_rotate_bones(left_arm_bones, Vector3.FORWARD, 0.95 + stride * 0.65)
	_rotate_bones(right_arm_bones, Vector3.FORWARD, -0.95 - stride * 0.65)
	_rotate_bones(left_elbow_bones, Vector3.RIGHT, -0.35 - 0.35 * moving_blend)
	_rotate_bones(right_elbow_bones, Vector3.RIGHT, -0.35 - 0.35 * moving_blend)

	if moving:
		_rotate_bones(left_hip_bones, Vector3.RIGHT, stride)
		_rotate_bones(right_hip_bones, Vector3.RIGHT, -stride)
		_rotate_bones(left_knee_bones, Vector3.RIGHT, knee_bend)
		_rotate_bones(right_knee_bones, Vector3.RIGHT, maxf(0.0, -sin(gait_time + PI * 0.5)) * (0.72 if running else 0.42) * moving_blend)

	if kick_time >= 0.0:
		kick_time += delta
		var phase := clampf(kick_time / kick_duration, 0.0, 1.0)
		var swing := sin(phase * PI)
		var extension := sin(clampf((phase - 0.28) / 0.72, 0.0, 1.0) * PI)
		var kick_strength := 1.15 if kick_is_power else 0.88
		# Mesmo sinal do joelho direito durante a corrida.
		var running_knee_sign := 1.0
		_rotate_bones(kick_bones, Vector3.RIGHT, -kick_strength * swing)
		_rotate_bones(kick_knee_bones, Vector3.RIGHT, running_knee_sign * (1.0 if kick_is_power else 0.72) * extension)
		_rotate_bones(left_arm_bones, Vector3.RIGHT, 0.35 * swing)
		if phase >= 1.0:
			kick_time = -1.0

func _restore_procedural_bones() -> void:
	if skeleton == null or base_bone_rotations.is_empty():
		return
	var controlled_bones: Dictionary = {}
	for group in [spine_bones, left_hip_bones, right_hip_bones, left_knee_bones, right_knee_bones, left_arm_bones, right_arm_bones, left_elbow_bones, right_elbow_bones, kick_bones, kick_knee_bones]:
		for bone_index in group:
			controlled_bones[bone_index] = true
	for bone_index in controlled_bones:
		if base_bone_rotations.has(bone_index):
			skeleton.set_bone_pose_rotation(bone_index, base_bone_rotations[bone_index])

func _rotate_bones(indices: Array[int], axis: Vector3, angle: float) -> void:
	if skeleton == null or is_zero_approx(angle):
		return
	var rotation_delta := Quaternion(axis.normalized(), angle)
	for bone_index in indices:
		var base_rot: Quaternion = base_bone_rotations.get(bone_index, Quaternion.IDENTITY)
		skeleton.set_bone_pose_rotation(bone_index, base_rot * rotation_delta)

func _handle_ball_touch(moving: bool, running: bool) -> void:
	if ball == null or touch_cooldown > 0.0:
		return

	var offset := ball.global_position - global_position
	var flat_offset := Vector2(offset.x, offset.z)
	var forward_2d := Vector2(facing.x, facing.z).normalized()
	var distance := flat_offset.length()
	var ahead := flat_offset.dot(forward_2d)
	if distance > MAX_CONTROL_DISTANCE or ahead < 0.05:
		return

	var player_velocity := Vector3(velocity.x, 0.0, velocity.z)
	var player_speed := player_velocity.length()
	var target_gap := 0.95 if running else 0.68
	var target_position := global_position + facing.normalized() * target_gap
	var target_offset := target_position - ball.global_position
	target_offset.y = 0.0

	# Corrige gradualmente a velocidade para manter a bola à frente do pé,
	# inclusive quando o jogador conduz em baixa velocidade ou está quase parado.
	var desired_velocity := player_velocity + target_offset * 3.2
	var max_control_speed := sprint_speed + 1.5
	if desired_velocity.length() > max_control_speed:
		desired_velocity = desired_velocity.normalized() * max_control_speed

	ball.sleeping = false
	var current_velocity := ball.linear_velocity
	var corrected_velocity := Vector3(desired_velocity.x, current_velocity.y, desired_velocity.z)
	ball.linear_velocity = current_velocity.lerp(corrected_velocity, 0.22)
	touch_cooldown = 0.05

func _kick(power: float, is_power: bool) -> void:
	if kick_cooldown > 0.0 or ball == null:
		return

	var offset := ball.global_position - global_position
	var flat_offset := Vector2(offset.x, offset.z)
	var forward_2d := Vector2(facing.x, facing.z)
	if flat_offset.length() > 1.85 or flat_offset.dot(forward_2d) < -0.25:
		return

	kick_cooldown = 0.52 if is_power else 0.38
	kick_duration = POWER_KICK_DURATION if is_power else NORMAL_KICK_DURATION
	kick_time = 0.0
	kick_is_power = is_power
	ball.sleeping = false
	var aim := (facing + Vector3.UP * (0.10 if not is_power else 0.18)).normalized()
	ball.linear_velocity = aim * power
