# veloctave • 30 December 2026

- **Bars that follow the beat, without flashing.** The bars work like a studio level meter: up with each hit, about 50 ms behind the sound, then a gentle fall. A hit moves them part of the way instead of all of it, small changes are ignored, and all bands share part of the movement. They travel less than half as far as before.
- **Always-lit windows stay as they are.** The visualiser passes around rooms that are always lit, and around the light strips on the terraced blocks, so their look never changes with the music.
- **Quiet garden glass.** The glass walls behind the trees in the glass tower's sky garden no longer take part in the visualiser.
- **Version 1.1.** New builds for Windows, Linux and macOS.

# veloctave • 29 December 2026

- **Every window is its own part of the visualiser.** Towers are drawn in groups, and the glass shader read the position, turn and size of the whole group instead of each tower's (`MODEL_MATRIX` in `fragment()` leaves out the MultiMesh instance). On 60 % of the facades that put every window in the same music band, so they rose and fell as one block. The tower's own values now come from the vertex stage.
- **Finer equaliser.** Each column of windows has its own level, blended between the 16 bands, and the top window of a column brightens in proportion. Every lit window keeps its dark frame. Far away, cells of 2, 4 or 8 windows (at least three pixels) take over, never a whole block.
- **Terraced blocks play too.** They hardly showed the visualiser before, and beyond 1 km they went dark. Both are fixed.
- **Test tools:** `tools/window_check.gd` films each building type at four distances with the song playing; `tools/city_views.gd` takes street views and measures graphics time.

# veloctave • 22 December 2026

## Late night update
- **Easy on the computer in the background.** With the game window out of focus it draws 10 frames a second, and on the pause screen 30; racing is unchanged.
- **No dark ovals behind the HUD.** The soft dark patches behind the race read-outs are gone; the text keeps its outline and drop shadow (outline a little stronger) for bright skies.
- **Buttons without numbers.** Menu and pause rows and the briefing and hangar tabs show just their names, with the labels moved in to the buttons' edge.
- **Loop tops.** The track deck is matte now, and the cool fill light no longer falls on the road and deck: at the top of a loop the deck's underside faces the sky and is seen edge-on, where its metallic finish mirrored the sky as a teal-green band.
- **Shorter thruster trails.** The pod's trails last 0.14 s (0.24 s on boost), about 13 m at race speed, so they fade before they reach the camera.
- **Start lights in the gate's plane.** The countdown lamps now sit in the same plane as the hologram's chevron strips (they hung 27 cm in front of them).
- **Menu at the start.** The menu scene is now the start straight, 30 m behind the line, with the start gate's hologram ahead.

## Night update (2)
- **Window visualiser at a distance.** Far towers (the menu skyline, distant City blocks) used to fill their visualiser as one flat lit block. Each facade now keeps as many equaliser columns as are at least three pixels wide (16, 8, 4, 2 or 1), each playing the loudest of the bands it groups, with a thin dark gap between columns, and the bars light room by room (each pane in its dark frame) instead of as a painted block. Far away the bars can also climb higher, to three quarters of the tower above the clouds, so their heights visibly differ. The skyline reads as an equaliser from any distance.
- **Credits:** Claude and ChatGPT appear in the same type in the AI TOOLS block.
- **Start lights:** slightly smaller and closer together, so the outer pair no longer touches the hologram's chevrons.
- **Menu back in the City.** The menu scene is again a straight street between towers, facing the sunset (it looks for one at least 400 m inside a City stretch).
- **Softer reflections.** The tower glass reflects a blurrier city (each probe view is shrunk to a quarter and scaled back up), so it reads as glass rather than a mirror.
- **Hangar camera fits the pod.** The camera is now fitted to the window's shape and to the pod's turning circle (measured from its model), so the pod stays on screen whichever way it is turned, at any window size.
- **No more black towers with reflections on.** The reflection probe hangs just above the track, so the road filled much of its downward and side views, and far towers whose glass looks down reflected that dark asphalt as near-black. The road and its edge glow are now left out of the probe's views (they reflect clouds and towers instead). Each probe view also waits two frames before it is read back, and a view that comes back black is never used.
- **Lighting.** Soft sun shadows (the edges widen away from the caster) with no seam between shadow cascades; a cool fill light from the side opposite the sun that gives the pod and the towers' shaded sides some form; a warm haze towards the sun in sunlit palettes (sunset, reveal) only; a wider, softer glow and slightly more colour and contrast.

