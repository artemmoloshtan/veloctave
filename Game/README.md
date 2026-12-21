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

## Controls

| Action | Key |
|---|---|
| Steer | A / D or ← / → |
| Accelerate (always on by default) | W or ↑ |
| Brake | S or ↓ |
| Boost (spends one charge) | Space |
| Skip the countdown | Enter |
| Pause | Esc |
| Restart | R |
| Music on / off | M |
| Performance overlay | P |
| Debug readout | I |
| Audio offset | [ and ] |
| Fullscreen | F |

Menus work with the mouse or arrows + Enter (Esc to go back); ← / → switch tabs and change settings, H opens the controls page from the main menu or pause. Enter skips the countdown. Before every race a pilot guide explains the race and lists the keys. M turns the music on and off and P the performance overlay, on any screen (menus, pause, settings, countdown, race, results). I shows the debug readout, [ and ] shift the audio offset, F switches fullscreen. The game uses letter keys only, no F-keys.

**Driving.** After Fast Fusion: the pod accelerates by itself (Settings › Controls › *Auto accelerate*; off means hold W), A and D steer, S brakes. There is no jump, no airbrake and no colour switching. Every corner can be taken flat out on the racing line as long as you are not boosting: wide in, clip the inside, wide out. Boosting into a tight corner, or a bad line, needs a dab of S, which also tightens the turn a little. S brakes at about 4 g. You start with both boosts ready (two is the most you can hold). Clean driving above 250 km/h refills the boost meter. Cyan chevron pads give a short speed burst. Magenta edges mark magnetic road (loops and corkscrews) that holds you on upside down.

## Interface (R03)

Built from the design doc's *Dimension · Interface R03* plan and the studio preview (`Art/Dimension/Preview_R01`). Everything is drawn in code in the mockup's 1600 × 900 layout and scaled to the window; left-hand elements stay left and right-hand elements right on wider screens.

| Screen | What it shows |
|---|---|
| Main menu | Live scene: the pod idles on a straight in the Outlands with the sunset ahead, the camera drifting slowly behind it, while the menu loop plays. *veloctave* title (vel white, octave amber; the app icon is `icon.png` / `icon.icns`, from `Art/veloctave-chase.png`), Race, Hangar, Settings, Credits, Quit. The selected item takes the amber engine colour. |
| Race briefing | On the plain dark-blue background: Dimension / Creo / 115 BPM, Race and Time Trial as boxed tab buttons, distance, rivals, best time, route, tips, and on the right the course map: the real track seen from above at an angle, its climbs and drops raised, amber through the city and cyan in the Outlands, with start, finish and the 10 checkpoints. |
| Hangar | The camera moves in close on the pod. Drag with the mouse or hold ◀ ▶ to turn it; it turns slowly by itself after a few seconds. Player tab: length, width, height, top speed, boost charges, hull. Rivals tab (Tab): ▲ ▼ or a click picks Rookie, Pro or Ace, whose hologram replaces the pod, with top speed, grip, acceleration, line precision and start gap. |
| Countdown | A small panel high in the centre: grid position, 3-2-1, five lights, Enter to skip. It lasts six beats of the song. The music fades in muffled and quiet under it from bar 1 and the engines wind up; on green the song starts from the top at full volume. |
| Race HUD | Position and gap (upper left), race time and pause hint (upper right), zone name, distance and checkpoints across the top, hull (lower left), and the speedometer (lower right): three digits with unlit leading zeros drawn as outlines, BOOST / AIR status lights, a 44-segment slanted bar to 420 km/h whose last stretch (boost-only speeds) is amber, and the two charge segments. There are no text pop-ups and no minimap; the only centre notice is WRONG WAY. After the line every craft brakes gently along a 1.1 km run-out and stops in its grid slot, two abreast in 12 m rows as at the start. |
| Pause | Resume, Restart, Settings, Main menu over the frozen race. |
| Settings | Tabs: Display, Graphics, Sound, Controls. Alternating row tones on a plain background; the selected row's name and what it does appear in a panel on the right, so nothing overlaps the list or the key hints. |
| Controls | Every key used while racing, on a plain background. |
| Pilot guide | Shown before every race: how the pod, boost, pads, edge fields, track and rivals work, and the race keys. |
| Credits | A game by artemmoloshtan (with a link to github.com/artemmoloshtan); music (Dimension by Creo, CC BY 4.0), sound, fonts and engine, with links to Creo and the CC BY 4.0 licence. **Licences** opens a scrolling page with every notice the game has to carry: the OFL font licences, Godot's MIT licence and its third-party components with their licence texts (read from the engine itself, so they always match the build). |
| Results | Place, finish time, change from your previous best, and every racer with the gap to you. Time trial shows checkpoint splits instead. |

