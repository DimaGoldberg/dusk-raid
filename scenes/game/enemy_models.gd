class_name EnemyModels
extends Node
## The enemies that are drawn from 3D models. Each is rendered on a
## ModelStage once (the starship live, as it rolls) and drawn by EnemyArt
## like a sprite, turned to face its way.
##   - Aircraft and the first three bosses: low-poly ships by Quaternius
##     (CC0, assets/ships/License.txt).
##   - The Hive boss's starship, the T-12 tank and the armoured car: licences
##     not yet confirmed; see the LICENCE_UNKNOWN.txt beside each.

const STARSHIP: Mesh = preload("res://assets/starship/starship.obj")
const CAR: Mesh = preload("res://assets/romb/romb.obj")
const TANK_SCENE: PackedScene = preload("res://assets/t12/t12.fbx")
## Screen pixels per metre of ground, so ground units stand at the same
## scale as the 3D land under them.
const METRE: float = 1280.0 / TerrainWorld.VIEW_HEIGHT
## Metres across each stage's image.
const STARSHIP_VIEW: float = 64.0
const CAR_VIEW: float = 7.0
const TANK_VIEW: float = 7.5
## The car model is small for the land; it is drawn at this multiple.
const CAR_SCALE: float = 1.9
## Where the turret turns, ahead of the hull's centre, in metres.
const TURRET_AHEAD: float = 0.88
## Ship model and paint for each kind of enemy aircraft, and for bosses 0-2.
const SHIPS: Dictionary = {
	Enemy.Kind.DRONE: ["dispatcher", "red"],
	Enemy.Kind.WEAVER: ["insurgent", "orange"],
	Enemy.Kind.GUNSHIP: ["challenger", "red"],
	Enemy.Kind.STRIKER: ["striker", "purple"],
	Enemy.Kind.UFO: ["pancake", "purple"],
	Enemy.Kind.CARRIER: ["imperial", "red"],
	Enemy.Kind.ACE: ["executioner", "orange"],
}
const BOSS_SHIPS: Array = [["omen", "red"], ["zenith", "red"], ["bob", "red"]]
## A ship's longest side is drawn this much longer than the sprite it stands in for.
const SHIP_SIZE: float = 1.25

var starship: ModelStage
var car: ModelStage
var tank_hull: ModelStage
var tank_turret: ModelStage
var _ships: Dictionary = {}
var _boss_ships: Array[ModelStage] = []
var _time: float = 0.0


func _ready() -> void:
	for kind: Enemy.Kind in SHIPS:
		_ships[kind] = build_ship(SHIPS[kind][0], SHIPS[kind][1], false, false)
		add_child(_ships[kind])
	for ship: Array in BOSS_SHIPS:
		_boss_ships.append(build_ship(ship[0], ship[1], false, false))
		add_child(_boss_ships[-1])
	starship = ModelStage.new(STARSHIP_VIEW, true, 512)
	var glow: StandardMaterial3D = ModelStage.paint(Color(0.35, 0.6, 1.0), 3.0)
	# Grey hull with red armour so it reads as the enemy's.
	starship.add_mesh(STARSHIP, Transform3D.IDENTITY, {
		"Glow": glow, "Composite": Color(0.36, 0.37, 0.4), "Carbon": Color(0.45, 0.08, 0.07), "Metal": Color(0.14, 0.14, 0.16),
	})
	add_child(starship)

	car = ModelStage.new(CAR_VIEW)
	car.add_mesh(CAR, Transform3D.IDENTITY.scaled(Vector3.ONE * CAR_SCALE), {
		"body": Color(0.36, 0.4, 0.24), "wheels": Color(0.08, 0.08, 0.08), "metal_barrel": Color(0.32, 0.33, 0.3),
		"Material": ModelStage.paint(Color(1.0, 0.9, 0.55), 2.0), "Default": Color(0.3, 0.3, 0.28),
	})
	add_child(car)

	# The T-12 file holds a hull with its turret as a child; each gets its own stage.
	var tank: Node3D = TANK_SCENE.instantiate()
	var hull: MeshInstance3D = _first_mesh(tank)
	var turret: MeshInstance3D = _first_mesh(hull)
	tank_hull = ModelStage.new(TANK_VIEW)
	tank_hull.add_mesh(hull.mesh, hull.transform)
	add_child(tank_hull)
	tank_turret = ModelStage.new(TANK_VIEW)
	tank_turret.add_mesh(turret.mesh, Transform3D(hull.transform.basis, Vector3.ZERO))
	add_child(tank_turret)
	tank.free()


## The rendered ship for an enemy aircraft or boss, or null if it has none.
func ship_for(enemy: Enemy) -> ModelStage:
	if enemy.kind == Enemy.Kind.BOSS:
		return _boss_ships[enemy.style] if enemy.style < _boss_ships.size() else null
	return _ships.get(enemy.kind)


## A stage showing one of the Quaternius ships in a given paint. Their noses
## point down the screen in the files; nose_up turns one round for the player.
## live re-renders it every frame, for a ship that banks.
static func build_ship(model: String, paint: String, nose_up: bool, live: bool) -> ModelStage:
	var mesh: Mesh = load("res://assets/ships/%s.obj" % model)
	var box: AABB = mesh.get_aabb()
	var longest: float = maxf(box.size.x, box.size.z)
	var stage: ModelStage = ModelStage.new(longest * 1.1, live)
	stage.image_scale = SHIP_SIZE * 1.1
	var material: StandardMaterial3D = StandardMaterial3D.new()
	material.albedo_texture = load("res://assets/ships/%s_%s.jpg" % [model, paint])
	material.metallic = 0.3
	material.roughness = 0.5
	var turned: Basis = Basis(Vector3.UP, PI) if nose_up else Basis.IDENTITY
	var body: MeshInstance3D = stage.add_mesh(mesh, Transform3D(turned, -(turned * box.get_center())))
	body.material_override = material
	return stage


## Rolls the starship gently as it flies; called once a frame while a boss is about.
func sway(delta: float, lean: float) -> void:
	_time += delta
	starship.pose(lean, 0.05 * sin(_time * 1.3), 0.0)


## Pixels across the drawn image of a stage of a given view size.
static func image_width(view_metres: float) -> float:
	return view_metres * METRE


static func _first_mesh(node: Node) -> MeshInstance3D:
	for child: Node in node.get_children():
		if child is MeshInstance3D:
			return child
	return null