## Night update
- **Black towers.** The eight marker towers along the City (the ones that light up one per bar after the build-up) loaded the raw model materials instead of the scenery shader, so their glass came out plain black. They now look like the rest of the City, with windows. Separately, Shadows off now keeps the sun's shadows technically on but empty (no opacity, a 1 m range) instead of switching them off.
- **Progress bar:** the triangle is gone; you are a short amber tick through the bar.
- **Visualiser on low buildings:** a building that rises only a little above the clouds (like the terraces by the start) had its whole facade inside the music bars, so every window pulsed at once. Only towers that rise well clear of the clouds carry a visualiser now.
- **Main menu scene:** 400 m before the old spot, on the last City straight before the Outlands, still at sunset: mostly City skyline over the cloud sea, with a couple of rock spires on the right instead of a wall of them.

## Late evening update
- **Sky-garden tower (P03).** The garden is set into a notch in one corner of the tower, and the model had no walls on the notch's two inner sides, so you could see right through the building behind the trees. Two facade walls with the tower's own windows now close it.
- **Start lights.** Flat parallelograms instead of diamonds, leaning in towards the middle from both sides (/ / / /   \\ \\ \\ \\). They light in pairs from the outside in on each countdown beep; the innermost pair lights on the green light.
- **Reflections setting.** Settings > Graphics > Reflections turns off the city reflections in the tower glass (the six small renders every 600 m); the glass then shows its simple sky reflection.
- **H hides the HUD** in the race (and shows it again), for a clean view. It's in the controls table.
- **Credits.** Blender has its own block (3D MODELLING), laid out like Godot's, and the AI tools have a separate block.
- **Linux and Windows builds.** `Build_veloctave.command` now exports the Mac app, a Linux x86_64 build and a Windows x86_64 build, each as one file with the game data inside, and zips all three for a GitHub release. The Linux and Windows builds are untested.

## Evening update
- **Wording.** The main menu no longer says "anti-gravity racing". Opponents are called holograms everywhere (the briefing, the guide, the results, the HUD gap in time trial). The districts are now the **City** and the **Outlands**. Text that repeated what was already on screen is gone: the small labels over the briefing and hangar titles, the hangar's model codes and tips, the route line under the briefing stats (the map legend has it), the pause screen's extra label. The guide no longer mentions keys that the controls table lists, checkpoint splits that the race doesn't show, or the city moving with the music.
- **No control hints in the race.** The pause and boost key hints are gone, with the Control hints setting and the K key.
- **Speedometer.** One block with shared edges: the three digit cells, the KM/H · BOOST · AIR column (KM/H level with the top of the digits, AIR on their baseline), the speed ticks, the two boost charges and the boost state all start and end on the same lines.
- **Progress bar.** Split into segments at the checkpoints and filled white up to an amber marker for you. The fill stops cleanly at the marker and at each segment end. Rivals are not shown on it; in time trial a small cyan tick marks your best run.
- **Start.** No countdown pop-up: the normal HUD is up on the grid. The start gate's hologram has eight flat diamond lights, four each side. One pair lights from the outside in on each countdown beep; the innermost pair lights on the green light, where the two rows meet, with a white flash, then all go dark.
- **Credits.** A game by artemmoloshtan, with a GitHub link; music, sound, fonts, engine, and made with Blender, Claude and ChatGPT; links to Creo and the CC BY 4.0 licence; no artwork. A new **Licences** page scrolls through every notice the game has to carry: the font licences, Godot's MIT licence and all of Godot's third-party components with their licence texts, read from the engine itself so they match the build. CREDITS.md lists what each part is licensed under for publishing on GitHub.
- **Mac app.** Saves move to their own folder (`~/Library/Application Support/veloctave`; existing settings, records and the time-trial run are copied over on first start). The pointer hides while racing. Switching to another app pauses a race. The Fullscreen setting follows the green window button. The window can't be made smaller than 1024 × 576. No Godot splash. Version 1.0 shows in the credits; the app's copyright line names you; Game Mode is declared. The build script now checks the signature and makes a zip for a GitHub release.

