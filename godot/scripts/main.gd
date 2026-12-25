extends Node3D

const PLAYER_MODEL: PackedScene = preload("res://assets/player-godot.glb")
const PLAYER_SCRIPT = preload("res://scripts/player_controller.gd")
const BALL_SCRIPT = preload("res://scripts/football.gd")

var player: CharacterBody3D
var ball: RigidBody3D
var camera: Camera3D

func _ready() -> void:
	_build_pitch()
	_build_goals()
	_build_ball()
	_build_camera()
	_build_light()
	_build_mobile_controls()
	_build_player()

func _process(_delta: float) -> void:
	if is_instance_valid(player) and is_instance_valid(camera):
		var target := player.global_position + Vector3(0.0, 7.5, 10.5)
		camera.global_position = camera.global_position.lerp(target, 0.055)
		camera.look_at(player.global_position + Vector3(0.0, 0.8, 0.0), Vector3.UP)

func _material(color: Color, roughness := 0.9) -> StandardMaterial3D:
	var mat := StandardMaterial3D.new()
	mat.albedo_color = color
	mat.roughness = roughness
	return mat

func _box(parent: Node3D, size: Vector3, pos: Vector3, color: Color) -> MeshInstance3D:
	var item := MeshInstance3D.new()
	var mesh := BoxMesh.new()
	mesh.size = size
	item.mesh = mesh
	item.position = pos
	item.material_override = _material(color)
	parent.add_child(item)
	return item

func _build_pitch() -> void:
	_box(self, Vector3(34.0, 0.2, 22.0), Vector3(0.0, -0.12, 0.0), Color(0.10, 0.36, 0.16))
	var pitch_body := StaticBody3D.new()
	pitch_body.name = "PitchCollision"
	var pitch_collision := CollisionShape3D.new()
	var pitch_shape := BoxShape3D.new()
	pitch_shape.size = Vector3(34.0, 0.2, 22.0)
	pitch_collision.shape = pitch_shape
	pitch_collision.position = Vector3(0.0, -0.12, 0.0)
	pitch_body.add_child(pitch_collision)
	add_child(pitch_body)
	var white := Color(0.92, 0.95, 0.87)
	var y := 0.006
	_box(self, Vector3(30.0, 0.018, 0.075), Vector3(0, y, -9), white)
	_box(self, Vector3(30.0, 0.018, 0.075), Vector3(0, y, 9), white)
	_box(self, Vector3(0.075, 0.018, 18.0), Vector3(-15, y, 0), white)
	_box(self, Vector3(0.075, 0.018, 18.0), Vector3(15, y, 0), white)
	_box(self, Vector3(0.075, 0.018, 18.0), Vector3(0, y, 0), white)
	_add_circle(Vector3(0, y, 0), 2.0, white)
	_add_circle(Vector3(0, y, -9), 0.12, white)
	_add_circle(Vector3(0, y, 9), 0.12, white)
	for z in [-9.0, 9.0]:
		var sign := 1.0 if z < 0.0 else -1.0
		_box(self, Vector3(8.0, 0.018, 0.075), Vector3(0, y, z + sign * 2.2), white)
		_box(self, Vector3(0.075, 0.018, 4.4), Vector3(-4, y, z + sign * 2.2), white)
		_box(self, Vector3(0.075, 0.018, 4.4), Vector3(4, y, z + sign * 2.2), white)
		_box(self, Vector3(14.0, 0.018, 0.075), Vector3(0, y, z + sign * 4.0), white)
		_box(self, Vector3(0.075, 0.018, 8.0), Vector3(-7, y, z + sign * 4.0), white)
		_box(self, Vector3(0.075, 0.018, 8.0), Vector3(7, y, z + sign * 4.0), white)

func _add_circle(pos: Vector3, radius: float, color: Color) -> void:
	var ring := MeshInstance3D.new()
	var mesh := TorusMesh.new()
	mesh.inner_radius = radius - 0.035
	mesh.outer_radius = radius + 0.035
	ring.mesh = mesh
	ring.position = pos
	ring.rotation_degrees.x = 90.0
	ring.material_override = _material(color)
	add_child(ring)

func _build_goals() -> void:
	var goal_mat := _material(Color(0.92, 0.94, 0.9))
	for z in [-9.0, 9.0]:
		for x in [-2.0, 2.0]:
			_box(self, Vector3(0.12, 2.0, 0.12), Vector3(x, 1.0, z), goal_mat.albedo_color)
		_box(self, Vector3(4.12, 0.12, 0.12), Vector3(0, 2.0, z), goal_mat.albedo_color)
		_box(self, Vector3(0.035, 1.9, 0.035), Vector3(-2, 1.0, z + (0.7 if z < 0 else -0.7)), Color(0.8, 0.85, 0.8))
		_box(self, Vector3(0.035, 1.9, 0.035), Vector3(2, 1.0, z + (0.7 if z < 0 else -0.7)), Color(0.8, 0.85, 0.8))

