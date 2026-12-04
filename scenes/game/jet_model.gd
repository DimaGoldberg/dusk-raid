class_name JetModel
extends RefCounted
## Builds the live 3D model for a player craft that has one: the BA-2 "Blast
## All Bot" by Quandtum (CC0, assets/ba2/), or one of the Quaternius ships
## (CC0, assets/ships/). Being real 3D, they roll into turns.

const BOT_MESH: Mesh = preload("res://assets/ba2/ba2.obj")
const BOT_DIFFUSE: Texture2D = preload("res://assets/ba2/ba2_diffuse.jpg")
const BOT_NORMAL: Texture2D = preload("res://assets/ba2/ba2_normal.jpg")
const BOT_EMISSION: Texture2D = preload("res://assets/ba2/ba2_emission.jpg")
## Metres across the robot's image; it is about 4 m wide with its legs out.
const BOT_VIEW: float = 5.6
## The robot's image is drawn this much wider than a sprite jet.
const BOT_SCALE: float = 1.53


## The stage for a jet, or null if the jet is a sprite.
static func build(jet: CosmeticDef) -> ModelStage:
	match jet.shape:
		CosmeticDef.Shape.BOT:
			return _bot()
		CosmeticDef.Shape.SHIP:
			var stage: ModelStage = EnemyModels.build_ship(jet.ship_model, jet.ship_paint, true, true)
			stage.max_roll = 0.75
			stage.roll_per_bank = 2.4
			stage.hover = 0.3
			return stage
	return null


static func _bot() -> ModelStage:
	var stage: ModelStage = ModelStage.new(BOT_VIEW, true)
	stage.image_scale = BOT_SCALE
	stage.hover = 1.0
	var material: StandardMaterial3D = StandardMaterial3D.new()
	material.albedo_texture = BOT_DIFFUSE
	material.normal_enabled = true
	material.normal_texture = BOT_NORMAL
	material.emission_enabled = true
	# Glow only where the emission map is lit (the default adds the colour everywhere).
	material.emission_operator = BaseMaterial3D.EMISSION_OP_MULTIPLY
	material.emission = Color.WHITE
	material.emission_energy_multiplier = 2.0
	material.roughness = 0.55
	material.metallic = 0.25
	# Its front faces +Z in the file; turn it to face up the screen, and
	# centre the hull, not the legs, under the camera.
	var body: MeshInstance3D = stage.add_mesh(BOT_MESH, Transform3D(Basis(Vector3.UP, PI), Vector3(0.0, -BOT_MESH.get_aabb().get_center().y, 0.0)))
	body.material_override = material
	return stage