## Afternoon update (latest)
- **Glitchy lines on towers:** the rooms drawn behind the windows had a maths slip when you look almost exactly level, or straight at a facade. The room came out blown-out white for one pixel row or column, which showed as flickering white dashes along the horizon and as thin vertical lines. Fixed.
- **Airbrakes:** the closed flaps, the wells under them and the nacelle skin sat within a centimetre of each other and flickered as ragged black patches. The flaps now rest slightly higher and the wells sit under the skin, drawn only while the flaps are open.
- **Window size:** pressing P or changing the resolution scale no longer shrinks a maximised or full-screen window. The window mode is only changed when you switch Fullscreen (F or Settings).

## Afternoon update (14:30)

- **Flickering lines on towers, second fix.** Towers swap from their full model to a simpler one about 260 m away, blended over a short distance with a fine pixel pattern. The simpler models differ from the full ones (light strips, fins, window layout), so every tower at that distance showed a checkerboard that crawled as you moved: the flickering lines along the amber light strips and through lit windows. Towers now keep their full model out to 1 km, so nothing changes at 260 m and there is nothing to see. Their full models are light, so the cost is small. Every other blend between detail levels is now 60 m long instead of 100 m.
- **Airbrakes fold down when the pod has stopped,** even with the brake held. Their undersides and the wells beneath them are now matte near-black, like a cavity in shadow, instead of shiny metal that showed the city's reflection as a speckled texture.

## Afternoon update (13:40)

- **The line under the engines at full lean, found:** it came from the round glow behind each nozzle, a flat card up to 2 m across that always faces the camera. Leaning hard, the lower engine's card cut into the road in a straight line. The glow now fades out softly wherever something is right behind it, so the cut never shows.
- **Less flicker on tower sides seen at a grazing angle.** On the remodelled towers, the window frames and lit rooms come from the facade mask. Seen almost edge-on, the windows squeeze past what texture filtering can hold, and they crawled as flickering vertical and horizontal lines. There they now blend into the mask's average look, as they already did in the distance. Blind edges are also softened over a pixel so they can't flicker as horizontal lines.
- **Boost pads:** the ring on hitting a pad is gone; the plates still flash.

## Midday update (13:00)

- **Visualiser bars stay bars at any distance.** Far away, and on tower sides seen at a sharp angle near the screen edge, the lower half of a tower used to glow as one block that pulsed up and down. Now the bars just get soft edges as they shrink, so they still read as separate bars. Where a single bar is narrower than a pixel, it shows the song's average level instead of shimmering.
- **No more line from the engine streak at full lean.** The glowing streak the engines leave on the road now fades to nothing at its sides, so its edge never shows as a line. It also stays above the road surface, so when the pod leans hard it no longer dips into the road and gets cut off in a straight line.
- **New boost pads, like runway lights.** Four short arrow plates lead into the trigger plate (32 m in all). A light runs along them towards your driving direction on every beat; with steady lights on, they glow evenly. Hitting a pad flashes every plate.

# veloctave • 20 December 2026

## Night update (00:30)

**Game**
- **Slightly sharper track turns:** each bend keeps its angle and length but tightens more in its middle, so its tightest radius is about 11 % smaller (the tightest bend went from 91 m to 81 m). The layout of the course is otherwise unchanged. Steering is as before.
- **The road goes on past the finish.** The pods still slow down and park at the end of the run-out as before. But the road now continues 1.6 km further, so you never see where it ends.
- **The pilot guide shows before every race**, with the controls and how the race works. START RACE on the guide begins the race.

**Visuals**
- **Window lights are an audio visualiser.** A spectrum analyser splits the music into 16 bands. Each tower facade carries one equaliser across its whole width (bass on the left, treble on the right, as you look at it). Each column of rooms lights from where the building comes out of the clouds up to its band's level; a full bar reaches halfway up the building. Bars move in whole rooms, jump on the hits and sink between them. The normal lit rooms dim a little to make room. On average the bars stand at about a fifth of their height and never fill more than about half; when the song starts or a drop hits, they adjust within a quarter second instead of lighting every window. Far away the bar zone glows at the song's average level. It works in the menus too, with the menu music.
- **Smooth road on the corkscrews.** The road surface was one strip across its width. Where the road rolls, each section wasn't flat, so it showed a sawtooth crease. It's now 8 strips across, which follows the roll smoothly.
- **Tower bases hide in the cloud sea.** The bottoms of the city towers fade into the clouds over twice the height they did before. While fading, they turn matte and catch light like a cloud top, so no pale column shows where a tower stands.
- **Reflections: smooth without the cost.** The tower glass reflections are back to 256 px views (the 512 px views and the extra blur cost too much). They're now filtered with a smooth cubic filter, so up close they're soft rather than blocky.

