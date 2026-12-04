# Driftlight — Project Brief for Claude Code

A one-thumb endless glider for iOS and Android, built in **Godot 4.x (GDScript)**.
The player guides a glowing paper lantern-glider through a procedurally generated
2.5D landscape at dusk. The game is simple to play. Immersion comes from lighting,
atmosphere, particles and sound, not from mechanics.

Working title "Driftlight". Rename before store submission after checking trademarks.

---

## 1. Core loop (what one run looks like)

1. Tap to launch. The glider drifts off a cliff into the world.
2. **Hold** anywhere: the glider dives, gaining speed.
   **Release**: the glider climbs using its speed, slowly losing it.
3. Diving down a slope and releasing at the bottom gives a big "swoop" boost.
   This is the skill expression.
4. **Light** (energy) drains slowly. Collect glowing orbs to refill it.
5. Run ends when light hits zero or the glider hits terrain or an obstacle.
6. Results screen: distance, orbs collected, best run.
   Offer **"Rewarded ad → continue"** once per run.
7. Orbs are currency: spend on cosmetic gliders, trails and biomes.

Session length target: 1–3 minutes. Restart to play must take under 1 second.

---

## 2. Feel and physics (most important part — tune first)

- Do **not** use RigidBody. Write custom kinematics in `glider.gd`:
  - State: `velocity: Vector2` (x = forward, y = vertical), `light: float`.
  - Holding: add downward acceleration; forward speed increases with dive angle.
  - Released: convert forward speed into lift; gravity always applies.
  - Clamp min forward speed so the glider never stalls completely.
  - Glider rotation follows velocity direction, smoothed (lerp).
- Swoop boost: if the glider passes close to a downward slope at high speed and
  the player releases within a window, add a speed burst plus a visual and audio flash.
- Expose all tuning values as `@export` vars on one `GliderTuning` resource
  (`res://data/glider_tuning.tres`) so they can be adjusted without code changes.
- Target 60 fps. All movement must be framerate-independent (use `delta`).

---

## 3. World and visuals

**Presentation:** 2.5D. Gameplay is 2D (x/y), rendered with 3D layers for depth.
- Camera3D side-on, slight perspective, follows the glider with smoothing and
  slight zoom-out at high speed.
- Terrain: the playable ground line is generated with `FastNoiseLite`
  (2–3 octaves) in chunks of ~200 units. Build meshes with `SurfaceTool`.
  Recycle chunks (object pool) — never instance unbounded nodes.
- 3–4 **parallax background layers** (distant mountains, mid hills, foreground
  silhouettes) generated from the same noise at different scales and depths.
- Collision: sample the terrain height function directly in code for the glider
  rather than physics bodies (cheaper and exact).

**Atmosphere (where the "immersive" comes from):**
- `WorldEnvironment` with volumetric-looking fog (depth fog), glow/bloom on,
  filmic tonemapping.
- Day/night gradient driven by distance: sunset → dusk → night → aurora.
  Interpolate sky colors, fog color, light color and intensity.
- The glider is the main light source: an OmniLight3D with a soft warm glow;
  intensity tied to the `light` value so low energy visibly dims the world.
- GPUParticles3D: fireflies, drifting dust, rain/snow per biome, glider trail.
- Orbs: emissive spheres with a pulse shader and a gentle bob.
- Write custom shaders in `res://shaders/` for terrain (color by height and
  slope, rim light), sky gradient, and water reflection where relevant.

**Biomes (start with one, add later):**
1. Ember Hills — warm sunset, grassy hills (MVP)
2. Aurora Tundra — snow, aurora ribbons in the sky
3. Night Desert — dunes, stars, heat shimmer
4. Sunken Valley — water with reflections, mist

Each biome is a `BiomeDef` resource: palette, noise params, particle preset,
obstacle set, music stems.

**Obstacles (add after the core feels good):** tall rock spires, wind gusts
(push zones), dark clouds that drain light faster.

---

## 4. Audio

- Generative ambient music: 3–4 looping stems per biome, crossfaded by speed
  and altitude using `AudioStreamPlayer` buses.
