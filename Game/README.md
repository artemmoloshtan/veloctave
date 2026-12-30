# veloctave · Level 01 Dimension

[Patch notes](PATCH_NOTES.md) · veloctave is a racing game built around music. Dimension runs for 14.9 km above the cloud sea. Fly C01 M04 in Race against three holographic opponents or in Time Trial against your personal best. Music by Creo.

## Open and play

1. Open Godot (4.5 or newer), choose **Import**, and select `Game/project.godot`. The first import takes a few seconds.
2. Press **F5**. You land on the main menu. **Race** opens the race briefing, where you pick **Race** (against the three holograms) or **Time Trial**, then **Start race**.

Settings, best times and the time-trial hologram are saved between sessions, on a Mac in `~/Library/Application Support/veloctave`.

### Builds (Mac app for Apple Silicon, Linux, Windows)

Double-click `Build_veloctave.command` in the project folder. It exports `Builds/veloctave.app` (arm64, macOS 11 or newer, Retina, Games category with Game Mode), checks its signature, also exports Linux (`Builds/linux/`) and Windows (`Builds/windows/`) builds, and packs a zip of each for a GitHub release.

The app is signed ad hoc, not with an Apple Developer ID, and is not notarised. Downloaded from the internet, macOS will refuse to open it the first time. To open it: try to open it once, then go to **System Settings > Privacy & Security** and click **Open Anyway**. On macOS 14 and older, right-click the app and choose **Open** instead. Notarising needs a paid Apple Developer account.

In the app: the pointer hides while you race, switching to another app pauses the race, Cmd+Q quits, and full screen works from the green window button or F (the setting follows whichever you use).

## More pages

| Page | Contents |
|---|---|
| [Controls](../docs/controls.md) | Every key, and how the driving works |
| [Design](../docs/design.md) | The race bar by bar, opponents, scenery, edge field, effects, screens and settings |
| [Models](../docs/models.md) | Every model, where it stands and its triangle counts |
| [Sound](../docs/sound.md) | Engine, effects and how they are made |
| [Physics](../docs/physics.md) | Handling, flight, collisions and the track |
| [Performance](../docs/performance.md) | Measurements, the overlay and the benchmark |

## Tuning

Everything is in `data/level01_dimension.json`. Positions can be metres or `{"segment": name, "at": 0..1}`.

- `track.segments`: road pieces. Types: road (`turn`, `climb`, `bank_extra`, `tunnel`, unused for now), `ramp` (a curved kicker), `gap` (a jump), `loop` (`radius`, `lateral` offset), `twist` (a corkscrew, `roll` degrees).
- `handling`: speed, grip (`grip_accel`, `max_yaw_rate`, `lateral_grip`), brake (`brake_decel`, `brake_grip_bonus`), hover spring and damping, gravity and slope effect, landings, wreck threshold, edge restitution and friction, steering torque, hull, pads.
- `rival`: settings shared by all opponents (cruise speed, grip, braking, `line_overrides`, `speed_caps`).
- `opponents`: `collide` (false = holograms) and the `list` of opponents, each overriding the shared settings: `name`, `color`, `start_gap`, `cruise_speed`, `grip`, `accel`, `decel`, `line_error`, `lane`. Pro keeps the inside-defence override and is the `duel` opponent used for the bend statistics.
- `cues` and `cue_roles`: song events and which visual change each one triggers.
- `boost_pads`, `checkpoints`, `sector`.

## Automated playtests

`scripts/bot_driver.gd` is a test pilot using the same inputs as a player. From the `Game` folder:

```
/Applications/Godot.app/Contents/MacOS/Godot --headless --fixed-fps 120 --path . -- --autotest=racing
```

Strategies: `racing`, `inside`, `outside`, `middle`, `noboost`, `scrape`, `stop`, `restart`, plus `walltest` and `headon` for collisions and `--uitest` for the menus. Add `--trial`, `--eager` (boost whenever ready) or `--set=rival.cruise_speed=90`. `--boom=6` blows the craft up at 6 s to check the explosion. `--mutemusic` silences the song to listen to the effects alone (with Godot's `--write-movie clip.avi` it records them). Each run prints one `REPORT` line in JSON.

Results on 18 December 2026 (after the sharper corners and the city grid), with the standing start, the Fast Fusion physics, the adapted track and three hologram opponents (the pilot is cautious and less precise than a person). "Brake" and "lift" are the seconds the pilot spent braking or off the throttle when not boosting. The standing start costs about 2.3 s against the old rolling start.

| Run | You | Place | Notes |
|---|---:|---:|---|
| Racing line | 2:43.12 | 2nd | Ace 2:41.57, Pro 2:49.40, Rookie 2:58.05. Brake 0 s, lift 0.3 s (only after a boost into a tight corner), no edge contact |
| No boosting | 2:43.64 | 2nd | Brake 0 s, lift 0 s: every corner flat out |
| Boost whenever ready | 2:41.25 | 1st | Brake 0 s; boosting into corners costs 0.4 s of lifting and 4 light edge touches |
| Time trial | 2:43.52 | | |
| Edge hit before the drop | 2:43.33 | 2nd | One hard hit, then light touches that bounce off the field; no wreck |
| Stopped 45 s | 3:29.57 | 4th | Sky changes on the same beats while stopped |
| Restart at 50 s | 2:43.12 | | Music, cues, sky, energy, hull, grid and all craft reset |

## Known limitations

- The opponents are holograms, so passing is not yet a physical fight; the solid version is one setting away.
- The sounds are synthesized by `tools/make_sfx.py`, not recorded, and were balanced without listening on your speakers; levels are in `LEVEL` at the top of `scripts/sfx.gd`.
- Check the projected signs, shaded moss and motion blur on target hardware. The most recent automated tests ran headlessly.
- None of the models is formally approved for production in the design doc yet (only C01 M04 is); they are in at Artem's request.
- Model frame cost on the Mac GPU is not measured yet. The near band draws full LOD0 within 260 m; if frame time suffers, the first thing to try is LOD1 in the near band.
- The pod GLB is an unoptimised export of M04 (about 17,000 faces, no LODs), drawn four times in a race (you and three holograms; the holograms skip the cockpit and engine internals). Physics still uses the M02 footprint (2.80 m half-length); M04 is 4.74 m long, so the collision box reaches about 0.4 m past its nose.
- Benchmarks so far are debug runs from the project on one Mac. An exported release build will be somewhat faster.
- The test pilot cannot judge feel. Steering, grip, camera motion and opponent pace need a human pass.
- The Fast Fusion reference video did not arrive, only a still, so the camera, thrusters and blur follow that still and Fast Fusion's general style.
- Best times and the time-trial hologram saved before this version come from the old physics and track.
- The interface was checked in software-rendered screenshots at 1280×720 and 1920×1080 only, not on the Mac.
- The cloud sea and effects were checked in software-rendered screenshots only. Their cost on the Mac GPU is not measured yet; the benchmark sweep includes runs without them.
