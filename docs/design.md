# How the game is designed

[Back to the front page](../README.md) · [Developer readme](../Game/README.md)

Paths such as `scripts/` and `tools/` are inside the `Game` folder.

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

## Opponents

Three hologram opponents start ahead of you: **Rookie** (green, 20 m ahead), **Pro** (blue, 40 m) and **Ace** (red, 60 m). They fly the same C01 M04 pod as you, projected as holograms in their colour (`scripts/hologram.gdshader`): a see-through shell with a bright edge, fine scan lines, contour rings, a scan plane sweeping nose to tail, a slight flicker and the odd glitched slice. Their engines and short dashed trails are in the same colour. Holograms pass through you and each other, carry a name tag, and fade out while they overlap your craft. Your time-trial run is a pale amber hologram of the same pod. You can still slipstream them. Each drives the computed racing line with its own skill: cornering grip, top speed, acceleration, braking, how far it wanders off the ideal line, and which side it holds on straights. None of them catches up artificially.

| Opponent | Grip | Top speed | Line error | Finish (bot race) |
|---|---:|---:|---:|---:|
| Rookie | 88 m/s² | 85.5 m/s | 1.4 m | 2:58.1 |
| Pro | 110 m/s² | 89.5 m/s | 0.5 m | 2:49.4 |
| Ace | 125 m/s² | 94.0 m/s | 0.15 m | 2:41.6 |

The test pilot finishes 2nd (2:43.1), so beating Ace takes a clean, committed lap. Set `opponents.collide` to `true` to make them solid again (they then give room, defend and can be bumped, as the single rival did).

## Environment

The track floats over a cloud sea with no supports. The scenery and track furniture are the Batch 01, signal, gate and environment models from Blender (see [Models](models.md)).

- **Cloud sea** (`scripts/cloud_volume.gdshader`). A volumetric layer of billowing cloud, 85 m deep, after the Ocarina of Time remake ground fog but scaled up and not interactive. The cloud tops are a height field built from three sizes of noise (banks, billows, puffs); a fourth, very large noise slowly warps them so the billows drift and swirl. A plane at the top of the layer marches each view ray down through it: big steps through clear air, short lit steps inside the cloud. Lighting is stylised and cheap: cloud found along the sun direction casts shadow, lower cloud is darker, thin edges catch more light, and the tops glow when you look towards the sun. Scenery standing in the clouds is fogged correctly because the march stops at it. A darker floor shows through the gaps. Colours follow the sky palette, the tops brighten briefly on both drops, and the sea melts into the horizon from 3.5 km. With *Volumetric clouds* off you get the old flat plane and wisps.
The two biomes follow `Dimension_Review_01.html` and never mix: every piece takes the biome of the nearest stretch of road (`world_fx.gd`, *biomes*), and the nearer rows keep 300–1500 m from the other biome's road, so no tower stands among the fins and no fin among the towers, even where the course doubles back.

