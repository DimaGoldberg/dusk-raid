# Dusk Raid — Project Brief for Claude Code

A one-thumb fighter-jet shooter for iOS and Android, built in **Godot 4.x (GDScript)**.
The player flies a jet up the screen, top-down, against waves of enemy aircraft that
come down from the top, in the manner of Space Invaders or a vertical arcade shooter.

Working title "Dusk Raid". Rename before store submission after checking trademarks.

**History:** the project began as "Driftlight", an endless glider. On 2026-10-10 the
owner played it, found it not fun, and asked for a jet shooter instead. The glider
code and its original brief are kept, unused, in `_archive_glider/`.

---

## 1. Core loop

1. Tap to take off.
2. **Drag** anywhere to fly; the jet follows the finger's movement, not its position,
   so the thumb never covers the jet. The **machine gun** fires while the finger is down.
3. Tap the **missile button** (second finger) to launch a homing missile. Missiles are
   limited and refilled by pickups.
4. Enemies arrive in waves. A **level** is eight waves, the last one a boss. Each level
   has a theme (patrol, ambush, armoured column, swarm; see `wave_director.gd`) with
   its own formations, entry edges and boss. When the
   boss goes down the game stops at the shop, where credits buy machine gun upgrades,
   armour repairs and missiles, then the next level starts over the next zone's
   3D terrain (palm coast, grassland, snow, desert, flooded valley, and round again). Destroyed enemies drop
   credits, and sometimes missiles or a repair kit.
5. The jet has 3 armour. The run ends when it is gone.
6. Results: score, credits, best score. Rewarded ad to continue (once per run) and to
   double credits.
7. Credits buy weapon upgrades (six tracks in `data/upgrades.gd`: barrels, fire rate,
   damage, piercing, missile rack, missile warhead), cosmetic jets, exhaust colours
   and the zone a run starts in. Weapon upgrades cost credits only, never real money.

Session length target: 1–3 minutes. Restart to play must take under 1 second.

---

## 2. Feel (tune first)

- Whether it is fun is decided by playing it on a touch device, not by tests. Get a
  playable build to the owner early and often, and tune from their feedback.
- All combat values live on one `CombatTuning` resource (`res://data/combat_tuning.tres`).
- Enemy stats are in `scenes/game/enemy.gd`; wave make-up and pacing in
  `scenes/game/wave_director.gd`.
- Target 60 fps. All movement uses `delta`.

---

## 3. Structure

```
res://
  main.tscn / main.gd        # boots into the menu, switches screens
  autoload/
    game_state.gd            # current run state
    save_service.gd          # persistent data (ConfigFile in user://)
    ad_service.gd            # ad wrapper, mock only so far
    store_service.gd         # IAP wrapper, mock only so far
    audio_service.gd         # synthesised placeholder music and SFX
  scenes/game/               # 2D; shots, enemies and effects are drawn from arrays
    game.tscn / game.gd      # run orchestration
    flight_controls.gd  wave_runner.gd  weapons.gd  run_ledger.gd   # input, waves, guns, credits
    flight_path.gd  boss_brain.gd   # routes enemies fly (sides, behind, rings, loops); the four bosses
    player_jet.gd  shot_pool.gd  enemy.gd  enemy_field.gd  wave_director.gd
    missile_rack.gd  pickup_field.gd  effects.gd  backdrop.gd  ground_props.gd
    sprites.gd  enemy_art.gd  glow_layer.gd
    terrain_world.gd  model_baker.gd   # the 3D land under the fight
    model_stage.gd  jet_model.gd  enemy_models.gd   # 3D craft drawn like sprites
  scenes/ui/                 # main_menu, shop, settings, results, hud, ui_kit
  data/
    combat_tuning.tres
    catalog.gd               # jets, exhausts, zones
    zone_looks.gd            # each zone's 3D land: water, ground, light, scenery
    cosmetics/  biomes/      # BiomeDef supplies a zone's background colours
  shaders/ground_scroll.gdshader
  tests/
  web/                       # web test build packaging
```