Readability: soft dark patches sit behind each HUD group and all HUD text has a dark outline, so labels hold up over bright rings, cloud tops and the day sky. Steady lights also stops the charge pulse. Settings, controls, credits and the briefing are opaque and switch 3D rendering off; their artwork is anchored right with its left edge blended into the page, so nothing is cut off at any window shape.

**Menu music** (`audio/menu_loop.ogg`, source `tools/menu_loop.py`): an original 38 s loop at 100 BPM in F minor, written for the game. Pads first, then a half-time kick, clap and plucked arpeggio with an echo from bar 5, swung hats from bar 9; it plays on the Music bus, so the music volume setting applies.

Fonts: Barlow Condensed Bold Italic, Barlow and Courier Prime (SIL Open Font License) stand in for the mockup's Arial Narrow and Courier New, which can't be shipped. Art in `ui/` is from the approved preview set.

## What happens in a race

The course follows the song. Distances are at the 82.5 m/s reference pace; a good run is about 8% ahead of it.

| Bars | Song time | Distance | Section |
|---|---:|---:|---|
| 1–8 | 0:00 | 0 m | Standing start from the back row of the grid behind the start gate (two-wide rows, 12 m apart): everyone hovers in place through the countdown and launches on the green light. Opening corners and chicane. Amber lamps count beats in fours. |
| 9–16 | 0:17 | 1.4 km | Climbing S-bends, **jump 1**, a hairpin. Eight distant towers light up one per bar. |
| 17–24 | 0:33 | 2.8 km | Sweepers down to the **main left bend**. Pro defends the inside; hug the inside edge or go wide. The sky darkens on the riser. |
| 25 drop | 0:50 | 4.1 km | **The sky flips from dusk to day**, wherever you are. Tight right, S-bend, **loop 1**. |
| 33–40 | 1:07 | 5.5 km | Three open bends (the tunnels are removed for now), a climbing sweeper. |
| 41–48 | 1:23 | 6.9 km | **Corkscrew**, fast S-bends, chicane. |
| 49–56 | 1:40 | 8.3 km | **Jump 2**, the big one (about 17 m of air), then a banked left and a right. |
| 57–64 | 1:57 | 9.6 km | Breakdown: long open sweepers, sunset light. Riser into **loop 2**. |
| 65 drop 2 | 2:14 | 11.0 km | **Neon night**: second sky change on the drop. Hairpin, chicane, **jump 3**, two tight bends, **corkscrew 2**. |
| 81–88 | 2:47 | 13.8 km | The opening corners return, a short final straight, finish at bar 88. |

## Environment

The track floats over a cloud sea with no supports. The scenery and track furniture are the Batch 01, signal, gate and environment models from Blender (see *Models* below).

