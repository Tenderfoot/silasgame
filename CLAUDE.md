# Silas Game: notes for Claude

A cartoon 3D platformer / kart racer built in Godot 4.7 (GDScript) by Grant for his 6-year-old son **Silas**. Family project, just for fun, Windows only, controller-first. The plan and milestones are in [docs/DEV_PLAN.md](docs/DEV_PLAN.md); the README has controls, scenes, and how to run things.

## Where things stand

- **Done:** Milestones 0–5 plus Sky Islands, all merged to `main` and playtested by Silas.
  - on foot: run, jump, double jump
  - the Junker kart: drift and mini-turbo
  - hop in/out and summoning the kart
  - the hub and Dino Valley, with collectible balls and saved progress
  - Milestone 5, the first race: Dino Loop, 3 laps against Bramble, Zip, and Hopper, entered through the chequered arch at the end of the Dino Valley road.
  - Sky Islands (Grant asked for it before Milestone 6): a rainbow road climbs from the hub's east gate (50 balls) to floating islands with bouncy clouds, hot-air balloons, a sky castle, and the Cloud Circuit race (open edges, by request). Silas chose bouncy clouds, balloons, and a castle; he said no rainbow bridges between islands, so those are cloud bridges.
- **Merged to `main`, awaiting playtest:** the Toy Room, a giant bedroom through the hub's west gate (150 balls). Pip is tiny: a slinky throws him onto a trampoline bed, a bounce reaches the teddy's shelf, book piles are stairs to the desk, counting blocks (1 to 6) lead to a rainbow ball, and he can ride a toy train through a tunnel. There's also an orange kart ramp, and the Toy Track race (orange track, under the bed, over a big book). Grant picked the theme from a list; Silas hasn't weighed in yet.
- **Merged to `main`, awaiting playtest:** Pixel Land, a video-game world through the hub's south gate (220 balls). Pip walks into the screen of a giant arcade cabinet. Inside: gold bump blocks to jump into from below, a stepped pyramid, a ferry over a pixel pool, a lift, and a giant controller whose red button raises stairs. The Pixel Circuit race has a neon grid track. Grant asked for a video game theme; the details are defaults.
- **Merged to `main`, awaiting playtest:** the main menu and zone music. The game boots on Grant's menu picture (`assets/images/MenuBackground.png`) with big icon buttons and his menu theme (`assets/music/MenuTheme.wav`, looping). Start / Esc opens the same screen as a pause menu. Play carries on, a house button leaves a race (races only), and a power button quits. Each zone has its own song (Grant's `HubSong`, `DinoSong`, `SkySong`, `ToySong`, `PixelSong` in `assets/music`), crossfading at the hub gates; each race plays its zone's song.
- **Merged to `main`, awaiting playtest:** sound effects. Grant asked for the starred list: jump, double jump, landing, falling off and the reappear pop, the kart engine (pitch follows speed), summon poof, drift-level dings, boost, balls (a run climbs a scale), rainbow balls, gate opening, bounces, race countdown, and finish (a fanfare for 1st, a happy jingle for any other place). They're synthesized by `tools/make_sfx.gd` into `assets/sounds`.
- **Built, awaiting playtest:** the Crystal Caves finale (branch `crystal-caves`, off `main`), Grant's "final push". An elevator replaces the hub monument; it opens once all four gates are open and all four races are won (four cups above the door light up). It takes Pip, walking or driving, down to the Crystal Caves (its own scene): bouncy mushrooms up to a ledge, a glowing river with stepping stones, a raft and a bridge, a lift and a gliding platform up to a crystal pillar, and a mine train through a tunnel of balls. The arch at the far end starts the Crystal Cavern finale race, where crystal walls block half or the middle of the road. After it come the credits ("Made by Silas", per Grant, with Pip and the racers driving past), the first time Pip finishes and again whenever he wins. A fifth trophy sits on the elevator roof. The cave and race play Grant's `CaveSong`; the credits use the menu theme as a placeholder.
- **Next:** playtest the Toy Room, Pixel Land, the menu, music, sound effects, and the Crystal Caves, then finish 6 (particles and the unstarred sound effects), then 7 (playtest and Windows build).
- **The greybox look is final.** Grant decided the art will not change: no models, textures, toon shader, or art pass. Build new things in the same style (CSG shapes, the grid shader, primitive-built characters). One exception Grant asked for: the Crystal Caves river uses a cartoon water shader. Music is done: Grant made it with a music agent (one song per zone plus the menu theme), so Milestone 6 is down to particles and the unstarred sound effects (footsteps, hop in and out, tyre squeal, wall bonks, lap chimes, level props like the train and lift, menu clicks, ambience).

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
  - Zone 3 is the **Toy Room** (Grant's pick). Silas may want to change or add toys after playing it.
  - Zone 4 is **Pixel Land** (a video game world, Grant's pick). All four hub gates are now used.
  - Zone 5 is the **Crystal Caves** (Grant's pick), down the hub elevator, with the finale race (static walls to weave round) and the credits, which just say "Made by Silas".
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
godot --path . --resolution 1280x720 --write-movie out.png --fixed-fps 30 --quit-after 45 res://world/overworld.tscn -- --no-menu   # screenshot frames
```

- `tests/` holds scripted playtests: `player_movement_test`, `kart_drive_test`, `hop_test`, `hub_zone_test`, `race_test` (set `RACE_SCENE` to pick a track), `sky_test`, `toy_test`, `pixel_test`, `cave_test`, `menu_test`, `music_test`, and `sfx_test`. Each loads a level, presses inputs, and **prints measurements** (they don't assert).
  - Run them all after any gameplay change and compare the numbers: jump peak 2.29 / double 4.17, kart top speed 22, drift slip ~23°, boost 29.7, mesa jump lands. In `race_test`, Pip wins flat out (a lap at 22 m/s takes about 22.7 s on Dino Loop, 22.3 s on Toy Track) and after idling 15 s. On Dino Loop and Cloud Circuit the 17 and 13 m/s drivers end in photo finishes that can go either way (seen on `main` too, Oct 2026); the Toy Track wins at every speed, and the Pixel Circuit's 13 m/s driver ties for 1st. On the Crystal Cavern (546 m, laps about 23.7 s flat out), Pip wins flat out, at 17 m/s and after idling, with no resets (the autopilot steers round the walls); the 13 m/s driver ends in a photo finish that has gone both ways.
  - Add `--fixed-fps 60` and headless tests run about 9x faster than real time (`race_test` takes about 30 s). It works windowed with `SHOTS_DIR` too.
  - Under `--fixed-fps`, Jolt sometimes prints "exceeded the maximum number of jobs". It's intermittent and happens with or without new content, never at normal speed. `race_test` also leaks a little at exit because it frees race scenes mid-race. Both are harmless.
  - `sky_test` should show: rainbow road climb in about 21 s, Pip bounces 6 m and the kart 2.9 m, the balloon hop lands, the castle cloud reaches the tower top (60 m), and a fall comes back in under 2 s.
  - `toy_test` should show: the west gate opens at 150, the slinky throws Pip 7.4 m and onto the bed, the bed bounces him to about 12.5 m, he reaches the shelf (11 m), the desk (9 m), and the top block (12 m) with its rainbow, the train carries him about 36 m in 8 s without making the train his safe spot, and the train stops while he stands in front of it. The kart ramp peaks at 2.2 m. It saves screenshots too.
  - `pixel_test` should show: the south gate opens at 220, Pip walks through the cabinet, all 5 bump blocks pop (+14) and stay empty after a reload, the pyramid top (10 m) and its rainbow, the ferry carries him (never his safe spot) to the island, the pool fades him back in under 1 s, the lift reaches its platform (10 m), the red button raises the stairs and he climbs them, and the arch starts the Pixel Circuit.
  - `cave_test` should show: the hub elevator shut (Pip stops at its door) with 3 trophies, unlocked with 4 trophies and every gate open but not with the sky gate shut, then the door opens; walking in and driving in both trip to the caves (driving true/false); Pip arrives 10 m out of the cave elevator, on foot or driving; CaveSong; the small mushroom bounces him to about 7.9 m (+3 balls); the tall one gets him onto the ledge (10 m); he hops all three stepping stones to the north bank; the river fades him back in under 1 s; the raft carries him (never his safe spot); the lift reaches 10 m; the glider carries him to the pillar (+15 with the rainbow); the mine train carries him about 34 m in 8 s through the tunnel balls (+11) without becoming his safe spot; the arch starts the Crystal Cavern; the cave elevator goes back up and he arrives 10 m in front of the hub elevator, facing away; the credits parade moves, the title fades in, A is ignored before 4 s and ends them after. Run windowed with `SHOTS_DIR` it also saves screenshots, including the river (`5_river`, `6_raft`).
  - `menu_test` should show: no menu at test start, pausing freezes Pip (0 m) and the race countdown, the music plays then pauses, the play button (A) and B both carry on without Pip jumping, the house shows only in races and sends him back to the overworld.
  - `music_test` should show: HubSong at the start, each zone's song when Pip is moved there, HubSong again (carrying on, past 2 s), DinoSong while driving, the song paused under the menu and back at -8 dB after, and ToySong in the Toy Track race.
  - `sfx_test` should show: jump, land; jump, double_jump, land; 5 balls climbing (1.00 to 1.50); rainbow; fall, pop; poof; engine pitch 0.70 at rest, 1.60 at 22 m/s, about 2.05 boosting; drift_ding, drift_ding@1.26, boost; no engine after hopping out; bounce; gate; poof then beep x3, go; no AI engines; win, finish. Its ball pitches chain more than in play, because the run window is wall-clock time.
  - `sky_test` has one kart reset near the top of the rainbow road (at 20.7 s); it happens on `main` too.
  - `hop_test` and `hub_zone_test` also save screenshots when run windowed with `SHOTS_DIR=<dir>` set. **Look at screenshots** for anything visual; several bugs were only caught that way.
- `tests/` is excluded from exports. Export templates are **not installed yet** (Editor → Manage Export Templates), so `builds/` is empty. The Windows export preset outputs `builds/windows/SilasGame.exe`.
- The save file is `%APPDATA%\Godot\app_userdata\Silas Game\save.json`. Run with `-- --reset-save` to wipe it. Tests set `GameState.persist = false` so they never touch it.

## Gotchas (learned the hard way)

- **`.tscn` `Transform3D(...)` is row-major**: `(x.x, y.x, z.x, x.y, y.y, z.y, x.z, y.z, z.z, origin)`. Hand-writing rotations column-wise inverts them. Yaw +90° is `Transform3D(0, 0, 1, 0, 1, 0, -1, 0, 0, ...)`. When unsure, check with `var_to_str(node.transform)` in a headless script.
- **Godot's default `ui_accept` / `ui_cancel` have no controller buttons.** `project.godot` overrides them to add A and B. Test nodes that set `PROCESS_MODE_ALWAYS` must set the level they add to `PAUSABLE`, or it ignores the pause.
- **Autoloads don't exist under `--script` mode.** Write tests as scenes (`extends Node`) instead.
- **Don't run `python3`.** It's the Windows Store stub and hangs. Use sed, perl, or awk.
- **Moving floors are never safe ground.** `Player._update_safe_position` skips any frame where Pip touches an `AnimatableBody3D`, and its ground rays ignore them too, so a respawn can't put Pip where a train car or platform used to be. Keep anything Pip rides an `AnimatableBody3D` moved in `_physics_process` (with `sync_to_physics`), so he gets carried.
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
  - `Travel`: `start_race(scene, back_at, back_yaw)` and `finish_race()`. Fades and changes scene, and `take_arrival()` tells the overworld where to put Pip, already driving. `go_to(scene, arrival)` is the elevator trip (arrival `{"elevator": true, "driving": bool}`), and `play_credits(scene)` shows the credits before the trip back (the credits scene calls `finish_race()`). `world/overworld.gd` handles arrivals for the overworld and the caves (it also plays its `music`, if set). Tests set `record_only`.
- **Physics layers:** 1 = world, 2 = player, 3 = kart (bit value 4). Pickups and gate triggers mask players and the kart (value 6). The pressure plate masks the kart only (4).
- **Render layer 2 = characters.** Blob-shadow decals use cull mask 1, so they don't draw on Pip or the kart.
- **Menu (`ui/main_menu.tscn`, autoload `MainMenu`):** a `PROCESS_MODE_ALWAYS` CanvasLayer (layer 110, above the fader) that pauses the tree. It opens at boot only when the current scene is the main scene (so not in tests or F6), and never with `-- --no-menu`. It closes by fading first, then unpausing, so the A press doesn't also jump. Buttons are `ui/menu_icon_button.gd` (icons drawn in `_draw`). Races join the `race` group so the menu knows to show the house. The race's countdown and results timers respect pause.
- **Music (`common/music.gd`, autoload `Music`, after `MainMenu`):** `play(stream)` crossfades between two players, each song resumes where it left off, and it fades out and pauses while the menu is open. In the overworld, `world/zone_music.gd` (`ZoneMusic`) checks every 0.25 s which `MusicZone` box (`world/props/music_zone.gd`, children of `ZoneMusic` in `overworld.tscn`) holds Pip or his kart, else plays the hub song. Races set `music` on the race root. Songs are WAVs imported with `edit/loop_mode=2` (loop forward); new songs need that set in their `.import`.
- **Sound effects (`common/sfx.gd`, autoload `Sfx`):** `Sfx.play(name, pitch, gain_db)` plays `assets/sounds/<name>.wav` from a pool of 12 players, with per-sound volume `TRIMS`; `play_ball()` handles the climbing ball run. Sounds pause with the game. The WAVs come from `tools/make_sfx.gd` (run it with `--script`, then `--import`; it overwrites them all). To swap one for a better file, drop in a WAV with the same name and stop rerunning the generator, or delete that line from it. The kart engine is an `Engine` AudioStreamPlayer that `kart.gd` creates; only karts with `makes_sounds` (Pip's, not the AI's) make sounds. `engine.wav` loops via `edit/loop_mode=2` in its `.import`.
- **`player/pip.tscn`** holds the walking `Player` (CharacterBody3D), the `Kart`, and the one real `Camera3D`. `pip.gd` switches modes with `kart_toggle` (X / E) and blends the camera between the two rigs.
- **`kart/kart.gd`:** an invisible frictionless, rotation-locked RigidBody ball does the physics, and the model follows it.
  - Grip swings velocity toward the heading; slip ≈ turn rate / grip.
  - `player_controlled`, `stow()` and `summon()` support parking.
  - `autopilot` (plus `autopilot_steer/throttle/drift`) drives it from script; `controls_locked` freezes the controls (race countdown); `place()` teleports it. Karts collide with each other (Ball mask 5).
- **Races (`race/`):** `race.gd` sits on the race scene root and holds countdown, laps, places, rubber-banding, results, and rewards, all `@export` tunables. Progress is measured along the racing line (`Path3D`) with `curve.get_closest_offset`; checkpoints are offsets on it, not trigger boxes. `AiRacer` spawns a recolored kart with its own driver model plus an `Autopilot`. Pip uses `stay_in_kart`. The track road and walls are `CSGPolygon3D`s extruded along the same line (`world/dino_loop_line.tres`). `race/track_wall.gd` (`TrackWall`, a `@tool`) is a crystal wall placed on the line by `at` (meters) and `side` (left, middle, right); it registers itself as metadata on the line's Path3D, and `Autopilot.dodge_lane()` steers every autopilot (AI, Pip in tests, the victory lap) into the open lane from `approach` meters before it. A race root with `credits_scene` set plays the credits after the results (first finish, or any win).
- **`player/pip_model.tscn`** is Pip's look, reused on foot and seated in the kart.
- **Levels are composed from reusable scenes:**
  - `world/overworld.tscn` (main) = sky + Pip + `hub.tscn` + `dino_valley.tscn` + `sky_islands.tscn` + `toy_room.tscn` + `pixel_land.tscn` + HUD.
  - `world/crystal_caves.tscn` is its own scene (same `overworld.gd`, its own Pip, HUD and dark `WorldEnvironment`), reached by the elevator. Ball ids are node paths, so its balls are separate from the overworld's.
  - `ui/credits.tscn` (`ui/credits.gd`): four `AiRacer`s drive along a straight line while the camera follows; it must call `make_current()` on its camera after the karts spawn, because each kart brings a camera.
  - `world/playground.tscn`, `test_level.tscn` and `kart_test.tscn` are focused test scenes built from `jump_course.tscn` and `kart_track.tscn`.
- **Sky pieces:** `bouncy_cloud` (an Area3D sized by `size`; it calls `Player.bounce()` or `Kart.launch()`), `hot_air_balloon` (a static basket you stand on), and `fall_zone` (calls `fall_out()` on Pip or the kart). `collectibles/path_balls.gd` lays balls along any Path3D. Roads and tracks are `CSGPolygon3D`s extruded along a Path3D whose curve lives in a `world/*_line.tres`.
- **Toy pieces (`world/props/`):** `bouncer` (an invisible bouncy Area3D sized by `size`, used on the bed and inside `toy_spring`), `toy_spring` (the slinky), `block_stack` and `book_pile` (`@tool` stacks with one collision box; blocks show their count), and `toy_train` (a `@tool` that lays rails and sleepers along a Path3D and moves `AnimatableBody3D` cars along it; a bumper area in front of the engine makes it wait for Pip or a kart he's driving). The race scene reuses the train on a moved Path3D.
- **Pixel pieces (`world/props/`):** `bump_block` (a gold block with a hidden `Ball` child; its underside Area3D pops and collects the ball when Pip rises into it, and the block shows empty if the ball is already in the save), `moving_platform` (a `@tool` `AnimatableBody3D` that eases back and forth by `travel` every `period`; its origin is the top), and `rising_blocks` (CSGBox3D children hidden underground until `rise()`, hooked to a `pressure_plate` with a `[connection]`). The controller's plate overrides its `Area3D` mask to 6 so Pip on foot can press it.
- **Cave pieces (`world/props/`):** `elevator` (a `@tool` that builds its own shaft, door and cups; door faces +Z; `required_trophies`, `gates`, `destination`, `roof_trophy`; one per scene, found through the `elevator` group), `crystal_cluster` (`@tool` glowing hexagonal crystals, optional light, solid or not; flip it upside down for the ceiling), and `bouncy_mushroom` (a `@tool` cap with a `Bouncer` on top). `toy_train` now takes `car_colors` and `engine_color` (the mine train).
- **Level pieces:** `collectibles/ball_group.gd` is a `@tool` that lays out lines, arcs and rings of balls. `world/props/` has `ball_gate`, `pressure_plate`, `cage` and `tree`. Hook a plate to a cage with a `[connection]` in the level scene.
- **Greybox look:** `common/greybox.gdshader`, a world-space grid for judging distances. Levels are CSG shapes with `use_collision`.
- **Water (`common/water.gdshader`):** cartoon water with gentle waves, ripple lines drifting with `flow`, and foam wherever the water meets something (it reads the depth buffer, so it is transparent). Put it on a subdivided `PlaneMesh` (about 1 m per square) that isn't rotated or scaled. Used on the Crystal Caves river, which sits at y = -0.85 so the raft's bottom dips into it; it could also go on Pixel Land's pool.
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
- The Toy Track race uses more generous rubber-banding than the others (`just_ahead_share` 0.92, `far_ahead_share` 0.72 on its race root), because at the default 0.97 the 13 m/s and idle-then-20 drivers came 2nd.
- The teddy's shelf is reached by bouncing on the bed then double jumping toward it. The test lands near the front edge; if Silas finds it hard, lower the shelf or raise the bed's `pip_bounce_speed` (17).
- The bed bounces on every landing, so Pip can't stand still on it (only on the pillow strip at the head end).
- Karts can't ride the train (they're a ball under the hood), and an empty parked kart on the track just gets nudged along.
- Moving platforms and lifts carry Pip but not the kart. Leave less than about 0.4 m between a platform and the ground it meets, or walking across drops Pip into the gap.
- The kart can't press the controller's red button (it's up on the controller, a 1 m step). The rising stairs and the pressure plates aren't saved, so after a reload the button needs pressing again.
- The hub elevator only checks trophies and gates, not balls. Winning all four races needs all four gates anyway. Its door rises behind Pip with no collision, so it can't shove him.
- The credits play the first time Pip finishes the finale (any place) and on every win after; there's no way to watch them from the menu. They use `MenuTheme` until Grant makes a credits song (set `music` on `ui/credits.tscn`).
- A stepping-stone ball can be missed by landing off-centre; the cave ledge landing is near its edge in the test (the tall mushroom is the way up).
- The race walls just stop a kart (no spin-out). Rubber-banding on the Crystal Cavern uses the generous Toy Track values (0.92 / 0.72).