**Sound**
- **No GO sound.** The race starts with the engines pulling away.
- **Boost: deep pops instead of crackle** (option E): a few soft, low pops in the burst and in the afterburner, instead of many sharp sparks.

## Late evening update (22:40)

- **Boost: no swoosh, softer stomp.** The afterburner sweep is gone from the boost sound, and the ignition thump is about 8 dB quieter. What's left is the engine kicking up, a little crackle and the turbine spooling up. The afterburner loop under a boost is back at its earlier, quieter level.
- **Sharper reflection image, more blur.** The city views in the tower glass are now rendered at 512 px instead of 256 px, then blurred to half their detail. Edges look smooth instead of steppy, and the image is softer overall.
- **Mac app for Apple Silicon.** Build_veloctave_mac.command, next to Play_veloctave.command, packages the game as Builds/veloctave.app (arm64, ad-hoc signed) with the Godot in Applications. The first run downloads Godot's export templates (about 1 GB). The project now also imports textures in the ETC2/ASTC format, which Apple Silicon builds need.

## Evening update (22:30)

- **Top speed sounds like an engine again.** Above half speed the engine used to turn into a smooth jet roar, which is mostly noise and read as wind. Now the growl keeps its pitch and bite all the way up, with a thinner turbine scream on top and the roar only as a quiet bed. In the top-speed loops about 90 % of the sound energy is now in the engine's pitched tones, up from about 55 %.
- **Boost is new and much louder.** It's a deep ignition whump, the engine kicking up five semitones and settling, an afterburner tear sweeping up with crackle, and the turbine spooling up. The engine dips for a moment as it fires so the boost punches through. It plays about 6 dB louder than before, and the afterburner loop under a boost is 3 dB louder. Boost pads use the same sound.
- **New start sound (GO):** a hard synth stab on a B minor chord that snaps open and closes, with a sub kick dropping under it and a rising air release.
- **Softer reflections:** the city image in the tower glass is blurred, keeping about 70 % of its former detail.

## Midday update (12:40)

**Towers**
- **New Blender towers: P03 glass tower, P10 split tower, P21 setback and P24 notch** are the VEL remodels. They replace the old models in the same places, at the same sizes.
- **Their windows come from the model's facade mask:** frames, which rooms are lit and how bright each one is. You still see into each room as you fly past, and the city still shows in the glass. Rooms switch on with the music as the district glows.
- **Less shimmer on these towers:** far away, the mask's frames and lit rooms blend into their average glow instead of breaking into pixels.

**Effects**
- **Engine glow no longer cuts into the road.** The exhaust glow fades out where it meets the deck, so there is no hard line under the pod.
- **Landing is a small wall scrape:** a short burst of sparks streams back from under the belly with a flicker of light on the road. The dust ring and the orange ripple are gone. Harder landings scrape longer.

**Sound**
- **Wind is about 10 dB quieter** at every speed, and the air rush 8 to 10 dB quieter. Tower fly-by whooshes are 4 dB quieter.
- **New mix.** The song is mastered very loud and used to hit the limiter all race. It is now turned down to about -18 LUFS and the effects sit about 2 dB under it, so the whole game plays at about -16 LUFS with no limiting. The game will sound quieter overall; turn your Mac up a little. Menu sounds were raised 4 dB to match.

**Interface and app**
- **Fullscreen on a Mac screen (16:10):** the pilot guide's key table and the Settings description panel no longer run off the right edge or overlap the list.
- **Rounded app icon** in the macOS style (rounded square with a soft shadow).

## Late morning update (11:30)

