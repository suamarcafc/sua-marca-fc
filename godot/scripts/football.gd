extends RigidBody3D

func _ready() -> void:
	linear_damp = 0.08
	angular_damp = 0.08
	physics_material_override = PhysicsMaterial.new()
	physics_material_override.bounce = 0.28
	physics_material_override.friction = 0.32