- **Cloud sea** (`scripts/cloud_volume.gdshader`). A volumetric layer of billowing cloud, 85 m deep, after the Ocarina of Time remake ground fog but scaled up and not interactive. The cloud tops are a height field built from three sizes of noise (banks, billows, puffs); a fourth, very large noise slowly warps them so the billows drift and swirl. A plane at the top of the layer marches each view ray down through it: big steps through clear air, short lit steps inside the cloud. Lighting is stylised and cheap: cloud found along the sun direction casts shadow, lower cloud is darker, thin edges catch more light, and the tops glow when you look towards the sun. Scenery standing in the clouds is fogged correctly because the march stops at it. A darker floor shows through the gaps. Colours follow the sky palette, the tops brighten briefly on both drops, and the sea melts into the horizon from 3.5 km. With *Volumetric clouds* off you get the old flat plane and wisps.
The two biomes follow `Dimension_Review_01.html` and never mix: every piece takes the biome of the nearest stretch of road (`world_fx.gd`, *biomes*), and the nearer rows keep 300–1500 m from the other biome's road, so no tower stands among the fins and no fin among the towers, even where the course doubles back.

- **City** (opening and closing districts, 0–5.85 km and 13.75 km to the finish). One street grid: square lots 150 m apart with 34 m streets, every building square to the grid, out to 1.7 km from the road (sparser beyond 650 m). Each city section has a downtown at the middle of its stretch of road: no building stands less than 85 m above the road beside it (the upper half of the earlier heights, whose median was 81 m). You enter among the lowest towers, 85–135 m above the deck, and they climb towards the centre to 260–360 m, where P10 split towers and P24 notched towers join the P03 glass towers. P21 setback towers take about a third of the glass lots outside downtown, and P08 terraced blocks, raised to the same minimum, fill some outer lots. A lot in the road's path stays empty. `--envcheck` reports the lowest, median and highest building above the deck and counts any below 85 m. The P05 skyline stands only beyond the city ends of the course.
- **Tower glass** (`scenery.gdshaderinc`, style 1). Dark tinted glass with rooms behind it instead of a mirror. Each pane looks into a simple box room (back wall, ceiling, floor, sides) that shifts with the view, so the building reads as deep and lit from inside. A few rooms are lit warm, more downtown and on the second drop, some with blinds. The glass itself is non-metallic and very smooth, so it shows a soft sky reflection and a small sun glint at grazing angles only. Window detail fades into an even average once a pane gets smaller than a few pixels, so distant towers do not shimmer. No reflection probes or extra passes.
- **Outlands** (6.0–13.7 km). P02 basalt fins rise beside the deck. From the second row out, some fins become P20 split fins and P23 fans; P22 riven spines stand alone farther out. P07 moss forms scattered violet patches on shaded ledges. Low relief fades out from 104 to 185 m, leaving a faint surface pattern that fades between 180 and 480 m. Low detail uses the material alone. More fins behind, distant ridges only on the Outlands side. Basalt (style 2) is lavender in uneven strata, peach on the faces turned to the sun. The P01 observatory stands ahead at the end of a long straight and the P06 arch beside a later one. The P09 ringed planet hangs in the Outlands sky and fades in as you enter. The air turns into a heavy lavender haze (denser fog, more height fog) and back to a lighter mist in the city.
- The torus ring and the global ring of fins and skyline are gone. The eight towers that light up one per bar after the build are P10 split towers whose lanterns carry the light.
- Scenery bases disappear into cloud. Use `--envcheck=6` to check the gap from the road edge and `--script res://tools/dimension_asset_check.gd` to verify both gates and the moss bindings.
- **Distance management** (`scripts/scenery.gd`). Each piece is placed in a distance band: near (0 to 260 m, casts shadows, full detail), mid (260 m to 1.05 km), far (1.05 to 3 km, simpler shapes) and horizon (beyond 3 km, outlines only). Pieces are grouped per band into 200 to 1600 m cells, one draw per cell and shape. Each piece switches band on its own distance, in the shader (`lod_range`, global `lod_eye`), so a whole cell never pops in at once and no gap opens between bands. Mid and far cross-fade over 100 m with a screen-door dither (`scenery_fade.gdshader`). Node visibility ranges are only a padded coarse cull. Lamps and small details sit in a 1.2 km detail band. Layer names (clouds, volume, wisps, towers, fins, ridges, lamps, markers, landmarks, signs) can be switched off for tests.
- Layout lives in `environment_test` in `data/level01_dimension.json` (zones, spacing, distances from the road, seed).

