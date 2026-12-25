extends CharacterBody3D

@export var speed := 5.8
@export var sprint_speed := 8.2
@export var ball_path: NodePath

const RETARGETER_SCRIPT = preload("res://scripts/mocap_retargeter.gd")
const NORMAL_TOUCH_GAP := 0.78
const SPRINT_TOUCH_GAP := 1.18
const MAX_CONTROL_DISTANCE := 1.72

var ball: RigidBody3D
var kick_cooldown := 0.0
var touch_cooldown := 0.0
var facing := Vector3(0.0, 0.0, -1.0)
var animation_player: AnimationPlayer
var dribble_animation := ""
var side_kick_animation := ""
var power_kick_animation := ""
var active_animation := ""

func _ready() -> void:
	ball = get_node_or_null(ball_path) as RigidBody3D
	_setup_mocap()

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
	_update_movement_animation(moving)

	if Input.is_action_just_pressed("kick"):
		_kick(12.5, false)
	if Input.is_action_just_pressed("power_kick"):
		_kick(22.0, true)

func _setup_mocap() -> void:
	var visual := get_node_or_null("Visual") as Node3D
	if visual == null:
		return

	animation_player = _find_animation_player(visual)
	if animation_player == null:
		animation_player = AnimationPlayer.new()
		animation_player.name = "MocapAnimationPlayer"
		animation_player.root_node = NodePath("..")
		visual.add_child(animation_player)

	var retargeter := RETARGETER_SCRIPT.new()
	retargeter.name = "MocapRetargeter"
	add_child(retargeter)
	var loaded := retargeter.install_on_player(visual, animation_player)
	if loaded <= 0:
		push_warning("SUA MARCA FC: nenhuma animação mocap pôde ser aplicada ao esqueleto.")
		return

	dribble_animation = _find_clip("01_dribble_")
	if dribble_animation.is_empty():
		dribble_animation = _find_clip("02_dribble_")
	side_kick_animation = _find_clip("08_side_foot_kick_")
	power_kick_animation = _find_clip("09_power_kick_")

func _find_clip(prefix: String) -> String:
	if animation_player == null or not animation_player.has_animation_library("mocap"):
		return ""
	var library := animation_player.get_animation_library("mocap")
	for clip_name in library.get_animation_list():
		if String(clip_name).begins_with(prefix):
			var full_name := "mocap/" + String(clip_name)
			var clip := animation_player.get_animation(full_name)
			if clip != null and prefix.find("dribble") >= 0:
				clip.loop_mode = Animation.LOOP_LINEAR
			return full_name
	return ""

func _play_clip(clip_name: String) -> void:
	if animation_player == null or clip_name.is_empty() or not animation_player.has_animation(clip_name):
		return
	if active_animation == clip_name and animation_player.is_playing():
		return
	active_animation = clip_name
	animation_player.play(clip_name, 0.12)

func _update_movement_animation(moving: bool) -> void:
	if moving and not dribble_animation.is_empty():
		_play_clip(dribble_animation)
	elif animation_player != null and not active_animation.is_empty():
		animation_player.stop()
		active_animation = ""

func _handle_ball_touch(moving: bool, running: bool) -> void:
	if ball == null or not moving or touch_cooldown > 0.0:
		return

	var offset := ball.global_position - global_position
	var flat_offset := Vector2(offset.x, offset.z)
	var forward_2d := Vector2(facing.x, facing.z)
	var distance := flat_offset.length()
	var ahead := flat_offset.dot(forward_2d)
	if distance > MAX_CONTROL_DISTANCE or ahead < 0.05:
		return

	var player_speed := Vector2(velocity.x, velocity.z).length()
	var pace := clampf(player_speed / sprint_speed, 0.0, 1.0)
	var desired_gap := lerpf(NORMAL_TOUCH_GAP, SPRINT_TOUCH_GAP, pace)
	if not running:
		desired_gap = lerpf(NORMAL_TOUCH_GAP, 0.94, pace)

	# A bola só recebe um toque quando entra na zona de alcance do pé.
	# Não há ímã nem correção contínua: o intervalo e a força crescem com a velocidade.
	if distance > desired_gap + 0.10:
		touch_cooldown = 0.055
		return

	var target := global_position + facing * desired_gap
	var correction := Vector3(target.x - ball.global_position.x, 0.0, target.z - ball.global_position.z)
	var correction_length := correction.length()
	if correction_length > 0.10:
		ball.sleeping = false
		var touch_strength := clampf(correction_length * (1.35 + pace * 1.15), 0.22, 1.65)
		ball.apply_central_impulse(correction.normalized() * touch_strength)
		ball.linear_velocity = ball.linear_velocity.limit_length(5.2 + pace * 2.0)

	touch_cooldown = lerpf(0.24, 0.115, pace)

func _kick(power: float, is_power: bool) -> void:
	if kick_cooldown > 0.0 or ball == null:
		return

	var offset := ball.global_position - global_position
	var flat_offset := Vector2(offset.x, offset.z)
	var forward_2d := Vector2(facing.x, facing.z)
	if flat_offset.length() > 1.85 or flat_offset.dot(forward_2d) < -0.25:
		return

	kick_cooldown = 0.42 if is_power else 0.34
	ball.sleeping = false
	var aim := (facing + Vector3.UP * (0.10 if not is_power else 0.18)).normalized()
	ball.apply_central_impulse(aim * power)
	ball.linear_velocity = ball.linear_velocity.limit_length(24.0)
	_play_clip(power_kick_animation if is_power else side_kick_animation)

func _find_animation_player(node: Node) -> AnimationPlayer:
	if node is AnimationPlayer:
		return node as AnimationPlayer
	for child in node.get_children():
		var found := _find_animation_player(child)
		if found != null:
			return found
	return null
