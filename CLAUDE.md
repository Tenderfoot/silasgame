# Silas Game: notes for Claude

A cartoon 3D platformer / kart racer built in Godot 4.7 (GDScript) by Grant for his 6-year-old son **Silas**. Family project, just for fun, Windows only, controller-first. The plan and milestones are in [docs/DEV_PLAN.md](docs/DEV_PLAN.md); the README has controls, scenes, and how to run things.

## Where things stand

- **Done:** Milestones 0–4, all merged to `main` and playtested by Silas (he had a blast).
  - on foot: run, jump, double jump
  - the Junker kart: drift and mini-turbo
  - hop in/out and summoning the kart
  - the hub and Dino Valley, with collectible balls and saved progress
- **Built, awaiting playtest:** Milestone 5, the first race (branch `milestone-5-first-race`). Dino Loop: 3 laps against Bramble, Zip, and Hopper, entered through the chequered arch at the end of the Dino Valley road.
- **Built, awaiting playtest:** Sky Islands (branch `sky-islands`, stacked on Milestone 5), which Grant asked for before Milestone 6. A rainbow road climbs from the hub's east gate (50 balls) to floating islands with bouncy clouds, hot-air balloons, a sky castle, and the Cloud Circuit race (open edges, by request). Silas chose bouncy clouds, balloons, and a castle; he said no rainbow bridges between islands, so those are cloud bridges.
- **Next:** 6 (look and feel), then 7 (playtest and Windows build). Grant chose in-engine art for 6: models built from primitives, code-generated sound and music, no downloads or Blender.
- **Everything is greybox.** No real models, textures, or audio yet; that's Milestone 6.

## Design rules (the player is 6)

- No failure punishment: no lives or game over. Falls fade out and put you back on safe ground.
- Forgiving tuning (generous jumps, coyote time, jump buffer, blob shadow under Pip and the kart).
- Icons and numbers, not words (the HUD is a ball picture and a big number).
- Keep scope small. Out of scope unless Grant asks: multiplayer, online, narrative, enemies, Mario Kart-style items.
- Silas has made design calls; respect them:
  - Pip Sprocket the raccoon is the hero.
  - Collectibles are **balls**: green and blue worth 1, rainbow worth 10.
  - Zone 1 is **Dino Valley**.
  - Zone 2 is the **Sky Islands**, with bouncy clouds, hot-air balloons, and a sky castle. No rainbow bridges between islands (the rainbow road up is fine). Pink clouds are bouncy; plain white clouds are just clouds.
- Every character has only basic movement plus a double jump (no unique abilities for now), and a fixed kart.

## Workflow Grant likes

- One branch per milestone, **stacked PRs** (each branch off the previous milestone, PR based on it). Grant merges.
- Before each milestone, propose a plan with defaults and ask the few questions that matter; wait for "go".
- Each milestone's last checklist item is "Playtest… and tune". Tick it only after Grant says it plays well.
- Grant runs things from PowerShell. Give him copy-pasteable commands. `godot` is on his PATH via `%LOCALAPPDATA%\bin\godot.cmd` (it points at the console exe for 4.7.2).
- The GitHub CLI is installed at `C:\Program Files\GitHub CLI\gh.exe` (not on PATH in bash), logged in as `Tenderfoot`. The repo is `Tenderfoot/silasgame` (private).

## Running and testing

The Godot exe (use the full path from bash):
`C:\Users\grant\AppData\Local\Microsoft\WinGet\Packages\GodotEngine.GodotEngine_Microsoft.Winget.Source_8wekyb3d8bbwe\Godot_v4.7.2-stable_win64_console.exe`

```bash
godot --headless --path . --import                            # after adding scripts or scenes: catches parse errors, makes .uid files
godot --headless --path . res://tests/hub_zone_test.tscn      # run one scripted playtest
godot --path . --resolution 1280x720 --write-movie out.png --fixed-fps 30 --quit-after 45 res://world/overworld.tscn   # screenshot frames
```