## Models

`models/Active` holds the game exports. `scripts/asset_lib.gd` loads those GLBs. The projected signs use `gate_projection.gdshader`. The P02 rock surfaces use `scenery.gdshader` across three detail levels. Retired models live only in `Art` now. See the [patch notes](PATCH_NOTES.md) for the register.

| ID | Model | Where | Triangles (LOD0 / LOD1 / LOD2) |
|---|---|---|---:|
| C01 | Pod M04 | You, and the opponents as holograms | 17,270 |
| R04 | Corner marker | Outside of tight turns, mirrored for right turns, 1.6× | 8,852 |
| R05 | Beat light | On the deck shoulder outside each field wall, one pair per beat; the amber lens pulses in fours, 1.5× | 6,236 |
| R06 | Energy strip bay | Not used (the charge strip was removed on 20 December) | 4,472 |
| R07 | Start pylons | Cyan projected arrows and five synchronised countdown lamps | 1,232 |
| R08 | Finish pylons | Continuous four-row amber chequers | 1,318 |
| P01 | Outlands observatory | One, ahead of an Outlands straight | 6,342 / 1,918 / 852 |
| P02 | Tilted basalt fin | Outlands and its horizon | 6,824 / 1,390 / 360 |
| P03 | Glass tower | City | 6,602 / 828 / 90 |
| P05 | Distant skyline | Beyond the city ends, 2.4–4.8 km out | 2,232 / 996 (mid, far) |
| P06 | Basalt arch | One, Outlands | 13,350 / 3,316 / 150 |
| P07 | Violet moss | Shared with near P02 on high detail | 8,370 / 0 / 0 |
| P08 | Terraced block | City, low | 12,276 / 400 / 84 |
| P10 | Split tower | City, and the eight build-up markers | 5,520 / 328 / 112 |
| P20 | Split fin | Outlands, second row out (about 5% of fins) | |
| P21 | Setback tower | City, mid-rise ring and outskirts (about a third of glass lots there) | |
| P22 | Riven basalt | Outlands, far rows, isolated | 2,574 / 780 / 78 |
| P23 | Basalt fan | Outlands, second row and beyond | 4,290 / 1,300 / 130 |
| P24 | Notched tower | City downtown (about a third of glass lots there) | 2,128 / 672 / 224 |

Also used: P09 (the approved planet artwork, `ui/p09.png`) as a sky billboard in the Outlands.

