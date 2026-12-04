# Dusk Raid

A one-thumb, top-down jet shooter for iOS and Android, built in Godot 4. You fly up the
screen against waves of enemy ships coming down from the top, in the spirit of Space
Invaders and the vertical arcade shooters. Gameplay is 2D, flown over real 3D landscapes.

*Dusk Raid is a working title, to be checked for trademarks before any store release.*

![The five zones: Palm Coast, Ember Hills, Aurora Tundra, Night Desert, Sunken Valley, and a boss fight](docs/screenshots/zones.jpg)

## How it plays

- **Drag anywhere to fly.** The jet follows your finger's movement, not its position, so
  your thumb never hides it. The machine gun fires while your finger is down.
- **Tap the missile button** with a second finger to launch a homing missile.
- **Waves and bosses.** A level is eight waves of enemies with its own theme (patrol,
  ambush, armoured column, swarm), formations and entry edges. The eighth wave is a boss.
- **Shop between levels.** Destroyed enemies drop credits, missiles and repair kits.
  After each boss you spend credits on weapon upgrades (barrels, fire rate, damage,
  piercing, missile rack, warhead), repairs and missiles, then fly on to the next zone.
- **Five 3D zones** in turn: Palm Coast, Ember Hills, Aurora Tundra, Night Desert and
  Sunken Valley, each with its own water, ground, plants and light.
- **Your craft:** the BA-2 hover robot to start with; ships and jets can be bought in the shop.
  Purchases are cosmetic or convenience only: no pay-to-win.

Runs are meant to last 1 to 3 minutes. You have 3 armour; when it's gone, the run ends.

## Running it

1. Install [Godot 4](https://godotengine.org/download) (developed with 4.7.2, standard
   build, no C#).
2. Open `project.godot` in Godot and press **F5**.

Desktop controls: hold the left mouse button and move to fly and fire; right-click or
**X** launches a missile. The arrow keys and **Space** also work.

## Tests

```bash
godot --headless --path . -s res://tests/run_tests.gd
```

The runner in `tests/` is a small stand-in for GUT with the same assert names.

## Web test build

This is how the game gets tried on an iPad before there are store builds.

```bash
mkdir -p web/build
godot --headless --path . --export-release "Web" web/build/index.html
python web/package_web.py
```

Then serve or publish `web/game/` (open `driftlight.html`). The packaging script splits
the engine and the game data into pieces of at most 14 MB for hosts with a per-file
size limit; the page joins them back together as it loads.

## Project layout

| Path | What's there |
|---|---|
| `main.tscn`, `main.gd` | Boots into the menu and switches screens |
| `autoload/` | Run state, saving, audio, and mock ad and store services |
| `scenes/game/` | The fight: input, waves, weapons, enemies, bosses, effects, and the 3D land and models |
| `scenes/ui/` | Menu, shop, settings, results and HUD |
| `data/` | Combat tuning, the shop catalogue, upgrades and each zone's look |
| `shaders/` | Ground, water and snow shaders |
| `assets/` | Art, models and music, each with its licence file |
| `tests/` | Unit tests |
| `web/` | Web test build packaging |
| `_archive_glider/` | The earlier glider game this project started as; unused |

`CLAUDE.md` is the fuller design brief and working notes.

## Status

Playable as a web test build. Not yet done: real ads and in-app purchases (both are mocked
so the game runs on desktop), the ad consent flow, signed Android and iOS builds, and
store screenshots. `docs/privacy_policy.md` is an unreviewed draft.

## Credits and licences

| Asset | Author | Licence |
|---|---|---|
| Space Shooter Extension, Space Shooter Remastered, Tanks | [Kenney](https://kenney.nl) | CC0 |
| 3TD Tropical Environment Pack (plants, rocks, huts, ground textures) | Ron Kapaun / 3TD Studios | CC0 |
| Ultimate Spaceships (enemy and shop ships) | [Quaternius](https://quaternius.com) | CC0 |
| BA-2 "Blast All Bot" (the player's robot) | Quandtum | CC0 |
| "80s Mysterywave music" | DesertDev | CC0 |
| Starship (the final boss), armoured car, T-12 tank | Unknown | **Not confirmed** |

Each asset folder keeps its licence file. The starship (`assets/starship/`), armoured car
(`assets/romb/`) and T-12 (`assets/t12/`) models came without licence or author
information. They must be confirmed or replaced before any release; see
`LICENCE_UNKNOWN.txt` in each.

No licence has been chosen yet for the game's own code.
