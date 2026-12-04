extends MeshInstance3D
## The glider's visible body. Its shape and glow come from the equipped
## glider cosmetic; none of this affects flight.

## Width, length and thickness of each shape, in metres.
const SIZES: Dictionary = {
	CosmeticDef.Shape.DART: Vector3(1.0, 2.2, 0.6),
	CosmeticDef.Shape.KITE: Vector3(1.7, 1.9, 0.3),
	CosmeticDef.Shape.MOTH: Vector3(1.4, 1.5, 1.3),
	CosmeticDef.Shape.WING: Vector3(0.7, 3.0, 1.7),
}
const GLOW_STRENGTH: float = 2.2


func apply(look: CosmeticDef) -> void:
	var shape: PrismMesh = PrismMesh.new()
	shape.size = SIZES[look.shape]
	mesh = shape
	var material: StandardMaterial3D = StandardMaterial3D.new()
	material.albedo_color = look.color.darkened(0.65)
	material.emission_enabled = true
	material.emission = look.color
	material.emission_energy_multiplier = GLOW_STRENGTH
	set_surface_override_material(0, material)
