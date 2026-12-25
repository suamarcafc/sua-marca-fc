extends CharacterBody3D

@export var speed := 6.2
@export var sprint_speed := 9.2
@export var ball_path: NodePath
var ball: RigidBody3D
var visual: Node3D
var kick_cooldown := 0.0
var dribble_timer := 0.0
var animation_player: AnimationPlayer
var active_animation := ""
var skeleton: Skeleton3D
var gait_time := 0.0
const MOCAP_RETARGETER_SCRIPT = preload("res://scripts/mocap_retargeter.gd")

func _ready() -> void:
	ball = get_node_or_null(ball_path) as RigidBody3D
	visual = get_node_or_null("Visual")
	if visual:
		animation_player = _find_animation_player(visual)
		skeleton = _find_skeleton(visual)
		if animation_player == null:
			animation_player = AnimationPlayer.new()
			animation_player.name = "MocapAnimationPlayer"
			animation_player.root_node = NodePath("..")
			visual.add_child(animation_player)
		call_deferred("_load_mocap_later")

func _physics_process(delta: float) -> void:
	kick_cooldown = maxf(0.0, kick_cooldown - delta)
	dribble_timer = maxf(0.0, dribble_timer - delta)
	var stick := Input.get_vector("move_left", "move_right", "move_forward", "move_back", 0.16)
	var direction := Vector3(stick.x, 0.0, stick.y)
	var moving := direction.length() > 0.08
	var running := Input.get_action_strength("sprint") > 0.1 or Input.is_key_pressed(KEY_SHIFT)
	var target_speed := sprint_speed if running else speed
	var desired := direction * target_speed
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
	var forward := -global_transform.basis.z
	var distance := Vector2(offset.x, offset.z).length()
	var ahead := Vector2(offset.x, offset.z).dot(Vector2(forward.x, forward.z))
	if distance > 1.75 or ahead < -0.15:
		return
	# Toques curtos: a bola rola à frente, sem íman a puxá-la para a canela.
	var target := global_position + forward * 1.02 + direction.normalized() * 0.22
	var to_target := Vector3(target.x - ball.global_position.x, 0.0, target.z - ball.global_position.z)
	if to_target.length() > 0.28:
		var touch := to_target.normalized() * clampf(to_target.length() * 1.7, 0.8, 2.6)
		ball.apply_central_impulse(touch)
		ball.linear_velocity = ball.linear_velocity.limit_length(7.5)
		dribble_timer = 0.22

func _kick(power: float) -> void:
	if kick_cooldown > 0.0 or ball == null:
		return
	var offset := ball.global_position - global_position
	var forward := -global_transform.basis.z
	var flat_offset := Vector2(offset.x, offset.z)
	var flat_forward := Vector2(forward.x, forward.z)
	if flat_offset.length() > 2.65 or flat_offset.dot(flat_forward) < -0.7:
		return
	kick_cooldown = 0.38
	ball.sleeping = false
	var aim := (forward + Vector3.UP * (0.16 if power < 18.0 else 0.23)).normalized()
	ball.apply_central_impulse(aim * power)
	ball.linear_velocity = ball.linear_velocity.limit_length(25.0)
	if animation_player:
		_play_motion(["power_kick", "side_foot_kick", "penalty_kick", "kick", "shoot", "strike"])

func _update_animation(delta: float, moving: bool, running: bool) -> void:
	var has_animation := animation_player != null and animation_player.is_playing()
	if moving:
		_play_motion(["run", "jog", "walk", "dribble"] if running else ["dribble", "walk", "jog", "run"])
	else:
		_play_motion(["idle", "standing", "breathing"])
	has_animation = animation_player != null and animation_player.is_playing()
	if not has_animation and skeleton != null:
		gait_time += delta * (11.0 if running else 7.0)
		_procedural_pose(moving, running)

func _procedural_pose(moving: bool, running: bool) -> void:
	var swing := sin(gait_time) * (0.72 if running else 0.48) if moving else 0.035 * sin(gait_time * 1.7)
	var arm_swing := swing * 0.72
	_set_bone_rotation(["leftupleg", "leftthigh", "mixamorig:leftupleg"], swing)
	_set_bone_rotation(["rightupleg", "rightthigh", "mixamorig:rightupleg"], -swing)
	_set_bone_rotation(["leftleg", "leftcalf", "mixamorig:leftleg"], maxf(0.0, -swing) * 0.8)
	_set_bone_rotation(["rightleg", "rightcalf", "mixamorig:rightleg"], maxf(0.0, swing) * 0.8)
	_set_bone_rotation(["leftarm", "leftupperarm", "mixamorig:leftarm"], -arm_swing)
	_set_bone_rotation(["rightarm", "rightupperarm", "mixamorig:rightarm"], arm_swing)

func _set_bone_rotation(candidates: Array, angle: float) -> void:
	if skeleton == null:
		return
	for i in range(skeleton.get_bone_count()):
		var bone_name := skeleton.get_bone_name(i).to_lower().replace(" ", "")
		for candidate in candidates:
			if bone_name == candidate or bone_name.ends_with(candidate):
				skeleton.set_bone_pose_rotation(i, Quaternion(Vector3.RIGHT, angle))
				return

func _find_skeleton(node: Node) -> Skeleton3D:
	if node is Skeleton3D:
		return node as Skeleton3D
	for child in node.get_children():
		var found := _find_skeleton(child)
		if found:
			return found
	return null

func _find_animation_player(node: Node) -> AnimationPlayer:
	if node is AnimationPlayer:
		return node as AnimationPlayer
	for child in node.get_children():
		var found := _find_animation_player(child)
		if found:
			return found
	return null

func _play_motion(candidates: Array) -> void:
	if animation_player == null:
		return
	for animation_name in animation_player.get_animation_list():
		var lowered := animation_name.to_lower()
		for candidate in candidates:
			if lowered.contains(candidate):
				if active_animation != animation_name:
					active_animation = animation_name
					animation_player.play(animation_name, 0.12)
				return

func _load_mocap_later() -> void:
	await get_tree().create_timer(1.0).timeout
	if not is_instance_valid(visual) or not is_instance_valid(animation_player):
		return
	var retargeter = MOCAP_RETARGETER_SCRIPT.new()
	retargeter.name = "MocapRetargeter"
	add_child(retargeter)
	var imported = await retargeter.install_on_player(visual, animation_player)
	if imported > 0:
		active_animation = ""
		_play_motion(["idle", "standing", "breathing", "dribble"])
		print("SUA MARCA FC: ", imported, " animações importadas.")
	else:
		push_warning("SUA MARCA FC: animações FBX não foram ligadas; usando movimento procedural.")