---

## 4. Rules for Claude Code

- Godot **4.x**, GDScript with static typing (`var x: float`), no C#.
- Use the **Mobile** renderer; the web test build runs on Compatibility.
- Art, the heading font and most sound effects come from three CC0 packs by Kenney, kept
  under `assets/` and drawn through `scenes/game/sprites.gd`: Space Shooter Extension
  (enemy ships, missile, smoke), Space Shooter Remastered (player jets, lasers, pickups,
  shield, meteors, sounds, font) and Tanks (ground textures, trees, tanks, fire clouds).
  Only add art whose licence allows commercial use, and keep its licence file beside it.
  The music is a CC0 track in `assets/music/`. Glow, sparks and clouds are made in code.
- Every zone is a real 3D scene (`scenes/game/terrain_world.gd`, `shaders/terrain.gdshader`):
  a camera looks straight down on generated land with models from the CC0 "3TD Tropical
  Environment Pack" (`assets/tropical/`, see its License.txt). Each zone's water level,
  ground textures, snow, light and scenery are in `data/zone_looks.gd`. Gameplay stays 2D
  on top. The camera is set up so the ground scrolls exactly as fast as the 2D ground did,
  so ground units stay planted on it. Models are baked into MultiMeshes by `model_baker.gd`.
  The old 2D backdrop (`backdrop.gd`, `ground_props.gd`) is kept for a zone with
  `scene_3d = false`.
- Most craft are 3D models rendered on a `ModelStage` (a small SubViewport) and drawn like
  sprites. Player: the default BA-2 robot (CC0 by Quandtum, `assets/ba2/`) and the shop's
  Spitfire, Challenger and Zenith ships, built by `jet_model.gd`. Enemies, in
  `enemy_models.gd`: every enemy aircraft and bosses 0-2 are low-poly ships by Quaternius
  (CC0, `assets/ships/`, chosen in `EnemyModels.SHIPS`); the Hive boss (the 4th, last of
  each round of levels) is the starship; the T-12 tank (`FIELD_TANK`) and six-wheeled
  armoured car (`ARMOURED_CAR`) are ground units drawn at true scale (20 px per metre).
  Only meteors, the light and heavy tanks and the old jets are still 2D sprites.
  **The starship, armoured car (`assets/romb/`) and T-12 (`assets/t12/`) have no confirmed
  licence** (see LICENCE_UNKNOWN.txt in each); confirm or replace them before release.
- Bullets, enemies and effects stay as plain arrays drawn in `_draw`; do not create a
  node per bullet.
- Keep scenes small and scripts under ~300 lines; split when they grow.
- Every service that touches a platform SDK has a mock so the game runs on desktop.
- No pay-to-win. Purchases are cosmetic or convenience only.
- Support portrait orientation, safe areas, and both touch and mouse input. The game
  must also work on a wider screen (the owner plays on an iPad).
- After each change, run the project headless to check for script errors and run the
  unit tests.

---

## 5. Working notes

- **Tests:** `godot --headless --path . -s res://tests/run_tests.gd`. The runner and
  `tests/test_base.gd` are a small stand-in for GUT (same assert names); GUT itself is
  not installed.
- **Web test build:** create `web/build/` if missing, `godot --headless --path . --export-release "Web" web/build/index.html`,
  then `python web/package_web.py`, then publish `web/game/driftlight.html` with the
  files beside it. This is how the owner plays on their iPad.
- **Still mock or missing:** real AdMob and store billing, the ad consent flow, signed
  Android and iOS builds (iOS needs a Mac), store screenshots. `docs/privacy_policy.md`
  is an unreviewed draft written for the glider game.
- Desktop controls for testing: hold the left mouse button and move to fly and fire,
  right-click or X for a missile; arrow keys and Space also work.

---

## 6. Ideas not built yet

Weapon upgrades, more enemy types, different bosses, a score multiplier for kill
streaks, per-zone enemy mixes, recorded audio.
