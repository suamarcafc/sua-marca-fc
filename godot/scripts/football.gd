extends RigidBody3D

func _ready() -> void:
	linear_damp = 0.025
	angular_damp = 0.025
	physics_material_override = PhysicsMaterial.new()
	physics_material_override.bounce = 0.22
	physics_material_override.friction = 0.12