func _build_ball() -> void:
	ball = RigidBody3D.new()
	ball.name = "Ball"
	ball.mass = 0.43
	ball.position = Vector3(0, 0.28, 1.55)
	ball.continuous_cd = true
	var shape := SphereShape3D.new()
	shape.radius = 0.22
	var collision := CollisionShape3D.new()
	collision.shape = shape
	ball.add_child(collision)
	var visual := MeshInstance3D.new()
	var sphere := SphereMesh.new()
	sphere.radius = 0.22
	sphere.height = 0.44
	visual.mesh = sphere
	var ball_shader := Shader.new()
	ball_shader.code = """
shader_type spatial;
render_mode diffuse_burley, specular_schlick_ggx;
void fragment() {
	vec2 tile = UV * vec2(10.0, 6.0);
	float panel = mod(floor(tile.x) + floor(tile.y), 2.0);
	vec2 edge_uv = fract(tile);
	float seam = step(0.035, min(min(edge_uv.x, 1.0 - edge_uv.x), min(edge_uv.y, 1.0 - edge_uv.y)));
	float white_panel = max(panel, 1.0 - seam);
	ALBEDO = mix(vec3(0.025, 0.03, 0.035), vec3(0.96, 0.96, 0.91), white_panel);
	ROUGHNESS = 0.88;
	METALLIC = 0.0;
}
"""
	var ball_material := ShaderMaterial.new()
	ball_material.shader = ball_shader
	visual.material_override = ball_material
	ball.add_child(visual)
	ball.set_script(BALL_SCRIPT)
	add_child(ball)

func _build_player() -> void:
	player = CharacterBody3D.new()
	player.name = "Player"
	player.position = Vector3(0, 0.1, 3)
	var collision := CollisionShape3D.new()
	var capsule := CapsuleShape3D.new()
	capsule.radius = 0.38
	capsule.height = 1.8
	collision.shape = capsule
	collision.position.y = 0.9
	player.add_child(collision)
	var model := PLAYER_MODEL.instantiate() as Node3D
	model.name = "Visual"
	model.position.y = -0.9
	player.add_child(model)
	player.set_script(PLAYER_SCRIPT)
	player.set("ball_path", NodePath("../Ball"))
	add_child(player)
	# A bola não bloqueia nem empurra o corpo do atleta; só o campo colide com ela.
	player.add_collision_exception_with(ball)
	ball.add_collision_exception_with(player)

func _build_camera() -> void:
	camera = Camera3D.new()
	camera.position = Vector3(0, 7.5, 10.5)
	camera.fov = 68.0
	add_child(camera)
	camera.make_current()
	camera.look_at(Vector3(0, 0, 0), Vector3.UP)

func _build_light() -> void:
	var light := DirectionalLight3D.new()
	light.rotation_degrees = Vector3(-55, -25, 0)
	light.light_energy = 1.15
	add_child(light)
	var environment := WorldEnvironment.new()
	var env := Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color(0.38, 0.58, 0.76)
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color(0.65, 0.7, 0.75)
	env.ambient_light_energy = 0.7
	environment.environment = env
	add_child(environment)

func _build_mobile_controls() -> void:
	var layer := CanvasLayer.new()
	layer.name = "TouchControls"
	add_child(layer)
	var root := Control.new()
	root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	root.mouse_filter = Control.MOUSE_FILTER_PASS
	layer.add_child(root)
	var stick_script = load("res://scripts/analog_stick.gd")
	var stick := Control.new()
	stick.name = "AnalogJoystick"
	stick.set_script(stick_script)
	stick.anchor_left = 0.0
	stick.anchor_top = 1.0
	stick.anchor_right = 0.0
	stick.anchor_bottom = 1.0
	stick.position = Vector2(24, -174)
	stick.size = Vector2(150, 150)
	root.add_child(stick)
	_touch_button(root, "CORRER", Rect2(-158, -188, 132, 54), "sprint", true)
	_touch_button(root, "CHUTAR", Rect2(-158, -122, 132, 54), "kick", true)
	_touch_button(root, "CHUTE FORTE", Rect2(-158, -56, 132, 54), "power_kick", true)

func _touch_button(parent: Control, caption: String, rect: Rect2, action: String, right_side := false) -> void:
	var button := Button.new()
	button.text = caption
	button.focus_mode = Control.FOCUS_NONE
	button.size = rect.size
	button.position = Vector2(parent.get_viewport_rect().size.x + rect.position.x if right_side else rect.position.x, parent.get_viewport_rect().size.y + rect.position.y)
	button.add_theme_font_size_override("font_size", 16)
	button.add_theme_color_override("font_color", Color.WHITE)
	button.add_theme_color_override("font_hover_color", Color.WHITE)
	button.add_theme_stylebox_override("normal", _button_style(Color(0.04, 0.08, 0.12, 0.78)))
	button.add_theme_stylebox_override("pressed", _button_style(Color(0.12, 0.48, 0.25, 0.95)))
	button.button_down.connect(_action_down.bind(action))
	button.button_up.connect(_action_up.bind(action))
	parent.add_child(button)

func _button_style(color: Color) -> StyleBoxFlat:
	var style := StyleBoxFlat.new()
	style.bg_color = color
	style.corner_radius_top_left = 14
	style.corner_radius_top_right = 14
	style.corner_radius_bottom_left = 14
	style.corner_radius_bottom_right = 14
	style.border_width_left = 1
	style.border_width_top = 1
	style.border_width_right = 1
	style.border_width_bottom = 1
	style.border_color = Color(0.8, 0.9, 0.85, 0.55)
	return style

func _action_down(action: String) -> void:
	Input.action_press(action)

func _action_up(action: String) -> void:
	Input.action_release(action)