**Sound**
- **Top speed: more engine, less wind.** Above about 60 % of top speed the wind and air rush step back (by about 9 to 10 dB at full speed) and the engine comes up 3 dB, so the engine carries the sound when you're flat out.
- **Launch** is now built from the pod's own engine: the same growl under load as normal acceleration, rising in pitch off the grid, just fuller for the first seconds. No separate kick.
- **Beep and Go** remade as one clean instrument: a short, exact F# pip for the lights, and Go the same tone an octave up on B with F# under it, a quick rise into the note, a low punch and an air release.
- **Boost and boost pad are now the same sound**, made from the engine: your growl at racing speed surging up a few semitones as the burner lights, the engine's jet roar opening through a short flanger, and a low ignition thump.
- **Charge** (boost earned by clean driving) is now a cockpit toggle switch: a dry metal clack and its latch. No chime.
- **On-the-beat and checkpoint sounds removed.**
- **Edge-field zap**: no more springy bounce. It's now the field's own hum flaring up for a moment, a few discharge crackles and a soft contact thud.
- **Menu sounds**: short, dry instrument-panel ticks and a damped two-stage switch for select and back, instead of the marimba notes.
- **Landings** are a scaled-down scrape: a short burst of sparks and grit on the deck over a dull thud (no clean sine drop). Hard landings scrape longer and add the hull's metal flex.
- **Hard hit** remade: a heavy dark slam, hull metal ringing on real resonances (not clean tones), a hard crack, the edge field shorting out in crackle, and grit.
- **Crash** starts with the same slam as the hard hit, then the hull breaking up, a deep boom, debris and the pod's field dying away.

**Game**
- **The charge strip is gone:** the amber strip panels in the main left bend, the twelve floating orange spheres leading into it and the on-the-beat bonus. Boost energy now comes from clean driving (four seconds above 250 km/h earns one boost) and you still start with both boosts.
- **Pilot guide before your first race.** Pressing START RACE the first time opens a page that explains the pod, boost, speed pads, edge fields, magnetic road and jumps, and the ghost rivals, next to the full list of race keys. START RACE there begins the race; it isn't shown again after that.
- **Controls page lists every race key:** steer, accelerate, brake, boost, skip countdown, pause, restart, music M, performance overlay P, key hints K, debug readout I, audio offset [ ], fullscreen F. The menu keys table is gone.
- **No gamepad mentions anywhere** in the interface: key hints always show the keyboard, and the controller column is gone from the controls page.
- **Briefing map: no more spikes.** The two loops used to draw as tall vertical spikes (they climb straight up and come back); the map now shows each loop as a straight run from its entry to its exit.
- **Corner labels removed** from every menu screen: the small text in the upper right ("PILOT / 01", "C01 / GRAPHITE" and the like) and the "01 / DIMENSION" footer.
- **Letter keys instead of F-keys:** K toggles the on-screen key hints (was F1), I the debug readout (was F3), F fullscreen (was F11). The performance overlay is P only (F2 removed).

## Morning update (10:40)

- **Menu music: clap and hi-hats removed, arpeggio quieter.** The loop is now kick, bass, pad and the echoing arpeggio, with the arpeggio about 5 dB lower so it sits behind the pad.

# veloctave • 19 December 2026

## Evening update (22:00)

- **Tower glass: the city probe is now the only look.** The other prototypes and the G key are gone. When the probe is rendered again (every 600 m), the reflections now cross-fade from the old views to the new ones over 1.5 s. Before, every reflection in sight changed in the same frame, which read as windows flickering in different places.
- **Flicker, found by recording the menu frame by frame in the Mac's renderer.** The main sources and their fixes:
  - **Lit windows on distant towers twinkled.** A lit window narrower than about two pixels lands on different pixels every frame. Below that size the facade now shows its average glow.
  - **Room interiors and the per-pane sun glint shimmered at mid distance.** They now fade out earlier.
  - **Thin glowing strips (crown lines, edge lights) blinked on and off far away.** Past about half a metre per pixel, their light is now spread over the pixel instead.
  - **The four filaments of the barrier field broke into crawling dashes far down the track.** They now keep their light but blend smoothly.
  - **Where towers stand in the cloud sea, the cloud edge sparkled.** The cloud's last ray step now stops exactly at the tower, with less jitter at the contact.
  - On the menu, flickering pixels dropped by about half. Most of what's left is the pod's animated engines and the floating particles, which are meant to move.
- **Pop-in.** The detailed versions of the terraced blocks and glass towers carry roof gardens, trees, lanterns and canopies that the simpler versions leave out. They used to swap at 260 m, so the trees vanished in one frame. They now dither-fade over 100 m, like the other detail levels.

## Afternoon update

- **Flicker.** Your captures showed three kinds:
  - Window patterns jumping on the glass towers. These came from glass prototypes 2 and 3: tilted panes broke the reflected skyline into blocky steps that changed every frame. Reflected towers now come from the facade's true plane, and the reflected windows fade to an average once they get smaller than a few pixels.
  - Thin railings, such as the terrace balconies, and far road edges shimmered. Anti-aliasing is now 4x MSAA (was 2x).
  - If you still see flicker with glass 0 or 1, note the time in the recording.