- SFX: wind (pitch and volume follow speed), orb chime (pitch rises in combos),
  swoop whoosh, soft crash.
- Placeholder audio is fine until late; keep it in `res://audio/`.

---

## 5. Monetization

- **Rewarded ads:** "Continue" once per run; "Double orbs" on results screen.
  Use a maintained AdMob plugin for Godot 4. Wrap it behind `AdService`
  (autoload) with a mock implementation for desktop testing.
- **Interstitials:** at most one every 3 runs, never in the first session.
  Disabled entirely by the Remove Ads purchase.
- **In-app purchases:** Remove Ads (non-consumable), biome packs, cosmetic
  glider bundles. Wrap behind `StoreService` (autoload) with a mock.
- No pay-to-win. Purchases are cosmetic or convenience only.

---

## 6. Project structure

```
res://
  project.godot
  main.tscn                  # boots into menu
  autoload/
    game_state.gd            # current run state, signals
    save_service.gd          # persistent data (ConfigFile in user://)
    ad_service.gd            # ad wrapper + mock
    store_service.gd         # IAP wrapper + mock
    audio_service.gd         # music stems, SFX helpers
  scenes/
    game/
      game.tscn / game.gd    # run orchestration
      glider.tscn / glider.gd
      camera_rig.tscn / camera_rig.gd
      terrain_streamer.gd    # chunk generation + pooling
      orb.tscn / orb.gd
      obstacles/
    ui/
      main_menu.tscn
      hud.tscn               # light bar, distance, orb count
      results.tscn
      shop.tscn
  data/
    glider_tuning.tres
    biomes/ember_hills.tres
    cosmetics/
  shaders/
    terrain.gdshader
    sky_gradient.gdshader
    orb_pulse.gdshader
  audio/
  tests/                     # GUT unit tests
```

---

## 7. Rules for Claude Code

- Godot **4.x**, GDScript with static typing (`var x: float`), no C#.
- Use the **Mobile** renderer. Test that the scene runs at 60 fps on a
  mid-range Android target; keep draw calls low and particles modest.
- Prefer code-generated visuals (noise, shaders, particles) over image assets.
- Keep scenes small and scripts under ~300 lines; split when they grow.
- Every service that touches a platform SDK has a mock so the game runs on desktop.
- Save data: best distance, orbs, owned cosmetics, settings, ad-free flag.
- Support portrait orientation, safe areas (notches), and both touch and mouse input.
- After each milestone, run the project headless to check for script errors
  and run the unit tests.

---

## 8. Milestones

1. **Feel prototype:** glider physics, flat-colored noise terrain, camera follow,
   hold/release input, crash and restart. Tune until it is fun with no graphics.
2. **Loop:** light drain, orbs, swoop boost, HUD, results screen, save best score.
3. **Atmosphere:** Ember Hills biome — shaders, fog, parallax layers, day/night
   gradient, particles, glider light, ambient audio.
4. **Meta:** orb currency, shop, 3–5 cosmetic gliders and trails.
5. **Monetization:** ad and store services with real plugins, remove-ads purchase.
6. **Polish and ship:** haptics, settings, app icons, store screenshots,
   Android and iOS export presets, privacy policy for ads.
7. **Post-launch:** additional biomes, obstacles, daily challenge seed.

---

## 9. Working notes

- **Tests:** `godot --headless --path . -s res://tests/run_tests.gd`. The runner
  and `tests/test_base.gd` are a small stand-in for GUT (same assert names);
  GUT itself is not installed.
- **Web test build:** `godot --headless --path . --export-release "Web" web/build/index.html`,
  then `python web/package_web.py`, then publish `web/game/driftlight.html`
  with the files beside it. The web build uses the Compatibility renderer.
- **Mocks:** `AdService` and `StoreService` are mock-only. Real AdMob and store
  billing, the ad consent flow, and signed Android/iOS builds are still to do.
- `web/driftlight_feel.html` is an older hand-written browser copy of the
  milestone 2 flight model with tuning sliders; it is not built from the project.