Not used: C02 (pearl and red livery), because the opponents are holograms as you asked; R01, R02 and R03 as meshes (the design doc's runtime plan keeps the deck in the road shader, which has the R01 slate deck, 12 m panel seams, twin cyan edge lines and small amber lights at each panel joint). The edges are open (R03-B, below); the R03 rail is not placed.

## Open edge with reactive field (R03-B)

Built from the design doc's R03-B notes and `R03B_Contact_M01.mp4` (`scripts/edge_field.gd`, `edge_field.gdshader`). The deck has no solid wall: the outer cyan line (brighter and wider now) sits on the collision limit and the inner one runs 0.5 m inboard.

- **Always visible.** A low cyan curtain, 0.45 m high with a bright root line, stands on both edges along the whole course, so the limit reads far down the road. None over gaps.

- **Approaching.** Within 2.2 m of the edge the near side rises to 1.4 m and brightens, about 12 m long and fading at both ends. It follows the hull.
- **Impact and bounce.** A cyan-white flash at the contact point, and the sheet bounces: it kicks outward (15 cm on a scrape, up to 60 cm on a hard hit) and jumps up, springs back and forth a few times and settles in about 0.9 s, while a ripple runs away along the edge in both directions at 22 m/s. The impact stays where it happened while you pull away. The pod bounces too: a glancing touch pushes you back off the edge at up to 3 m/s (`edge_push`) instead of letting you grind along it; hard hits keep their old response.
- **Sliding.** A restrained glow while you rub the edge. A fresh flash needs you to pull away first.
- *Steady lights* softens the flash; *Reduced motion* removes the springing and the ripple. Clearance comes from the four corners of the hull in `_collide_walls`; only the edge triggers the field, not landings or opponents.

## Graphics settings

Settings has: render scale (3D only, 50 to 100%), shadows, scenery detail (high drops the near-detail band when off), volumetric clouds (the most expensive effect; off falls back to the flat sea), motion blur and the performance overlay. A fourth tab, Controls, has *Auto accelerate* and opens the control layout.

## Sound

All effects are synthesized for the game by `tools/make_sfx.py` (no samples; `python3 tools/make_sfx.py` rebuilds `audio/sfx/`, needs numpy, scipy and ffmpeg). `scripts/sfx.gd` mixes them. The approach follows WipEout Omega's engine design (loops rendered at fixed speeds and crossfaded, with EQ, distortion, tremolo and reverb driven by the game), F-Zero's turbine scream and Redout's layering. Tonal sounds are in B minor, the key of "Dimension".

- **Engine.** Six loops rendered at 0, 25, 50, 75, 100 and 125 % of top speed (`engine_v0`…`engine_v5`, fundamentals in `engine_layers.json`). The two nearest the engine speed play together with an equal-power crossfade, bent to one pitch curve, so the sound changes character with speed instead of one loop being stretched. Each loop has two slightly detuned engines (left and right), an anti-grav hover hum that "wubs" when slow and settles at speed, a growl that opens up while you accelerate, a turbine whine and jet noise. Above about half of top speed the pitch climbs slowly, the whine fades out and the growl turns smooth and dark under a deep jet roar, so there is no high hum and no buzzing rumble at speed. Engine speed spools with inertia, faster up than down. On the Engine bus a low-pass closes when you lift off and opens fully on boost, a little overdrive adds grit while accelerating (none at cruising speed), and the low end thins in the air. `engine_strain` (the growl under load with a fast tremolo) fades in while you accelerate and bows out at high speed.
- **Air.** Wind body grows with speed; a high air hiss joins near top speed. Afterburner roar with crackle on boost or a pad. Airbrakes: a soft pneumatic "pff" as they open, then a dark, steady air rush while you hold S at speed.
- **Space.** One-shots, the engine and the opponents pass through the SfxSpace bus: a short bright reverb and slapback echo among the city towers, longer and darker between the Outlands fins, blended by the biome. UI sounds stay dry. The Sfx bus has a compressor and a limiter.
- **Opponents.** Each hologram has its own engine as a 3D sound with Doppler, so they sweep past and fade ahead or behind. A close overtake still adds a whoosh on that side.
- **Fly-bys.** Passing within 40 m of a tower, fin or landmark gives a short air whoosh on that side, deeper and longer for large structures (`WorldFx.flybys`, about 40 per lap).
- **Edge field.** A hum on B with a glassy F♯/B shimmer fades in on the side you are nearing. Contact gives an electric crack, arcs and a springy bounce; sliding grinds with sparks and a metal squeal. All on the correct side.
- **Start.** Countdown blips on F♯; no GO sound, the engines pulling away mark the start. Through the countdown the engines wind up by themselves (W revs them higher) while the song fades in behind a closing low-pass; on green the engines spool from hover to thrust with a kick and the song takes over at full volume.
- **Race.** Boost (a deep thump as the burner lights, a short punch, then an afterburner blast through a sweeping jet flanger that settles into an airy tail; no pitched riser), speed pad zap with an F♯–B flick, hard hits, landings (light and hard), crash, and chimes in key for a charge, a timed boost and a checkpoint.
- **Variation.** Hits, scrapes, landings, edge zaps and passes have two or three variants each, picked at random with a small pitch spread.
- **Menus.** A soft low "tok" for moving, two soft notes for selecting and going back (B4 and F♯5).

## Look and effects

- **Tone mapping and haze.** AgX tone mapping (exposure 1.12, contrast 1.25) rolls bright light off softly instead of clipping it, so lit cloud, the sun and glow keep some colour. Height fog adds a little haze near the cloud tops so distant pieces fade into mist before they reach the clouds.
- **Camera** (`scripts/chase_camera.gd`), after Fast Fusion: low and close (6.4 m behind, 1.75 m up). It trails the direction of travel with a short lag, swings to the outside of a turn and rolls slightly into it, so the pod shows its flank. Speed pulls it back a little and widens the view by up to 9°; boost punches the view wider and jolts the camera back, then eases off. A light shake at top speed and on the edge.
- **Motion blur** (Settings › Graphics). Six peripheral samples follow a point on the upcoming road while protecting the pod and HUD. The effect attenuates in the air or when the projected aim becomes unreliable. Reduced motion disables the pass and the speed effects.
- **Embers.** Small hot sparks hang in the air ahead and stream past.
- **Engines** (`scripts/engine_fx.gd`, `engine_flame.gdshader`, `engine_plume.gdshader`). At idle and cruise the copper rings inside the nozzles glow around dark centres, with a faint halo and a short translucent jet that starts just behind the exit. Throttle lengthens the jet; boost fills it in white-hot with shock diamonds and doubles its length. Boost ignition makes the engines kick (the jet surges long, the glow and light flare, then settle over about 0.2 s); gaining a charge makes them pulse twice softly. There is no boost ring and no pickup sparkle. The jet and the engine trails are flat ribbons, so seen straight from behind they used to collapse into bright lines across and beside the nozzles; both now fade out as the view lines up with them (the trails also start 1–2 m behind the nozzles, inside the plume), and a stack of soft camera-facing discs along the jet's axis takes over, so from behind the exhaust reads as a glowing cone. A warm light behind the engines falls on the road.
- **Engine trails** (`scripts/craft_trails.gd`, `engine_trail.gdshader`), after Fast Fusion but longer: one ribbon per nozzle, turned to face the camera, white-orange at the nozzle, deep red at the tail, with turbulence that stays fixed in the world as you pull away. About 50 m at race pace, 75 m on boost. They replace the old cyan stripes.
- **Other craft effects** (`scripts/craft_vfx.gd`): sparks that streak back along the wall from the contact point while scraping (`streak.gdshader` stretches each spark along its direction of travel), a bigger burst on hard hits, a warm pressure ripple and dust on firm landings, and on a wreck a soft flash, fireball, smoke, tumbling debris, sparks and a shockwave.
- **Air streaks** (`scripts/chase_camera.gd`): thin, soft warm-white lines rushing past in a ring around the view above about 250 km/h, kept out of the middle of the screen.
- **Lean.** The pod banks into turns as before (up to 34°).

## Performance

**Overlay (P):** in the upper left under the race position, clear of the HUD. It shows fps, frame time with rolling median and 95th percentile, GPU time, CPU render time, game code time, draw calls, primitives, objects, video memory, 3D resolution, renderer and current track section.

**Benchmark.** Double-click `benchmarks/Run baseline.command`. It runs a fixed sequence at 1920×1080 and writes one JSON summary and one per-frame CSV per run into `benchmarks/run2/`. Keep the game window visible and leave it alone until the Terminal says DONE. A single run from Terminal:

```
/Applications/Godot.app/Contents/MacOS/Godot --path . --resolution 1920x1080 -- --benchmark=trial --bench-out="$PWD/benchmarks"
```

- `--benchmark=trial`: the bot drives the jump 2 stretch (chicane F1 to link G, about 16 s, set in `benchmark_trial`) in the day palette with the opponents just ahead. `--benchmark=full`: the whole race.
- `--shotcam=rival|side|rear|chase` (one per `--shots` time, add `+boost` to force a boost) points the camera for effect screenshots.
- `--layers=-towers,-shadows,...` switches things off one at a time: any scenery layer, `scenery`, `clouds`, `volume` (volumetric clouds), `wisps`, `shadows`, `glow`, `fog`, `msaa`, `hud`, `trails`, `speedlines`, `vfx`, `tonemap`, and `skycache` (off restores the old per-frame sky update).
- `--res=1600x900`, `--vsync`, `--fullscreen`, `--bench-label=name`. Vsync is off by default.
- Each summary has median, p95, p99 and max for frame time, GPU time, CPU render time and game code time; draw calls; primitives; missed frames; spikes over 33 ms; a per-section table; and the hardware, renderer and window size. The first 2 s are a warm-up and are left out.

**First baseline, 17 December 2026.** MacBook Air M4 (Mac16,12), macOS 27.2.1, Godot 4.8 Mobile renderer (Metal), 1920×1080, MSAA 2×, debug run from the project (not an exported build), vsync off.

| Run | Frame median / p95 | GPU median / p95 | Draws median / p95 | Primitives median |
|---|---:|---:|---:|---:|
| Trial, track only (no scenery or clouds) | 16.7 / 17.7 ms | 12.8 / 14.6 ms | 187 / 222 | 156k |
| Trial, + clouds | 16.7 / 17.6 ms | 13.3 / 14.5 ms | 197 / 232 | 156k |
| Trial, + towers and fins | 16.7 / 17.0 ms | 14.2 / 14.9 ms | 221 / 263 | 158k |
| Trial, everything | 16.7 / 17.7 ms | 13.0 / 14.7 ms | 250 / 291 | 158k |
| Full race, everything | 7.0 / 17.1 ms | 3.7 / 13.2 ms | 287 / 461 | 188k |
| Trial, Compatibility renderer | 16.5 / 17.9 ms | not reported | 512 / 588 | 158k |

What this shows so far:

- No frame in any run went over 33 ms after warm-up except one 34 ms frame on the climb in the full race. The race finished in 2:46.04 with no wrecks, the same as the headless pilot.
- The scenery is cheap: everything on adds about 60 draws and 2k primitives to the track alone, and GPU time does not change in a measurable way. The rest is the track, the pod (33k triangles) and the screen effects; the second pass splits that up.
- The race ran in two states. In the opening 20 s and from 42 to 68 s, frames were held at the 60 Hz display rate and GPU time read 12 to 14 ms. Everywhere else frames ran at about 145 fps with 3.2 to 3.9 ms of GPU time, including the jump 2 stretch that read 13 ms in the trial. Apple GPUs slow their clock when frames are held back, so a capped frame reports a longer GPU time. So the uncapped figures are the better guide: the full scene likely costs about 3.5 to 4 ms of GPU per frame at 1080p on the M4, well inside the 16.7 ms budget.
- The cause of the capped windows is not known yet. They do not follow the track (the same corners were fast later in the race) or the sky blends. The second pass (`run2`) runs the full race twice to see whether they come back at the same moments (game) or at random (macOS pacing), and also measures each layer and effect, 1600×900, fullscreen and vsync. As a precaution the sky is now only updated when its colours change, with a smaller lighting map rebuilt over several frames; `old_sky` measures the previous behaviour.
- The Compatibility renderer issues about twice as many draws, costs 4 ms of CPU render time per frame against 0.6 ms, and does not report GPU time on macOS. Mobile stays the renderer.

## Physics

The craft runs on its own "believably not real" model (`scripts/player_craft.gd`), tuned after Fast Fusion: the nose goes where you steer with little slide, the limit is grip rather than technique, and the track is laid out so the racing line needs no braking.

- **Steering and grip.** The turn rate is limited by grip: 80 m/s² sideways (about 8 g), capped at 1.6 rad/s. At top speed (92 m/s, 95 in a slipstream) that is a 106–116 m radius. Sideways slip is damped hard, so the pod barely slides (a few degrees at most).
- **Throttle and brake.** Thrust is always on unless you switch *Auto accelerate* off. S brakes at 40 m/s² (about 4 g) and adds 20 m/s² of grip while held, so braking also tightens the turn.

- **Hover and buoyancy.** A spring and damper hold the pod 1 m above the road. Landings compress it and it bobs back; pitch and roll ride on their own underdamped springs.
- **Gravity and slopes.** Gravity is 1.5 g. Downhill adds speed, uphill costs it.
- **Flight.** Ramps launch you and gaps have no road. There is no jump button. In the air you can turn the nose a little but not change direction. Hard landings cost speed and hull; landing short of a gap, or off the course, is a wreck.
- **Magnetic road.** Loops and corkscrews hold you on at any speed.
- **Collisions.** The edges (and opponents if set solid) push back with rigid-body impulses at the actual contact corner, with friction, so a bad hit spins you. There is no automatic straightening: if you are facing backwards when you hit, you stay facing backwards. Steering has limited torque, so a spin takes a moment to catch. Hard hits trim speed 12% once, soften the music and damage the hull.
- **Hull.** Hits and scrapes cost hull; it repairs slowly. At zero you wreck and respawn just behind where you were (never right before a jump at low speed).
- **Track adapted to the physics.** Only turn angles change; the course length and the position of every section are unchanged, so the music sync holds. `tools/corner_check.gd` (`godot --headless --path . --script res://tools/corner_check.gd`) measures the tightest radius of the racing line in every corner against the flat-out radius at top speed plus slipstream (116 m). On 18 December every corner was made sharper, up to the point where it still passes with 3–4% to spare: the gentle ones by up to 25% (for example the fast S 60° → 72–74°, sweeper left 50° → 61°, long sweeps 70°/80° → 86°/95°), the tight ones by what was left (main left 150° → 163°, hairpin right 95° → 112°, tight right 86° → 97°, S left 75° → 85°, hairpin left 110° → 117°). Every corner is still flat out on the racing line when you are not boosting.
- **Wrong way.** You can stop, reverse and turn around; a warning shows while you face backwards.

## Opponents

Three hologram opponents start ahead of you: **Rookie** (green, 20 m ahead), **Pro** (blue, 40 m) and **Ace** (red, 60 m). They fly the same C01 M04 pod as you, projected as holograms in their colour (`scripts/hologram.gdshader`): a see-through shell with a bright edge, fine scan lines, contour rings, a scan plane sweeping nose to tail, a slight flicker and the odd glitched slice. Their engines and short dashed trails are in the same colour. Holograms pass through you and each other, carry a name tag, and fade out while they overlap your craft. Your time-trial run is a pale amber hologram of the same pod. You can still slipstream them. Each drives the computed racing line with its own skill: cornering grip, top speed, acceleration, braking, how far it wanders off the ideal line, and which side it holds on straights. None of them catches up artificially.

| Opponent | Grip | Top speed | Line error | Finish (bot race) |
|---|---:|---:|---:|---:|
| Rookie | 88 m/s² | 85.5 m/s | 1.4 m | 2:58.1 |
| Pro | 110 m/s² | 89.5 m/s | 0.5 m | 2:49.4 |
| Ace | 125 m/s² | 94.0 m/s | 0.15 m | 2:41.6 |

The test pilot finishes 2nd (2:43.1), so beating Ace takes a clean, committed lap. Set `opponents.collide` to `true` to make them solid again (they then give room, defend and can be bumped, as the single rival did).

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