- **Glass prototypes, tuned on the Mac's renderer.** The earlier comparison shots came from the Compatibility renderer, which is much darker than the Mobile renderer your Mac uses. That, not the time of day, is why the game looked different from them. The new comparisons use the Mobile renderer, at all six times of day. Changes:
  - Gentler coated-glass reflection (F0 0.14, cool tint, softened highlights).
  - The low part of each reflection is darker: in a street, a facade mostly reflects other towers, not open sky.
  - Smaller pane tilts.
- **Tests.** `--palseq=base,reveal,...` holds one sky palette per shot (night, dark, sunrise, sunset, dark 2, cyan), for time-of-day comparisons.

## Midday update

- **Start.** Both boosts are ready on the grid (two is the most you can hold). Clean driving above 250 km/h still refills them during the race.
- **Countdown engines.** Over the six beats the engines wind up audibly, with the rising pitch and the strain of acceleration, and the nozzles and their glow grow brighter towards green.
- **Keys.** M turns the music on and off and P the performance overlay, on every screen: menus, pause, settings, countdown, race and results. P no longer pauses (Esc does). F2 still works for the overlay.
- **Stray line on the road.** The thin dark line across the road in front of a stopped pod (on the grid, after a stop or when turning on the spot) was one of the 12 m panel seams. They give the sense of speed near the camera but look like a crack when you stand still. They now fade in only above about 40 km/h, and stay off in the menus.
- **Glass prototypes (G).** Four looks for the tower glass, switched live with G on any screen (the performance overlay shows which one is on):
  - **0 Current.** Rooms behind the glass with a weak engine reflection.
  - **1 Sky glass.** Coated curtain-wall glass that reflects the sky and the sun. Each pane sits slightly off true, so a facade reflects as a patchwork with bent lines.
  - **2 Skyline glass.** As 1, plus a made-up skyline of lit towers reflected around the horizon.
  - **3 City probe.** As 1, but the reflections are the real city: six views are rendered from a point ahead on the track into a small atlas, every 600 m.
  Prototypes 1 to 3 draw the reflection in the building shader, so they look the same in every renderer (the Mobile renderer on the Mac has no screen-space reflections).

## Night update

- **The game is now veloctave.** New title on the main menu (vel in white, octave in amber), window and app name, and a new app icon made from `Art/veloctave-chase.png` (`icon.png`, and `icon.icns` for macOS exports). The old placeholder `icon.svg` is gone. The name is always written in lower case, and the macOS launcher is now `Play_veloctave.command`.
- **Race briefing.** The city backdrop is gone; the briefing is on the plain dark blue of the other menu pages. `ui/briefing_city.jpg` was removed.
- **Countdown.** Much smaller: a panel high in the centre with the grid slot, the number and the five lights, and no darkening of the screen. It now lasts six beats (3.1 s).
- **Music and engines in the countdown.** The song fades in under the countdown, muffled and quiet, from bar 1, opening up as the lights come on. The engines wind up by themselves. On green the song starts from the beginning at full volume and the engines settle into thrust, so every music cue stays on the beat.
- **Finish.** After the line every craft brakes steadily to a full stop and parks in its own grid slot, two abreast in 12 m rows as at the start. The run-out after the line is 500 m longer (now about 1.1 km), so the stop takes about 15 s.
- **HUD.** Removed the SLIP light, the minimap and the text pop-ups (checkpoint splits, FINISH distance, GO, opponent finishes). WRONG WAY stays. The minimap setting is gone too.
- **Boost effect.** The flat amber ring and spark spray are gone, and so are the charge bubbles. Now the engines kick on boost: the jet surges long, the nozzles and their light flare, then settle over about 0.2 s. Gaining a charge makes the engines pulse twice, softly.
- **Boost sound.** New: a deep thump as the burner lights, a short punch, then a jet blast through a sweeping flanger that settles into an airy tail. No rising synth tone. It sits 3 dB lower in the mix.
- **First jump.** Fixed the bump on the run-up to the first jump. Smoothing the track heights left a 0.43 m step where the road meets the kicker ramp, and a smaller dip before the third jump. Heights are now smoothed with the ends of each ramp pinned, so the ramps are smooth all the way up.

## Evening update

