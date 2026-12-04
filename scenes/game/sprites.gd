class_name Sprites
extends RefCounted
## The game's artwork and how to draw it. Everything is from three CC0 packs
## by Kenney: "Space Shooter Extension" (assets/kenney_space_shooter/), "Space
## Shooter Remastered" (assets/kenney_space_shooter_remastered/) and "Tanks"
## (assets/kenney_tanks/). Each folder keeps the pack's licence file.

const OLD: String = "res://assets/kenney_space_shooter/"
const NEW: String = "res://assets/kenney_space_shooter_remastered/"
const LAND: String = "res://assets/kenney_tanks/"

const JETS: Dictionary = {
	CosmeticDef.Shape.DART: preload(NEW + "jet_1.png"),
	CosmeticDef.Shape.KITE: preload(NEW + "jet_2.png"),
	CosmeticDef.Shape.MOTH: preload(NEW + "jet_3.png"),
	CosmeticDef.Shape.WING: preload(OLD + "jet_dart.png"),
}
## How far each jet sprite must be turned to point up the screen.
const JET_ANGLES: Dictionary = {
	CosmeticDef.Shape.DART: 0.0,
	CosmeticDef.Shape.KITE: 0.0,
	CosmeticDef.Shape.MOTH: 0.0,
	CosmeticDef.Shape.WING: PI,
}
## Battle damage drawn over a jet, lightest first. Not every jet has it.
const JET_DAMAGE: Dictionary = {
	CosmeticDef.Shape.DART: [preload(NEW + "jet_1_damage_1.png"), preload(NEW + "jet_1_damage_2.png"), preload(NEW + "jet_1_damage_3.png")],
	CosmeticDef.Shape.KITE: [preload(NEW + "jet_2_damage_1.png"), preload(NEW + "jet_2_damage_2.png"), preload(NEW + "jet_2_damage_3.png")],
	CosmeticDef.Shape.MOTH: [preload(NEW + "jet_3_damage_1.png"), preload(NEW + "jet_3_damage_2.png"), preload(NEW + "jet_3_damage_3.png")],
}
## Enemy ships are drawn nose-down in their files, which is how they fly.
const ENEMIES: Dictionary = {
	Enemy.Kind.DRONE: preload(OLD + "enemy_drone.png"),
	Enemy.Kind.WEAVER: preload(OLD + "enemy_weaver.png"),
	Enemy.Kind.GUNSHIP: preload(OLD + "enemy_gunship.png"),
	Enemy.Kind.BOSS: preload(OLD + "enemy_boss.png"),
	Enemy.Kind.STRIKER: preload(NEW + "enemy_striker.png"),
	Enemy.Kind.UFO: preload(NEW + "enemy_ufo.png"),
	Enemy.Kind.CARRIER: preload(NEW + "enemy_carrier.png"),
	Enemy.Kind.ACE: preload(NEW + "enemy_ace.png"),
}
## One sprite per boss style; see BossBrain.
const BOSSES: Array[Texture2D] = [
	preload(OLD + "enemy_boss.png"), preload(OLD + "jet_kite.png"),
	preload(OLD + "jet_moth.png"), preload(OLD + "jet_wing.png"),
]
const METEORS: Array[Texture2D] = [
	preload(NEW + "meteor_1.png"), preload(NEW + "meteor_2.png"),
	preload(NEW + "meteor_3.png"), preload(NEW + "meteor_4.png"),
]
const MISSILE: Texture2D = preload(OLD + "missile.png")
const PUFFS: Array[Texture2D] = [
	preload(OLD + "puff_1.png"), preload(OLD + "puff_2.png"), preload(OLD + "puff_3.png"),
]
const LASER_PLAYER: Texture2D = preload(NEW + "laser_player.png")
const SHOT_ENEMY: Texture2D = preload(NEW + "shot_enemy.png")
const HIT_SPARK: Texture2D = preload(NEW + "hit_spark.png")
const SHIELD: Texture2D = preload(NEW + "shield.png")
const LIFE: Texture2D = preload(NEW + "life.png")
const PICKUP_CREDIT: Texture2D = preload(NEW + "pickup_credit.png")
const PICKUP_MISSILES: Texture2D = preload(NEW + "pickup_missiles.png")
const PICKUP_REPAIR: Texture2D = preload(NEW + "pickup_repair.png")
const TITLE_FONT: Font = preload(NEW + "title_font.ttf")
## A tank is a hull with a turret barrel that turns on top of it. The barrel
## sprite points down the screen in its file.
const TANK_BODY: Texture2D = preload(LAND + "tank_body.png")
const TANK_BARREL: Texture2D = preload(LAND + "tank_barrel.png")
const HEAVY_TANK_BODY: Texture2D = preload(LAND + "heavy_tank_body.png")
const HEAVY_TANK_BARREL: Texture2D = preload(LAND + "heavy_tank_barrel.png")
const GRASS: Texture2D = preload(LAND + "grass.png")
const DIRT: Texture2D = preload(LAND + "dirt.png")
const SAND: Texture2D = preload(LAND + "sand.png")
const TREE_LARGE: Texture2D = preload(LAND + "tree_large.png")
const TREE_SMALL: Texture2D = preload(LAND + "tree_small.png")
const SANDBAG: Texture2D = preload(LAND + "sandbag.png")
const BARREL: Texture2D = preload(LAND + "barrel.png")
const OIL: Texture2D = preload(LAND + "oil.png")
## Cartoon fire clouds for explosions.
const FIRE: Array[Texture2D] = [
	preload(LAND + "fire_1.png"), preload(LAND + "fire_2.png"), preload(LAND + "fire_3.png"),
]

## Where a craft's shadow falls on the land, as if the sun were low on the left.
const SHADOW_OFFSET: Vector2 = Vector2(30.0, 44.0)
const SHADOW_COLOR: Color = Color(0.0, 0.0, 0.03, 0.3)


## Draws a sprite centred on a point, scaled to a given width and turned by
## an angle, keeping its proportions.
static func draw(canvas: CanvasItem, texture: Texture2D, at: Vector2, width: float,
		angle: float = 0.0, modulate: Color = Color.WHITE) -> void:
	var size: Vector2 = Vector2(width, width * texture.get_height() / texture.get_width())
	canvas.draw_set_transform(at, angle)
	canvas.draw_texture_rect(texture, Rect2(-size * 0.5, size), false, modulate)
	canvas.draw_set_transform(Vector2.ZERO)


## Draws a sprite's shadow, a little smaller than the sprite itself. offset
## is SHADOW_OFFSET, already turned into the canvas's own space if the
## canvas is rotated.
static func draw_shadow(canvas: CanvasItem, texture: Texture2D, at: Vector2, width: float,
		angle: float = 0.0, offset: Vector2 = SHADOW_OFFSET) -> void:
	draw(canvas, texture, at + offset, width * 0.9, angle, SHADOW_COLOR)
