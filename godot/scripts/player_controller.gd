extends CharacterBody3D

@export var speed := 5.2
@export var sprint_speed := 7.4
@export var ball_path: NodePath
var ball: RigidBody3D
var visual: Node3D
var kick_cooldown := 0.0
var animation_player: AnimationPlayer
var active_animation := ""
const MOCAP_RETARGETER_SCRIPT = preload("res://scripts/mocap_retargeter.gd")
var mocap_retargeter: Node

func _ready() -> void:
	ball = get_node_or_null(ball_path) as RigidBody3D
	visual = get_node_or_null("Visual")
	if visual:
		animation_player = _find_animation_player(visual)
		if animation_player == null:
			animation_player = AnimationPlayer.new()
			animation_player.name = "MocapAnimationPlayer"
			animation_player.root_node = NodePath("..")
			visual.add_child(animation_player)
		_play_motion(["idle", "standing", "breathing"])
		call_deferred("_load_mocap_later")

func _physics_process(delta: float) -> void:
	kick_cooldown = maxf(0.0, kick_cooldown - delta)
	var input := Input.get_vector("move_left", "move_right", "move_forward", "move_back")
	var direction := Vector3(input.x, 0, input.y)
	if direction.length() > 1.0:
		direction = direction.normalized()
	var running := Input.is_action_pressed("sprint") or Input.is_key_pressed(KEY_SHIFT)
	var target_speed := sprint_speed if running else speed
	velocity.x = move_toward(velocity.x, direction.x * target_speed, 20.0 * delta)
	velocity.z = move_toward(velocity.z, direction.z * target_speed, 20.0 * delta)
	if not is_on_floor():
		velocity.y -= 22.0 * delta
	else:
		velocity.y = 0.0
	if direction.length() > 0.05:
		look_at(global_position + direction, Vector3.UP)
	move_and_slide()
	_handle_ball_control(direction)
	if direction.length() > 0.1:
		_play_motion(["run", "jog", "walk", "dribble"] if running else ["walk", "run", "jog", "dribble"])
	else:
		_play_motion(["idle", "standing", "breathing"])
	if Input.is_action_just_pressed("kick"):
		_kick(8.0)
	if Input.is_action_just_pressed("power_kick"):
		_kick(16.0)

func _handle_ball_control(direction: Vector3) -> void:
	if ball == null:
		return
	var offset := ball.global_position - global_position
	var distance := offset.length()
	var forward := -global_transform.basis.z
	# Permite recuperar a bola mesmo parada ou quando ela escapa um pouco para o lado.
	if distance > 2.2 or offset.dot(forward) < -0.85:
		return
	var travel := direction.normalized() if direction.length() > 0.05 else Vector3.ZERO
	var lead := 0.88 if travel != Vector3.ZERO else 0.62
	var target := global_position + forward * lead + travel * 0.18
	target.y = 0.22
	var pull := (target - ball.global_position) * 10.0 - ball.linear_velocity * 2.1
	ball.apply_central_force(Vector3(pull.x, 0.0, pull.z) * 2.4)

func _kick(power: float) -> void:
	if kick_cooldown > 0.0 or ball == null:
		return
	var offset := ball.global_position - global_position
	var forward := -global_transform.basis.z
	if offset.length() > 2.15 or offset.dot(forward) < -0.35:
		return
	kick_cooldown = 0.48
	var impulse_direction := (forward + Vector3.UP * 0.13).normalized()
	ball.apply_central_impulse(impulse_direction * power)
	if animation_player:
		_play_motion(["power_kick", "side_foot_kick", "penalty_kick", "kick", "shoot", "strike"])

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
					animation_player.play(animation_name, 0.18)
				return


func _load_mocap_later() -> void:
	await get_tree().create_timer(1.5).timeout
	if not is_instance_valid(visual) or not is_instance_valid(animation_player):
		return
	mocap_retargeter = MOCAP_RETARGETER_SCRIPT.new()
	mocap_retargeter.name = "MocapRetargeter"
	add_child(mocap_retargeter)
	var imported = await mocap_retargeter.install_on_player(visual, animation_player)
	if imported == 0:
		push_warning("SUA MARCA FC: nenhum clipe FBX pôde ser ligado ao esqueleto do jogador.")
	else:
		print("SUA MARCA FC: ", imported, " clipes FBX ligados ao jogador.")
		# Start a real football motion after the FBX clips are retargeted.
		active_animation = ""
		_play_motion(["idle", "standing", "breathing", "dribble"])