- **Floating beat lights fixed.** The R05 beat lights stood 0.9 m past the deck edge with nothing under them. The deck now has a 1.6 m shoulder outside each field wall, and the lights stand on it.
- **Engine at speed.** The acceleration sound is unchanged. Above about half of top speed the turbine whine (the high-pitched hum) fades out and the growl stops climbing and loses its buzz (the moped rumble); a deep, smooth jet roar carries top speed instead. The strain layer and the bus grit back off at speed. Opponents and close passes use the same sound.
- **Brake.** New airbrake sound: a soft pneumatic "pff" as the brakes open, then a dark, steady air rush. No flutter or metal ring.
- **Menu click.** A soft low "tok" instead of the high tick; select and back are two soft notes.
- **Settings and controls.** The artwork is gone. Settings rows are tighter so seven rows fit above the key hints, and the selected setting's description sits in its own panel on the right. Nothing overlaps.
- **Performance overlay** moved to the upper left, under the race position, clear of the route map.
- **Race briefing.** The course map is now drawn from the real track on the right, over the Megacity skyline rendered flat from far away in the game. Tabs are boxed buttons, all text has a soft shadow, and the pointer turns into a hand over anything clickable (in every menu).
- **Cleanup.** Removed: `Dimension_Main.zip` (an afternoon backup), `VFX_Playtest` (an old copy of the game), `Game/_unused`, `Game/models/Inactive` and `Game/models/To Review` (retired models live in `Art`), the 17 December benchmark results, and unused interface images (settings and controls artwork, `menu.jpg`, `night.jpg`, both pod sheets). `Art` is untouched.

# Dimension • 18 December 2026

## Night update

- **Building heights.** Only the upper half of the earlier heights is used. The earlier median was 81 m above the road, so every city building now stands at least 85 m above the road beside it; the old range is rescaled into 85–360 m in the same order, so the city still rises from its edges to downtown. Low blocks under the deck are gone and those lots stay empty. 766 buildings, median 150 m. P08 terraced blocks are raised to the same minimum. `--envcheck` now reports the heights and counts any building below 85 m (zero).
- **Fix.** The previous update placed most glass towers 5 to 30 m above the deck by mistake (a line moved to the wrong branch when P21 and P24 were added). Fixed.
- **Git removed.** The repository and `.gitignore` are gone, because Git inside iCloud Drive can be corrupted by sync.
- **Sound, rebuilt.** A new engine made of six loops recorded at different speeds and crossfaded, with spool inertia, lift-off muffling, distortion under throttle and boost, a thinner low end in the air and a strain layer under acceleration. Opponents have their own 3D engines with Doppler. Fly-by whooshes when you pass close to towers, fins and landmarks. Reverb and echo follow the surroundings. Variants for hits, scrapes, landings, zaps and passes. Countdown, GO, boost, pad and chimes are tuned to B minor, the key of the song. See *Sound* in the README.

## Late evening update

- **Tower glass.** The mirror glass is gone. It made flat grey and beige faces, large sun flares and moving bands in your recordings. Towers now show rooms behind dark tinted glass: each pane looks into a small box room with a back wall, ceiling and floor, which shifts as you pass. Some rooms are lit warm, more downtown and on the second drop. A soft sky sheen and a small sun glint remain at grazing angles. Window detail blends into an even tone when panes get small, so distant towers no longer shimmer.
- **Pop-in.** Scenery used to switch detail one whole 200–400 m cell at a time, and the band edges did not line up, so blocks of towers appeared at once. Each tower, fin and rock now switches on its own distance in the shader, the bands meet exactly, and middle and far versions cross-fade over 100 m. No extra draw calls. Moss keeps its own fade.
- **Arrow signs removed.** The corner boards and the overhead chevron boards before the gaps are gone. The lip and landing bars at the gaps stay. The cyan arrows in the start gate projection are part of the gate design and stay.
- **New models in play.** P20–P24 left review and moved to `models/Active`. They replace a share of existing pieces in the same spots rather than adding more, chosen by position so the layout is otherwise unchanged:
  - Megacity: P24 notched towers take about a third of downtown glass lots; P21 setback towers about a third of the mid-rise and outskirt glass lots.
  - Alien Frontier: the moss-covered first row stays P02. From the second row out, about one fin in five becomes a P20 split fin or P23 fan; P22 riven spines stand alone in the far rows with extra space around them.
  - Placed: 149 P21, 44 P24, 11 P20, 10 P23, 5 P22.

## Gate symbols and asset status