- `tests/` holds scripted playtests: `player_movement_test`, `kart_drive_test`, `hop_test`, `hub_zone_test`, `race_test` (set `RACE_SCENE` to pick a track), and `sky_test`. Each loads a level, presses inputs, and **prints measurements** (they don't assert).
  - Run them all after any gameplay change and compare the numbers: jump peak 2.29 / double 4.17, kart top speed 22, drift slip ~23°, boost 29.7, mesa jump lands. In `race_test`, Pip wins at every autopilot speed (22, 17, 13, and idle-then-20), and a lap at 22 m/s takes about 22.7 s.
  - Add `--fixed-fps 60` and headless tests run about 9x faster than real time (`race_test` takes about 30 s). It works windowed with `SHOTS_DIR` too.
  - Under `--fixed-fps`, Jolt sometimes prints "exceeded the maximum number of jobs". It's intermittent and happens with or without new content, never at normal speed. `race_test` also leaks a little at exit because it frees race scenes mid-race. Both are harmless.
  - `sky_test` should show: rainbow road climb in about 21 s, Pip bounces 6 m and the kart 2.9 m, the balloon hop lands, the castle cloud reaches the tower top (60 m), and a fall comes back in under 2 s.
  - `hop_test` and `hub_zone_test` also save screenshots when run windowed with `SHOTS_DIR=<dir>` set. **Look at screenshots** for anything visual; several bugs were only caught that way.
- `tests/` is excluded from exports. Export templates are **not installed yet** (Editor → Manage Export Templates), so `builds/` is empty. The Windows export preset outputs `builds/windows/SilasGame.exe`.
- The save file is `%APPDATA%\Godot\app_userdata\Silas Game\save.json`. Run with `-- --reset-save` to wipe it. Tests set `GameState.persist = false` so they never touch it.

## Gotchas (learned the hard way)

- **`.tscn` `Transform3D(...)` is row-major**: `(x.x, y.x, z.x, x.y, y.y, z.y, x.z, y.z, z.z, origin)`. Hand-writing rotations column-wise inverts them. Yaw +90° is `Transform3D(0, 0, 1, 0, 1, 0, -1, 0, 0, ...)`. When unsure, check with `var_to_str(node.transform)` in a headless script.
- **Autoloads don't exist under `--script` mode.** Write tests as scenes (`extends Node`) instead.
- **Don't run `python3`.** It's the Windows Store stub and hangs. Use sed, perl, or awk.
- Collision toggles that use `set_deferred` run after anything set directly in the same frame. `Kart.stow()` and `summon()` both defer, so a stow and summon in the same frame land in order.
- `CharacterBody3D` can't walk up steps; use ramps or hop-up blocks. The floor limit is 45°, so the dino neck (35°) is walkable.
- **Physics interpolation is on.**
  - Move 3D things in `_physics_process`.
  - Tweens on 3D nodes use `TWEEN_PROCESS_PHYSICS`.
  - Call `reset_physics_interpolation()` after teleports.
- When testing, watch that scripted drives don't run off level edges or park near "far" test spots. Most test "failures" so far were test-setup mistakes.

## Architecture cheat sheet

- **Autoloads:**
  - `ScreenFader`: `fade_through(callable)`, used by respawn and kart reset.
  - `GameState`: balls, opened gates, and race trophies, a `balls_changed` signal, and a JSON save. Race rewards use `collect()` with ids like `race:dino_loop:win`, so they only pay once.
  - `Travel`: `start_race(scene, back_at, back_yaw)` and `finish_race()`. Fades and changes scene, and `take_arrival()` tells the overworld where to put Pip, already driving. Tests set `record_only`.
- **Physics layers:** 1 = world, 2 = player, 3 = kart (bit value 4). Pickups and gate triggers mask players and the kart (value 6). The pressure plate masks the kart only (4).
- **Render layer 2 = characters.** Blob-shadow decals use cull mask 1, so they don't draw on Pip or the kart.
- **`player/pip.tscn`** holds the walking `Player` (CharacterBody3D), the `Kart`, and the one real `Camera3D`. `pip.gd` switches modes with `kart_toggle` (X / E) and blends the camera between the two rigs.
- **`kart/kart.gd`:** an invisible frictionless, rotation-locked RigidBody ball does the physics, and the model follows it.
  - Grip swings velocity toward the heading; slip ≈ turn rate / grip.
  - `player_controlled`, `stow()` and `summon()` support parking.
  - `autopilot` (plus `autopilot_steer/throttle/drift`) drives it from script; `controls_locked` freezes the controls (race countdown); `place()` teleports it. Karts collide with each other (Ball mask 5).
- **Races (`race/`):** `race.gd` sits on the race scene root and holds countdown, laps, places, rubber-banding, results, and rewards, all `@export` tunables. Progress is measured along the racing line (`Path3D`) with `curve.get_closest_offset`; checkpoints are offsets on it, not trigger boxes. `AiRacer` spawns a recolored kart with its own driver model plus an `Autopilot`. Pip uses `stay_in_kart`. The track road and walls are `CSGPolygon3D`s extruded along the same line (`world/dino_loop_line.tres`).
- **`player/pip_model.tscn`** is Pip's look, reused on foot and seated in the kart.
- **Levels are composed from reusable scenes:**
  - `world/overworld.tscn` (main) = sky + Pip + `hub.tscn` + `dino_valley.tscn` + `sky_islands.tscn` + HUD.
  - `world/playground.tscn`, `test_level.tscn` and `kart_test.tscn` are focused test scenes built from `jump_course.tscn` and `kart_track.tscn`.
- **Sky pieces:** `bouncy_cloud` (an Area3D sized by `size`; it calls `Player.bounce()` or `Kart.launch()`), `hot_air_balloon` (a static basket you stand on), and `fall_zone` (calls `fall_out()` on Pip or the kart). `collectibles/path_balls.gd` lays balls along any Path3D. Roads and tracks are `CSGPolygon3D`s extruded along a Path3D whose curve lives in a `world/*_line.tres`.
- **Level pieces:** `collectibles/ball_group.gd` is a `@tool` that lays out lines, arcs and rings of balls. `world/props/` has `ball_gate`, `pressure_plate`, `cage` and `tree`. Hook a plate to a cage with a `[connection]` in the level scene.
- **Greybox look:** `common/greybox.gdshader`, a world-space grid for judging distances. Levels are CSG shapes with `use_collision`.
- Tunables are `@export` vars in groups with `##` doc comments, so Grant can tune them in the Inspector.

## Known gaps and ideas for later

- Nothing hints that the Dino Valley pressure plate needs the kart.
- Pip walks through a parked kart (no collision between them).
- There's no in-game way to reset progress (only `--reset-save`). A deliberate shortcut or a menu option fits Milestone 7.
- The mesa kart jump needs close to full speed; watch whether it's too hard.
- Auto-accelerate is off by default (Grant's call) and is available as a checkbox on the Kart.
- Rubber-banding is deliberately generous: an AI racer ahead of Pip always drives a bit slower than him, so a kid who keeps moving wins. For more challenge, raise `just_ahead_share` on the race root toward 1.0 or a little above.
- Hopper the frog is a placeholder third racer; Silas may want to name or recolor the racers.
- There's no "race again" button; you drive back through the arch.
- In the Cloud Circuit, the wobbliest test driver (13 m/s) finishes 2nd by about 3 m; every other speed wins. With no rails, watch how often Silas flies off; the edges are gold lines.
- Balloons don't bob up and down: the basket is safe ground, and respawning onto a moving basket could drop Pip inside it.
