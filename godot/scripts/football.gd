extends RigidBody3D

func _ready() -> void:
	linear_damp = 0.35
	angular_damp = 0.18
	physics_material_override = PhysicsMaterial.new()
	physics_material_override.bounce = 0.42
	physics_material_override.friction = 0.72
