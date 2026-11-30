| Pause / main menu | Start | Esc |
| Menu: choose / pick | D-pad or left stick, A | Arrow keys, Enter |
| Menu: carry on | Start or B | Esc |

## Main menu

The game starts on the main menu: the menu picture with big icon buttons and the menu theme. In the world, each zone plays its own song, and the hub song plays between them; races play their zone's song. Press Start (or Esc) any time to bring it back; the game pauses underneath. The green play button carries on, the blue house leaves a race (it only shows during races), and the red power button quits. To skip the menu at start, run with `--no-menu`:

```bash
godot --path . -- --no-menu
```
# Silas Game

A cartoon 3D platformer and kart racer starring Pip Sprocket the raccoon, built for Silas. See [docs/DEV_PLAN.md](docs/DEV_PLAN.md) for the plan and milestones.

## Requirements

- [Godot 4.7](https://godotengine.org/) (standard edition, not .NET)
- [Git LFS](https://git-lfs.com/): run `git lfs install` once before cloning
- An Xbox-compatible controller (recommended)

## Getting started

1. Clone the repo (Git LFS pulls the binary assets automatically).
2. Open Godot, choose **Import**, and select `project.godot`.

## Project layout

| Folder | Contents |
|---|---|
| `player/` | Pip's on-foot controller, camera, and scenes |
| `kart/` | Kart controller, camera, and scenes |
| `race/` | Race rules, AI racers and their autopilot, race HUD, and the racers' models |
| `world/` | Hub, zones, race tracks, and level pieces (`world/props/` has gates, trees, plates, cages) |
| `ui/` | Menus and HUD |
| `collectibles/` | Balls and anything else you can pick up |
| `common/` | Shared scripts and utilities |
| `assets/` | Models, textures, audio, and materials |
| `tests/` | Scripted playtests (excluded from exported builds) |
| `docs/` | Design and planning docs |

Scenes (`.tscn`) and their scripts (`.gd`) live together in feature folders. Binary assets (`.glb`, `.png`, `.wav`, and similar) are stored with Git LFS; see `.gitattributes`.

## Test scenes

- `world/overworld.tscn` (main scene, F5): the main menu, then the hub and all four zones, with balls to collect (the Crystal Caves are their own scene, down the hub elevator)
- `world/dino_loop_race.tscn` (open it, then F6): the Dino Loop race on its own (in the game, drive through the chequered arch at the end of the Dino Valley road)
- `world/cloud_circuit_race.tscn` (open it, then F6): the Cloud Circuit race (in the game, through the arch on the Sky Islands meadow)
- `world/toy_track_race.tscn` (open it, then F6): the Toy Track race (in the game, through the arch at the far end of the Toy Room)
- `world/pixel_circuit_race.tscn` (open it, then F6): the Pixel Circuit race (in the game, through the arch at the far end of Pixel Land)
- `world/crystal_caves.tscn` (open it, then F6): the Crystal Caves on their own (in the game, take the elevator in the middle of the hub once all four races are won)
- `world/crystal_cavern_race.tscn` (open it, then F6): the Crystal Cavern finale race, followed by the credits (in the game, through the arch at the far end of the Crystal Caves)
- `ui/credits.tscn` (open it, then F6): the credits on their own
- `world/playground.tscn` (open it, then F6): walk, summon the kart, and drive between the jump course and the kart track
- `world/test_level.tscn` (open it, then F6): Pip on foot only
- `world/kart_test.tscn` (open it, then F6): the kart only, on its test track

## Scripted playtests

Each scene in `tests/` loads a level, presses buttons for you, and prints measurements (jump heights, speeds, drift slide, resets). `sky_test` checks the Sky Islands (the rainbow road climb, bouncy clouds, a balloon hop, the castle tower, falling off). `toy_test` checks the Toy Room (the slinky and bed bounces, the shelf, book stairs and blocks, riding the train, the kart ramp). `pixel_test` checks Pixel Land (bump blocks, the pyramid, the ferry and pool, the lift, the controller's button stairs). `cave_test` checks the hub elevator (shut until every race is won, then walk or drive in), the Crystal Caves (mushroom bounces, stepping stones, the river, the raft, the lift and glider, the mine train, the arch, the way back up) and the credits. `menu_test` checks the pause menu (the world and race countdown freeze, the music, carrying on without a stray jump, the home button). `music_test` checks that each zone and race plays the right song. `sfx_test` checks that the sound effects fire at the right moments. `race_test` drives whole races with Pip on autopilot at different speeds; run it with `--fixed-fps 60` and it finishes in about 30 seconds. Set `RACE_SCENE=res://world/cloud_circuit_race.tscn` (or `toy_track_race.tscn`, `pixel_circuit_race.tscn`, `crystal_cavern_race.tscn`) to test another track. Run one headless from the project folder:

```bash
godot --headless --path . res://tests/kart_drive_test.tscn
```

## Controls

| Action | Controller | Keyboard |
|---|---|---|
| Move / steer | Left stick | WASD |
| Jump / double jump | A | Space |
| Camera (on foot) | Right stick | Arrow keys |
| Accelerate | RT or A | W |
| Brake / reverse | LT or B | S |
| Drift (hold while steering) | RB | Shift |
| Reset kart | Y | R |
| Hop in / out of the kart (summons it if it's far away) | X | E |

## Sound effects

The sound effects in `assets/sounds` are made by a script, `tools/make_sfx.gd`. To tweak one, edit its function and remake them all:

```bash
godot --headless --path . --script res://tools/make_sfx.gd
```

```bash
godot --headless --path . --import
```

To use a different sound instead, drop a WAV with the same name into `assets/sounds` (and don't rerun the script, which would overwrite it).

## Saved progress

Balls collected, gates opened, and race trophies are saved automatically to `%APPDATA%\Godot\app_userdata\Silas Game\save.json`. To start fresh, run the game once with `--reset-save`:

```bash
godot --path . -- --reset-save
```