- **City** (opening and closing districts, 0–5.85 km and 13.75 km to the finish). One street grid: square lots 150 m apart with 34 m streets, every building square to the grid, out to 1.7 km from the road (sparser beyond 650 m). Each city section has a downtown at the middle of its stretch of road: no building stands less than 85 m above the road beside it (the upper half of the earlier heights, whose median was 81 m). You enter among the lowest towers, 85–135 m above the deck, and they climb towards the centre to 260–360 m, where P10 split towers and P24 notched towers join the P03 glass towers. P21 setback towers take about a third of the glass lots outside downtown, and P08 terraced blocks, raised to the same minimum, fill some outer lots. A lot in the road's path stays empty. `--envcheck` reports the lowest, median and highest building above the deck and counts any below 85 m. The P05 skyline stands only beyond the city ends of the course.
- **Tower glass** (`scenery.gdshaderinc`, style 1). Dark tinted glass with rooms behind it instead of a mirror. Each pane looks into a simple box room (back wall, ceiling, floor, sides) that shifts with the view, so the building reads as deep and lit from inside. A few rooms are lit warm, more downtown and on the second drop, some with blinds. The glass itself is non-metallic and very smooth, so it shows a soft sky reflection and a small sun glint at grazing angles only. Window detail fades into an even average once a pane gets smaller than a few pixels, so distant towers do not shimmer. No reflection probes or extra passes.
- **Outlands** (6.0–13.7 km). P02 basalt fins rise beside the deck. From the second row out, some fins become P20 split fins and P23 fans; P22 riven spines stand alone farther out. P07 moss forms scattered violet patches on shaded ledges. Low relief fades out from 104 to 185 m, leaving a faint surface pattern that fades between 180 and 480 m. Low detail uses the material alone. More fins behind, distant ridges only on the Outlands side. Basalt (style 2) is lavender in uneven strata, peach on the faces turned to the sun. The P01 observatory stands ahead at the end of a long straight and the P06 arch beside a later one. The P09 ringed planet hangs in the Outlands sky and fades in as you enter. The air turns into a heavy lavender haze (denser fog, more height fog) and back to a lighter mist in the city.
- The torus ring and the global ring of fins and skyline are gone. The eight towers that light up one per bar after the build are P10 split towers whose lanterns carry the light.
- Scenery bases disappear into cloud. Use `--envcheck=6` to check the gap from the road edge and `--script res://tools/dimension_asset_check.gd` to verify both gates and the moss bindings.
- **Distance management** (`scripts/scenery.gd`). Each piece is placed in a distance band: near (0 to 260 m, casts shadows, full detail), mid (260 m to 1.05 km), far (1.05 to 3 km, simpler shapes) and horizon (beyond 3 km, outlines only). Pieces are grouped per band into 200 to 1600 m cells, one draw per cell and shape. Each piece switches band on its own distance, in the shader (`lod_range`, global `lod_eye`), so a whole cell never pops in at once and no gap opens between bands. Mid and far cross-fade over 100 m with a screen-door dither (`scenery_fade.gdshader`). Node visibility ranges are only a padded coarse cull. Lamps and small details sit in a 1.2 km detail band. Layer names (clouds, volume, wisps, towers, fins, ridges, lamps, markers, landmarks, signs) can be switched off for tests.
- Layout lives in `environment_test` in `data/level01_dimension.json` (zones, spacing, distances from the road, seed).

## Open edge with reactive field (R03-B)

Built from the design doc's R03-B notes and `R03B_Contact_M01.mp4` (`scripts/edge_field.gd`, `edge_field.gdshader`). The deck has no solid wall: the outer cyan line (brighter and wider now) sits on the collision limit and the inner one runs 0.5 m inboard.

- **Always visible.** A low cyan curtain, 0.45 m high with a bright root line, stands on both edges along the whole course, so the limit reads far down the road. None over gaps.

- **Approaching.** Within 2.2 m of the edge the near side rises to 1.4 m and brightens, about 12 m long and fading at both ends. It follows the hull.
- **Impact and bounce.** A cyan-white flash at the contact point, and the sheet bounces: it kicks outward (15 cm on a scrape, up to 60 cm on a hard hit) and jumps up, springs back and forth a few times and settles in about 0.9 s, while a ripple runs away along the edge in both directions at 22 m/s. The impact stays where it happened while you pull away. The pod bounces too: a glancing touch pushes you back off the edge at up to 3 m/s (`edge_push`) instead of letting you grind along it; hard hits keep their old response.
- **Sliding.** A restrained glow while you rub the edge. A fresh flash needs you to pull away first.
- *Steady lights* softens the flash; *Reduced motion* removes the springing and the ripple. Clearance comes from the four corners of the hull in `_collide_walls`; only the edge triggers the field, not landings or opponents.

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

## Graphics settings

Settings has: render scale (3D only, 50 to 100%), shadows, scenery detail (high drops the near-detail band when off), volumetric clouds (the most expensive effect; off falls back to the flat sea), motion blur and the performance overlay. A fourth tab, Controls, has *Auto accelerate* and opens the control layout.
