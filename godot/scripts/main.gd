extends Node3D

const PLAYER_MODEL: PackedScene = preload("res://assets/player.glb")
const PLAYER_SCRIPT = preload("res://scripts/player_controller.gd")
const BALL_SCRIPT = preload("res://scripts/football.gd")

var player: CharacterBody3D
var ball: RigidBody3D

func _ready() -> void:
	_build_pitch()
	_build_ball()
	_build_player()
	_build_camera()
	_build_light()

func _build_pitch() -> void:
	var ground := MeshInstance3D.new()
	var mesh := BoxMesh.new()
	mesh.size = Vector3(34.0, 0.2, 22.0)
	ground.mesh = mesh
	var mat := StandardMaterial3D.new()
	mat.albedo_color = Color(0.12, 0.39, 0.19)
	ground.material_override = mat
	ground.position.y = -0.12
	add_child(ground)
	var outline := MeshInstance3D.new()
	var lines := BoxMesh.new()
	lines.size = Vector3(30.0, 0.025, 18.0)
	outline.mesh = lines
	var line_mat := StandardMaterial3D.new()
	line_mat.albedo_color = Color(0.88, 0.94, 0.84)
	outline.material_override = line_mat
	outline.position.y = 0.0
	add_child(outline)

func _build_ball() -> void:
	ball = RigidBody3D.new()
	ball.name = "Ball"
	ball.mass = 0.43
	ball.position = Vector3(0, 0.35, -2)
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
	var mat := StandardMaterial3D.new()
	mat.albedo_color = Color(0.94, 0.94, 0.9)
	visual.material_override = mat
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
	var model := PLAYER_MODEL.instantiate()
	model.name = "Visual"
	model.position.y = -0.9
	model.scale = Vector3.ONE
	player.add_child(model)
	player.set_script(PLAYER_SCRIPT)
	player.set("ball_path", NodePath("../Ball"))
	add_child(player)

func _build_camera() -> void:
	var camera := Camera3D.new()
	camera.position = Vector3(0, 9, 13)
	camera.rotation_degrees = Vector3(-28, 0, 0)
	camera.current = true
	add_child(camera)

func _build_light() -> void:
	var light := DirectionalLight3D.new()
	light.rotation_degrees = Vector3(-55, -25, 0)
	light.light_energy = 1.1
	add_child(light)