- Removed the START and FINISH lettering from both holograms. Five larger countdown lamps sit between the cyan arrows. Four rows of amber chequers span the finish. Both gates keep their existing timing, clearance and positions.
- Moved P25 Orbital Terraces to Inactive. The model remains available for later use. P08, the existing stepped city block, stays in the game. P20–P24 were held for placement review (placed in the late evening update).

## Violet moss

- **Alien Frontier.** Scattered violet growth replaces the red moss. Small tufts follow the grooves of the basalt. The warm, sun-facing stone stays bare. A fixed pattern varies the clusters between fins.
- **Detail levels.** A Blender mesh adds shallow relief on nearby shaded faces. It retracts between 104 and 185 metres. A sparse violet surface tint remains on low detail and at distance. No changes to the course, opponents, controls or music.
- **Checks.** All 372 tuft roots touched the imported rock. The current headless Race report matched the pre-moss run at 163.208 s. The course check found zero clearance violations in 3,558 placements. Both game versions still report resources in use on exit. The two preview images are Blender renders. In-game graphics and GPU cost remain unverified.

## Evening update

- **Thrusters.** Fixed the horizontal line of light across the nozzles. The flat exhaust jet and the engine trails collapsed into thin bright lines when seen straight from behind; they now fade out there, and a soft cone of glow fills the nozzle instead.
- **Corners.** Every corner is sharper, gentle ones by up to 25%. Each one still clears the flat-out radius with 3–4% to spare, so without boost the racing line needs no braking or lifting. Course length and section positions are unchanged, so the music sync holds.
- **Megacity.** One street grid of 150 m lots and 34 m streets, with every building square to the grid. Each city section rises from mid-height towers at its edge to a tall downtown at its centre, where the split towers stand.
- **Tower glass.** Mirror glass with sky reflections (replaced in the late evening update).

## Main game

Play from `Game/project.godot` in Godot 4.8 with F5. On macOS, use `Play_Dimension.command` beside the Game folder. The older VFX playtest remains a comparison copy. The changes are in the main game now.

- **Start and finish.** Two graphite pylons project a translucent sign across the track. Cyan arrows and countdown lights mark the start. Amber chequers mark the finish. Both solid overhead beams are gone. The timing lines and racing surface stay in the same place.
- **Megacity.** Removed skybridges and the towers placed specifically for their ends. The road remains suspended above the clouds.
- **Speed and lighting.** The peripheral blur follows a point 26–48 metres down the road and softens in the air or when the projected direction is unreliable. Six samples keep the pod and central racing line clear. Road seams soften at speed. The satin road reflects sky colour and two warm pools follow the engines through steering, throttle and boost.
- **Boost.** Shorter amber exhaust haze and 12 boost sparks in place of 40. Reduced motion suppresses camera kicks, shake, speed lines, embers and blur.
- **Modes.** Race against three holographic opponents or run Time Trial against your personal best. Handling, opponent logic, music, checkpoints and save format are unchanged.

## Model folders

| Folder inside Game/models | Contents | Loaded in races |
|---|---|---|
| Active | 19 GLBs including P20–P24, C01 M04, the two new gates and the existing city and Frontier kit. P07 shares the P02 transforms. | Yes |
| Inactive | Removed from the game on 19 December; sources remain in `Art` | No |

The waterfall and plateau are outside the implementation plan. Both non-active folders contain a .gdignore file. Keep those files when moving the project.

### Models placed in the late evening update

| ID | Shape | Triangles near / middle / far |
|---|---|---|
| P22 | Riven basalt, one long fractured spine | 2,574 / 780 / 78 |
| P23 | Basalt fan, several fanned blades | 4,290 / 1,300 / 130 |
| P24 | Notched tower, two unequal crowns | 2,128 / 672 / 224 |

## Checks before the evening update

Godot 4.8 headless at a fixed 60 updates per second produced identical Race reports on the original and revised game. Both runs finished second in 162.843 s. Solo Time Trial finished in 163.243 s. Restart restored the start positions, full hull and zero charges. The scenery audit checked 2,045 placements with no clearance violations within 6 m. The asset test checks the signs, five lamps, track opening and moss materials.

The original and patched Race runs both report resources still in use on exit. The headless tests do not measure graphics performance or validate the final image. The art previews are Blender renders. In Godot, check the sign against bright fog, the moss through a bank, and the pod outline during boost with motion blur on and off.

