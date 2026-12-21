# Anti Gravity Racer

**Living game design document · 18 December 2026 · Draft 0.33**

> Each planet has a song. You learn the course until you can hear the next corner coming.

**Active level · 01 — Dimension by Creo**  
**Environment · Alien Frontier and Atmospheric Megacity · Main build with projected gates and sparse violet moss · P20–P24 awaiting review**  
**Confirmed modes · Race against holographic opponents and Time Trial against your personal best**  
**On hold · 02 — Showdown by Creo.** Begin only when Artem says Dimension is finished.

## 1. Creative direction

The player pilots a hovering craft along a route built around one piece of music. The geography gives each song a physical identity. A bass line might become a sequence of short tunnels. A long rising phrase might carry the road up a mountain. When the arrangement opens up, the horizon should open too.

A strong run feels effortless because the pilot has learned when to turn, where to lift and how to keep momentum. A hard hit briefly softens the music. The sound clears as the pilot regains control. A player should be able to describe both the place they raced through and the move that won them the race.

**How to read this file.** The brief below records the creator's direction. The prototype sections describe experiments with adjustable numbers. A working title, a picture or a number in an existing file does not constitute final approval. Record decisions and playtest results at the end of this file.

### Creator's brief

- Build a racing game with an element of rhythm. Preserve the satisfaction of driving well.
- Give every song a planet with its own terrain, architecture, sky, weather and light. Choose music we can legally use.
- Make clean driving feel fast and fluid. Let collisions affect the mix without derailing the song.
- Aim for striking stylised imagery on modern laptops with integrated graphics. Use glass, atmosphere and light deliberately.
- Artem directs the game and judges how it feels. ChatGPT develops the design, sketches, Blender assets and art specifications. Claude implements and profiles the game in Godot.

### Confirmed decisions · 17 December 2026

| Decision | Implication |
|---|---|
| Music budget | €0 total, including downloads, licensing fees, subscriptions and royalties. Require an explicit free license or written zero-fee permission. |
| Free public release | Verify the right to distribute the music with the game. Keep costs and license conditions visible before choosing a track. |
| Choose a usable song before designing its planet | Dimension combines Alien Frontier and Atmospheric Megacity above a cloud layer. C01 M04 is the approved pod. |
| One continuous point-to-point race per song | Each section is a new stretch of road. Plan for different finish times without replaying laps. |
| Race | Beat the holographic opponents to the finish. Standings depend on crossing order. |
| Time Trial | Race your best recorded run on the same course. Your first completed run sets the benchmark. |
| Responsive steering with slight drift and an airbrake | Make direction changes immediate while inertia carries the craft a little wide. The player can tighten a line deliberately. |
| Clean racing comes first | The fastest line and good exits matter more than timing. A small optional beat bonus can help in a close race. |
| Art approval | Artem chooses the object and brief first. Each multi-view sketch needs approval before modelling unless Artem explicitly authorises a batch. See the register below. |

### Art approvals and object register

**Current state · 18 December 2026.** [Main patch notes](../Game/PATCH_NOTES.md) · [Current review](../Art/Dimension/Current_Review/Dimension_Review.html) · [Blender master](../Art/Dimension/Current_Review/Dimension_Gates_Moss_Variants.blend). C01 M04 and the P09 sky remain approved. P04 remains omitted because the track floats. Artem authorised the gate and moss changes and direct Blender work on variants. P20–P24 await review before placement. Batch 01 materials below document earlier development. Use the current register when building the game.

1. **Agree on the brief.** Artem chooses an object and confirms its purpose, scale, shape preferences, references and constraints. For planet-specific work, first confirm the song and game rights. Work on one design at a time unless Artem requests a batch.
2. **Prepare one PNG per design revision.** For future objects, use a single six-view PNG with front, rear, left, right, top and underside at consistent scale. Align matching features across views. Keep dimension and finish notes in this document. Extra perspective or detail sheets are optional only on request.
3. **Check the drawings before review.** Match proportions, attachment positions, panel breaks, light shapes and intentional asymmetry across views. Resolve conflicts in 2D. Present the numbered revision, list changes and stop. A mood image or general endorsement of a direction cannot substitute for approval of the sheet.
4. **Wait for Artem to approve the specific sketch revision.** Artem explicitly authorised direct Blender work for Batch 01, the environment extension and Batch 02. For individual reviews, follow the usual process. Record the object ID, revision and approval date below. A request for revisions stays in the sketch phase. No Blender blockout, procedural model or export before approval. A changed silhouette or major design change goes back for a revised sketch.
5. **Build carefully in Blender.** Start with proportions and compare orthographic renders to the approved sheet. Refine the silhouette, surfaces, bevels, panel transitions and material response in separate passes. Inspect shading and reflections under moving light. Resolve unintended intersections, normals, texture seams and inconsistent detail density. Preserve the editable source and optimise a separate game copy.
6. **Review the model.** Check the model internally from all sides and from the in-game viewing angle. For future objects, present one PNG with the six matching rendered views unless Artem asks for more. Compare the result against the approved sheet, describe deviations and record dimensions, triangles, materials and texture sizes. Artem reviews the model before it goes to Claude for production use. Verify scale, pivots, collision, material appearance and frame time on import.

#### Object register and outstanding reviews

This register describes the current game and open decisions. Archived revisions appear in the earlier studies below. A request to build a model and approval of the result are separate decisions.

| ID | Proposed object | First question to settle | Status | Sketch approval | Model approval |
|---|---|---|---|---|---|
| C01 | Dimension player pod | Check the shorter footprint when preparing the game copy. | [R03](../Art/Dimension/C01/R03/C01_R03_Six_Views.png) · [M04 approved](../Art/Dimension/C01/M04/C01_Dimension_M04_Six_Views.png) | R03 with intake correction · 17 Dec 2026 | M04 · 17 Dec 2026 |
| C02 | Rival livery on M04 | Can you distinguish the pearl and red rival at a glance? | [R01 · preview](../Art/Dimension/Preview_R01/Assets/C02.png) · [M01 · approved](../Art/Dimension/Batch_01/Sheets/C02_Rival_M01_Six_Views.png) | Batch authorised · 17 Dec | M01 · 17 Dec 2026 |
| R01 | Road deck | What cross-section and seam spacing convey speed? | [R01 · preview](../Art/Dimension/Preview_R01/Assets/R01.png) · [M01 approved](../Art/Dimension/Track/M01/R01_Deck_M01.png) | Track group start · 17 Dec | M01 · 17 Dec 2026 |
| R02 | Banked curve and transition | How do banks meet a straight without visible gaps? | [R01 · preview](../Art/Dimension/Preview_R01/Assets/R02.png) · [M01 approved](../Art/Dimension/Track/M01/R02_Bank_M01.png) | Track group start · 17 Dec | M01 · 17 Dec 2026 |
| R03 | Optional physical rail | Preserve the rail as an alternative to an open edge. | [R01 · rail](../Art/Dimension/Preview_R01/Assets/R03.png) · [M01 approved](../Art/Dimension/Track/M01/R03_Rail_M01.png) | Track group start · 17 Dec | M01 · 17 Dec 2026 |
| R03-B | Open edge with reactive field | Can a driver read the limit while looking through a banked turn? | [Motion study](../Art/Dimension/Preview_R01/Reactive_Edge.html) · [M01 contact](../Art/Dimension/Track/M01/R03B_Contact_M01.mp4) | Field requested · 17 Dec | M01 · 17 Dec 2026 |
| R04 | Corner marker | What shape communicates turn severity with sound off? | [R01 · preview](../Art/Dimension/Preview_R01/Assets/R04.png) · [M01 approved](../Art/Dimension/Track/Signals_M01/R04_Marker_M01.png) | Track group continuation · 17 Dec | M01 · 17 Dec 2026 |
| R05 | Beat light | How can it pulse while leaving the edge readable? | [R01 · preview](../Art/Dimension/Preview_R01/Assets/R05.png) · [M01 approved](../Art/Dimension/Track/Signals_M01/R05_Light_M01.png) | Track group continuation · 17 Dec | M01 · 17 Dec 2026 |
| R06 | Energy strip | How does the pilot recognise the exact entry point? | [R01 · preview](../Art/Dimension/Preview_R01/Assets/R06.png) · [M01 approved](../Art/Dimension/Track/Signals_M01/R06_Strip_M01.png) | Track group continuation · 17 Dec | M01 · 17 Dec 2026 |
| R07 | Holographic start | Are the five lights clear from the grid? | [In game · Blender preview](../Art/Dimension/Batch_02/Start.png) | Direct revision | In-game review pending |
| R08 | Holographic finish | Can drivers read the chequers at 144 m? | [In game · Blender preview](../Art/Dimension/Batch_02/Finish.png) | Direct revision | In-game review pending |
| P01 | Frontier observatory | How does the cantilever stand out against the sky? | [R01 · preview](../Art/Dimension/Preview_R01/Assets/P01.png) · [M01 · approved](../Art/Dimension/Batch_01/Sheets/P01_Observatory_M01_Six_Views.png) | Batch authorised · 17 Dec | M01 · 17 Dec 2026 |
| P02 | Tilted basalt fin | Can one silhouette work at three scales and several rotations? | [M01 · approved](../Art/Dimension/Environment/P02/M01/P02_M01_Tilted_Basalt_Fin_Six_Views.png) | R01 · 17 Dec 2026 | M01 · 17 Dec 2026 |
| P03 | Glass tower with copper fins | Which bevels and terraces survive a fast pass? | [M02 · approved glass](../Art/Dimension/Environment/P03/M02/P03_M02_Glass_Study.png) | R01 · 17 Dec 2026 | M02 · 17 Dec 2026 |
| P04 | Track supports | Can a slim underside communicate levitation? | Omitted from floating track test | — | — |
| P05 | Distant skyline | Can a small group of silhouettes light up as one district? | [R01 · preview](../Art/Dimension/Preview_R01/Assets/P05.png) · [M01 · approved](../Art/Dimension/Batch_01/Sheets/P05_Skyline_M01_Six_Views.png) | Batch authorised · 17 Dec | M01 · 17 Dec 2026 |
| P06 | Rock arch | Can it frame the vista without suggesting a false route? | [R01 · preview](../Art/Dimension/Preview_R01/Assets/P06.png) · [M01 · approved](../Art/Dimension/Batch_01/Sheets/P06_Arch_M01_Six_Views.png) | Batch authorised · 17 Dec | M01 · 17 Dec 2026 |
| P07 | Violet moss on P02 | Does it hug the shaded rock through the bank? | [Close-up](../Art/Dimension/P07_Violet_Moss/Violet_Moss.png) · [Wider view](../Art/Dimension/P07_Violet_Moss/Basalt_Face.png) | Direct revision | In-game review pending |
| P08 | Stepped city block | How few shapes make a convincing lower district? | [R01 · preview](../Art/Dimension/Preview_R01/Assets/P08.png) · [M01 · approved](../Art/Dimension/Batch_01/Sheets/P08_Terraces_M01_Six_Views.png) | Batch authorised · 17 Dec | M01 · 17 Dec 2026 |
| P09 | Ringed planet and sky | How do the rings read through all palettes and rolls? | [R01 · approved art](../Art/Dimension/Environment/P09/R01/P09_R01_Sky_Preview.html) | R01 art · 17 Dec 2026 | 2D only |
| P10 | Split tower | Does the forked crown improve the city silhouette? | [Optional preview](../Art/Dimension/Preview_R01/Assets/P10.png) · [M01 · approved](../Art/Dimension/Batch_01/Sheets/P10_Tower_M01_Six_Views.png) | Batch authorised · 17 Dec | M01 · 17 Dec 2026 |


#### Model folders and pending reviews

- **Game/models/Active** contains the 14 game models and the P03 maps. P07 adds near relief to P02.
- **Game/models/Inactive** holds the retired gate meshes, earlier pod, shrub, P11 overpass, P15 waterfall with its plateau and P25 Orbital Terraces. These are excluded from implementation.
- **Game/models/To Review** contains the five candidates below. Godot skips both non-active folders. Review each silhouette before replacing an existing instance. Keep the existing spacing and the approach to each corner clear.

| ID | Shape and use | Triangles near / mid / far | Review |
|---|---|---|---|
| P20 | Split fin with staggered blades | 2,220 / 970 / 160 | [Extension scene](../Art/Dimension/Environment/Extension_M01/Dimension_Extension_M01.blend) |
| P21 | Setback tower with receding floors | 4,900 / 1,596 / 420 | [City view](../Art/Dimension/Environment/Extension_M01/Terraces.png) |
| P22 | Riven basalt for an isolated fin | 2,574 / 780 / 78 | [Six views](../Art/Dimension/Batch_02/P22_Six_Views.png) |
| P23 | Basalt fan for a broader cluster | 4,290 / 1,300 / 130 | [Six views](../Art/Dimension/Batch_02/P23_Six_Views.png) |
| P24 | Two unequal glass crowns | 2,128 / 672 / 224 | [Six views](../Art/Dimension/Batch_02/P24_Six_Views.png) |

**Keeping the list current.** Update a row when work begins, when feedback arrives and at each approval. Link the sheet and render revisions in the corresponding approval cells with Artem’s confirmation date. Add the source and game export paths only once they exist. Record revisions requested and retain the last approved version until replaced.

### C01 · Model M04 · Approved Blender master

[Editable Blender master](../Art/Dimension/C01/M04/C01_Dimension_M04.blend) · [Six views and canopy detail](../Art/Dimension/C01/M04/C01_Dimension_M04_Six_Views.png) · 17 December 2026

**Cockpit repair.** The two previous sill pieces and the separate lining followed different contours. M04 forms the seal and lining as part of the hull and seats the glass along a continuous rounded edge. A bulkhead behind the seat and an end cap on the spine close the sightline through the cabin. The nose, engine positions, canopy height and overall dimensions match the saved M03 model.

**Review.** F12 renders the canopy. The studio cameras include a close view of the front seal and an oblique view of the right sill. In the reopened file all 128 glass boundary vertices match the hull or spine within 0.001 mm. The glass remains a separate editable surface. Four sampled camera views showed no direct view through the cabin to the background. The seat, headrest and instrument hood clear the glass. All six inlet vanes still clear the hull.

**Source.** 47 editable meshes, 35,923 evaluated triangles and 15 materials. M03 is preserved. The M03 dimensions and pivot notes below still apply. M02 remains in Godot.

### C01 · Model M03 · Retained for comparison

[Editable Blender master](../Art/Dimension/C01/M03/C01_Dimension_M03.blend) · [Six views and intake detail](../Art/Dimension/C01/M03/C01_Dimension_M03_Six_Views.png) · 17 December 2026

**Front and intakes.** The new nose ends in a thin rounded lip. The hull narrows slightly beside the canopy to keep both inner intake rims visible from the front. Each side of the hull sweeps underneath its engine. The lower support and the body share a continuous mesh. All three vanes extend into the inner duct walls on each side. The two amber lines are inlaid faces on the shoulder surface. The low canopy, engine positions and twin exhaust rings carry over from M02. Both side numbers read 01.

**How to review.** F12 renders the close-up corresponding to the marked area. Use the front orthographic camera to check symmetry and the chase camera for the rear silhouette. The PNG uses 300 px per metre across the six views. The central intake detail is enlarged.

**Source check.** The reopened master measures 4.74 × 2.10 × 0.834 m with 49 editable mesh objects, 33,320 evaluated triangles, 15 materials and a packed lighting environment. The main hull and keel are closed with no self-intersections. The body clears all six grille vanes and the inlet lips. The supports meet the outer engine housings below the openings. The airbrakes clear the hull at −26°. The file uses no external asset paths.

**Gameplay handoff for M04.** M02 remains in Godot. The current [Dimension settings](../Game/data/level01_dimension.json) use a 2.80 m half-length and a 1.05 m half-width. M03 keeps the original pivot and engine centres. With +Y forward in Blender, M03 spans −2.80 m to +1.94 m. A box matching these bounds has a half-length of 2.37 m and a centre 0.43 m aft of the pivot. If the pivot stays fixed, account for the offset in the projected footprint. Test wall contact, boost pads, landings and reactive edge timing before adopting the shorter footprint. Godot handling and performance remain untested for this revision.

### C01 · Sketch R03 · Approved for modelling with intake correction

[Six-view concept](../Art/Dimension/C01/R03/C01_R03_Six_Views.png) · 17 December 2026

**Nose.** Artem asked for a shape between M02 and R02. R03 restores roughly half the length removed in R02. From above, the shoulders taper into a narrow rounded tip. From the side, the underside rises gently into a thin leading edge. Use the top view for the outline and the left profile for the overhang. Exact dimensions remain open.

**Keep for M03.** Preserve the low canopy, twin engine positions and amber exhaust rings. Fit a single flush amber strip along each shoulder and blend the fairings below the lowest intake vanes. The two M02 geometry checks below still apply. Artem marked the two inner intake corners and authorised the M03 build.

### C01 · Sketch R02 · Earlier broad nose study

[Six-view concept](../Art/Dimension/C01/R02/C01_R02_Six_Views.png) · 17 December 2026

**Front shape.** Artem requested less of a needle and a subtle B-21 Raider influence. The sketch shortens the overhang and gives the nose a broad, softly radiused leading edge. The shoulders sweep back in one continuous surface beside the canopy. Keep the low M02 canopy, engine positions, amber exhaust rings and graphite finish. The main review decision is how much length to keep ahead of the glass. Use the top view for the proposed outline. The views are illustrative and the exact length is open.

**Two mirrored corrections identified in M02.** The screenshot shows the junction beside the intake. A read-only mesh check found the same issues on both sides.

1. The bottom layer of each shoulder lamp sits about 4.5–5 mm from the hull surface. The trim and lamp overlap visually from the marked angle. Recess a single tapered amber inlay into the skin and check the joint at grazing angles.
2. Each lower intake fairing intersects the lowest grille vane. Shape the fairing into the underside of the intake lip and keep all three vanes clear. Check both intake openings from the front and from the marked low three-quarter angle.

**Follow-up.** M03 addresses both issues. M02 and its game mesh remain unchanged.

### C01 · Dimension player pod · Sketch revision 01

**Confirmed brief.** Artem chose a long, sharp needle silhouette with two compact side engines. Graphite, smoked glass and amber lighting define the finish. Two large circular thrusters dominate the player's view. Artem accepted R01 and asked to start modelling on 17 December 2026. Preserve the needle silhouette and the two dark exhaust centres.

**Engine lighting · 17 December 2026.** Keep amber light inside the twin exhaust rings. Remove the long blue ribbons behind the player, including during boost. Leave the cyan lines on the road and the reactive edge intact. The updated race and finish artwork, edge demo and Blender study show this direction. The prototype still draws its own trails at runtime.

| Sheet | Review focus |
|---|---|
| [01 · Front three-quarter and chase camera](../Art/Dimension/C01/R01/C01_R01_01_Perspective.png) | Nose length, uninterrupted canopy silhouette and spacing between the two exhaust rings. |
| [02 · Six views](../Art/Dimension/C01/R01/C01_R01_02_Six_Views.png) | Top and belly outline, both profiles, intake shape and rear width. |
| [03 · Rear three-quarter and details](../Art/Dimension/C01/R01/C01_R01_03_Rear_Details.png) | Smoked canopy gasket, recessed shoulder lights, brushed rim and radial vanes. |

**Proposed proportions for review.** The initial 5 × 3 m suggestion became a slimmer single-seater in the drawings. Try 5.60 m long, 2.10 m wide and 0.94 m high, excluding hover clearance. Two 0.70 m outer-diameter engine housings with centres 1.40 m apart leave a 0.70 m gap. The side intakes start roughly two thirds of the way back. Keep the nose long, shoulders integrated, and a short raised spine between the exhausts. The centre stays dark so the two circles read instantly.

**Drawing notes.** These are visual sketches. The front and rear views are slightly elevated and enlarged. Use the top view for plan proportions, the profiles for height and sheet 03 for finishes. Keep the cockpit centred, the seat low and reclined, the engine mounts symmetrical and the number 01 readable on both sides. Use one flush panel on top of each engine as the proposed airbrake. The small variations in seam placement and vane spacing should follow the same mirrored pattern on both engines.

**Suggested reaction to Dimension.** Keep the amber rings at a steady low glow while cruising. On a clean run, let a narrow highlight travel outwards through the vanes on a musical accent. Boost brightens both rims immediately for two beats, about 1.04 s. A hard hit briefly dims the rims with the music and recovers over one beat. Keep the central openings dark at all times. Test a shared emissive mask and a single tinted reflective surface for the glass before adding more costly effects.

### C01 · Model M02 · 17 December 2026

**Approved by Artem on 17 December 2026.** [C01_Dimension_M02.blend](../Art/Dimension/C01/M02/C01_Dimension_M02.blend) and [C01_Dimension_M02_Six_Views.png](../Art/Dimension/C01/M02/C01_Dimension_M02_Six_Views.png). R01 remains the reference. The three nose studies are archived.

- **Cockpit.** Lowered the canopy crown by 10.7 cm, recessed the well and seat, and shaped the windscreen and dorsal spine to share a continuous profile. The crown sits about 5 cm above the engine housings.
- **Needle.** Preserved the original single point and length. Lowered the tip by 3.4 cm, refined the taper and amber trim, and curved the shoulders under the intakes.
- **Source.** 5.60 × 2.10 × 0.83 m, 67 editable mesh objects, 32,852 evaluated triangles and 15 Blender materials. No bitmap textures on the pod. Packed studio environment for review only. M01 is preserved.
- **Checks.** Reopened M02 in Blender. Checked for intersections between the canopy or spine and the seat, headrest and instrument hood. Tested both airbrakes at −26° and reset them. Inspected chase and three-quarter views. Rendered six elevations at a common scale. Pilot fit and in-game performance remain untested. No game export or handoff yet.

### C01 · Model M01 · 17 December 2026

**Archived for comparison. M02 supersedes this version.** Open [C01_Dimension_M01.blend](../Art/Dimension/C01/M01/C01_Dimension_M01.blend) or review [C01_Dimension_M01_Six_Views.png](../Art/Dimension/C01/M01/C01_Dimension_M01_Six_Views.png). All six views are orthographic renders of the saved model at 300 pixels per metre. The end views look smaller and show less of the upper surfaces than the elevated sketches.

| Check | M01 result |
|---|---|
| Size | 5.60 m long × 2.10 m wide × 0.94 m high, rounded to the centimetre. +Y forward and +Z up in Blender. |
| Construction | 65 editable mesh objects, 27,538 evaluated triangles. The nacelles have 64 segments around the rims and 24 swept vanes per engine. |
| Finish | Stylised realism with graphite lacquer, a smoked canopy, titanium lips and amber rings. Separate markings, a shallow seat and a dark rear spine. |
| Airbrakes | Airbrake.L and Airbrake.R have independent local X pivots, closed at 0° and limited to −32°. Both were tested at −26° and returned to 0°. |
| Source materials | 15 Blender materials. No bitmap textures on the pod. The packed studio environment is for review lighting only. |
| Verification | Reopened the source in Blender 5.3.1, checked dimensions and evaluated meshes, inspected the chase angle and both three-quarter views, and rendered all six elevations. |

**Review focus.** Check the canopy height and needle taper from the side, the intake openings from the front and the separation between the exhaust rings from behind. The intake shoulders are narrower to keep the grille visible. The studio camera shows a rear three-quarter view on F12. The chase camera and orthographic cameras are in the Studio collection.

**Game preparation.** Preserve the approved M04 master. Prepare a separate game copy for UVs, baked markings, material consolidation, LODs, collision and Godot profiling. M02 is in the prototype. M04 awaits a game export and performance tests. The music response remains a proposal.

### C01 · Proposed Blender detail and in-game appearance

**Recommended finish · stylised realism.** Give the hull a broad, soft reflection, the titanium lips a thin crisp highlight and the canopy one clean sweep of sky colour. Let the graphite fall towards cool charcoal in shade, with a darker central spine. Reserve the strongest amber for the recessed rings. The pinstripes should stay quieter than the engines. Keep the 01 markings legible and avoid a uniform layer of scratches or carbon weave over the entire body.

**Other directions considered.** A more graphic finish would flatten the panels into blocks of colour with two or three distinct shadow tones. A more realistic finish would add fine brushed metal, a clearer interior and tighter panel breaks. Either treatment can use the same underlying hull. Judge the choice by how well it conveys movement and how easily the driver can distinguish the rings, body and road during a turn.

**What the chase camera needs to show.** At a glance, the pilot should be able to see the bank angle from the shoulders, the throttle response from the two amber circles and the direction of travel from the canopy and spine. Test this against a bright sky, in deep shadow and among rivals. The dark centres must remain distinct during boost.

**How much detail survives.** At 1080p, try a chase view in which the 2.10 m wide pod spans about one quarter of the screen, or 480 pixels. At that depth each 70 cm engine spans approximately 160 pixels. A 2 mm seam projects to less than half a pixel. A 12 mm bevel is about 2.7 pixels wide before foreshortening. Use small seams selectively and spend modelling time on the edges that catch light during a bank. Revisit these estimates with the actual camera.

| Area | Model in Blender | Surface treatment |
|---|---|---|
| Hull | Continuous needle taper, canopy lip, shoulder transitions, central spine and shallow keel. Add controlled bevels to edges visible from behind. | Large graphite panels with clear changes in gloss. Bake fine seams and recesses. Put the 01 and pinstripes in the texture. |
| Engines | Start with 48 segments around each circular rim, a recessed dark core, a distinct ring and a few broad vanes. Keep each moving airbrake separate. | Use a shared emission mask for the amber rings. Preserve a clear dark gap on either side of the light. Bake narrow vents and fasteners. |
| Canopy | Smooth single shell, visible gasket and a shallow seat silhouette where it reads. | Try an opaque smoked finish with a painted suggestion of the seat and an environment reflection. Compare shallow transparency only if the seat disappears. |
| Underside | Keep the profile and main keel. | Use a darker material and baked maintenance panels. Leave hidden internals out of the game export. |

**Provisional export budgets.** Keep an editable master with subdivision and bevel controls. Judge the exported triangles at race distance. These estimates are starting points for one pod, with no measured frame-rate guarantee.

| On-screen use | Triangles per pod | Keep visible |
|---|---:|---|
| Player and nearby rival | 25,000–35,000 | Smooth canopy, rounded rims, shoulder highlights, brake movement, recessed vanes |
| Mid-distance rival | 8,000–12,000 | Outer silhouette, 24-sided rims, simplified intake, painted vane pattern |
| Distant rival | 1,500–3,000 | Body outline, two dark cores and two readable circles of light |

Try three shared material slots for the hull, glass and emission. Begin with a single 2K texture set shared across the pod, with smaller masks where practical. Check actual draw calls, overdraw and texture memory alongside triangle counts. Keep the two moving brake panels independently controllable. Try [Godot’s automatic mesh LOD](https://docs.godotengine.org/en/stable/tutorials/3d/mesh_lod.html) on the GLB first. Make custom distant versions only if the rings collapse, the nose pops or the silhouette changes visibly.

**Review test after model approval.** Compare the same camera at cruise, bank, airbrake and boost with bloom disabled. Watch the engine rings for stepping, the nose for shimmering and the canopy for distracting reflections. Then profile the race at 1080p on integrated graphics. Record the results before setting budgets for the rest of the field.

## 2. Music selection and permission

**Hard limit · €0 for music.** The game is free to download. Choose a song with documented rights to include the full recording, synchronise gameplay to it and apply in-game audio effects. Keep the exact recording, its source, license and credit together. Check each release independently.

### Level 01 · Dimension

Artem selected [Dimension by Creo](https://www.newgrounds.com/audio/listen/709578). [Creo’s Bandcamp track page](https://creo.bandcamp.com/track/dimension) links to [CC BY 4.0](https://creativecommons.org/licenses/by/4.0/). Keep the source link, license, author and change notice with the shipped credits.

The [local MP3](../709578_Dimension.mp3) is tagged **Creo · Dimension · 115 BPM** and runs approximately **3 min 12 s**. It is 44.1 kHz stereo at 320 kbps. A beat lasts 521.7 ms and two beats last 1.043 s. At 82.5 m/s, one beat covers about 43.0 m. Align the first downbeat by ear before authoring any cues. The earlier 110 BPM timing test has been retired.

Recording SHA-256 · be731aa24c9c097ebfb5bf157db3092fd4b0dbac5712cd14a16b735b95b9273a

Example credit if the following changes are made

> [Dimension](https://www.newgrounds.com/audio/listen/709578) by Creo, [CC BY 4.0](https://creativecommons.org/licenses/by/4.0/). The game synchronises the race to the recording, filters it on impact and loops the ending for late finishes.

### Archived music research · inactive

No further auditions or licensing inquiries during Dimension. The following references are retained for context.

#### NCS · no application submitted

The [NCS Glitch Hop playlist](https://ncs.io/playlist/ncs-glitch-hop) is a good starting point. Audition [Halvorsen — Band-Aid](https://ncs.io/bandaid) at 109 BPM and [DEAF KEV — Invincible](https://ncs.io/invincible) at 101 BPM. Both require separate game clearance.

The [NCS game FAQ](https://ncs.io/help/can-i-use-ncs-music-in-my-game) directs developers to the [licensing form](https://ncs.io/licensing#enq-h). On 17 December 2026 the form identified an unreleased PC or Mac game as eligible for indie review. It includes a no-budget category and requires a game link. NCS reviews each request by email. Proceed only if the resulting license explicitly permits the intended uses at zero cost. Keep NCS music out of the build until then.

**Draft description for the form · unsent**

> I’m making a free downloadable anti-gravity racer for desktop with a music budget of €0. Each race follows one full song, with lighting and scenery synchronised to the music, brief filtering on impact and a possible loop or fade at the finish. Could you grant a zero-fee, royalty-free license for worldwide distribution of the demo and full game, covering both the recording and composition? Please confirm any credit requirements and whether gameplay videos and streams are covered.

#### Other references

[Tristam — Till It’s Over](https://www.monstercat.com/release/MC016) remains a creative reference only. [SoundScout’s licensing FAQ](https://www.soundscout.com/commercial-licensing#faq) rules out free game licenses. Do not pursue paid quotes.

| Track | Role | What to verify before use |
|---|---|---|
| [Kevin MacLeod — Son of a Rocket](https://incompetech.com/music/royalty-free/index.html?Search=Search&isrc=USUAN1300045) | First audition for a bouncy, bass-led electronic track. 110 BPM, 4 min, CC BY 4.0. | Try the opening, main lift and ending against the route. Same tempo can still mean entirely different cue positions. |
| [Kevin MacLeod — Cut Trance](https://incompetech.com/music/royalty-free/index.html?isrc=USUAN1100273) | Alternative for a more continuous driving pulse. 110 BPM, 3 min 40 s, CC BY 4.0. | Compare how naturally the piano and percussion suggest changes in scenery. |
| [JMHBM — Up](https://freemusicarchive.org/music/beat-mekanik/single/up/) | Glitch-hop comparison. 73 BPM, 2 min 31 s, CC BY 4.0. | Test its faster subdivisions against steering. Rebuild the beat map if selected. |

The above alternatives are outside the current plan.

### How to turn the selected song into a planet

1. Mark the first downbeat, tempo changes, section boundaries, strongest contrasts and acceptable ending. Listen for a second motif that can return later in a new form.
2. Once Artem confirms the visual brief, sketch one silhouette, one local industry or activity, one atmospheric effect and a road feature inspired by that music. Decide what the player sees before they understand where they are.
3. Draw the player's speed profile alongside the music. Integrate expected speed over each section to size it. At a constant 82.5 m/s, the local Dimension recording would span approximately **15.84 km**. Prototype a short passage before committing to that amount of scenery.
4. Choose one landmark visible early, close during the climax and receding at the finish. Plan a musical change that works from different driver positions.
5. Drive slow, reference and fast runs. Adjust sightlines and section lengths. Save an audio file reference, cue sheet, route sketch, palette, modular asset list and rights record together for each planet.

## 3. Game modes

**Confirmed by Artem on 18 December 2026.** Both modes use one continuous point-to-point run through Dimension. Driving, route and musical cues stay consistent. Keep the two records separate.

| Mode | Who is on the course | What matters at the finish |
|---|---|---|
| Race | Holographic opponents compete for position. They can pass through the player and one another. Fade them at very close range to protect the racing line. | Show finishing position, elapsed time and the gap to the nearest rival. |
| Time Trial | The first attempt is solo. Later attempts replay the player's fastest completed Time Trial as a non-contact ghost. There is no AI field. | Compare elapsed time with the previous personal best. Replace the saved ghost only on a faster completed trial. A restart or slower run preserves it. |

**Current build.** The [level configuration](../Game/data/level01_dimension.json) specifies three rivals with different abilities. The capture shows four racers including the player. Field size remains a tuning choice. [The controller](../Game/scripts/main.gd) separates records and [the ghost recorder](../Game/scripts/ghost_craft.gd) plays back the best trial. The current live gap estimates time from distance and speed. For precise checkpoint deltas, compare the two crossing timestamps at the same marker.

**Checks.** Run the first trial with no saved record, then restart mid-run, finish slower and finally finish faster. Confirm that only the faster finish replaces the ghost. Switch to Race, cross through a holo on a bank and verify both visibility and separate records.

### Original driving exercise · One rival, one pass

The one-rival exercise below remains useful for handling tests. The two modes above govern the playable build.

All dimensions, colours, controls and tuning values below are proposals.

Build a simple untextured stretch of track with a shallow opening, a long banked left and a short S-bend into a finish straight. Use only built-in Godot primitives for the driving test pending art approval. The point of this test is to find out whether the driver wants to restart immediately to try a different line.

### The corner worth building first

A rival moves left to defend the short line. On the right, two pulses travel toward an energy strip. Slip through on the inside with a tap of airbrake, or carry speed around the outside, collect energy and cut back across the exit. A clean inside pass should be possible even with the music muted. Give the rival enough room to fight back on the straight.

The choice needs a measurable tradeoff. At 115 BPM a two-beat boost of +12 m/s adds at most **12.5 m** over steady cruising, before any speed cap. A 6 m wider path through a 90° turn adds about **9.4 m**. That is a promising starting point for a close pass. Measure both lines from the same approach to the same exit marker. If the outside always wins, move the strip outward or shorten the boost. If the inside always wins, let the wider line preserve more exit speed. Test with empty and full energy reserves.

### Driving and camera

- Start with a rolling countdown. At control handoff, the race timer and the first audible downbeat start together. Keep the countdown outside the song.
- Steer continuously across the road. Use throttle, airbrake and a player-triggered boost. Test the same corner on keyboard and analog controller. A short tap should correct the line, a held turn should build lateral motion, and releasing steering should let the craft settle predictably.
- Keep the craft close to the track surface. Let the body bank and hover independently of the collision shape. An airbrake tap should tighten a turn at the cost of exit speed. Test a sweeping bend, a tightening bend and a reversal before adding jumps or inversions.
- Start with a low chase camera. Frame the craft in the lower third, look ahead along the road and let the camera roll less than the hull. Preserve about two seconds of visible road where a decision is needed, roughly 165 m at reference speed and 208 m at peak boost.
- Show position, elapsed time and two energy segments. Give both the route and the charging strip distinct shapes so driving remains legible without colour or sound. Offer reduced camera movement, steady lights and independent music, engine and impact levels.
- The rival follows a repeatable line, lifts at the bend and can win. Resolve the finish by crossing order. Test one-button restart before spending time on menus.

### Handling and feedback tests

| Event | First setting to try | What the player should notice |
|---|---|---|
| Cruising | 82.5 m/s reference pace, 92 m/s normal top speed | Trackside details sweep past while the horizon stays stable. |
| Clean driving | 4 continuous seconds above 70 m/s without hard contact earn 1 charge, up to 2 | The camera eases back by up to 5° of added field of view and the engine settles into a clear tone. |
| Boost | Spend 1 charge immediately for +12 m/s for 2 beats, allowing up to 104 m/s | Strong initial thrust and a clean return to cruise. Keep steering available. |
| Glancing contact | Short spark and a local scrape sound | The player can correct without losing the soundtrack. |
| Hard impact | Trim speed by 12% once, restart clean time, preserve banked charges | Soften music by 3 dB and briefly roll off highs around 2.5 kHz. Restore over one beat, about 522 ms. |
| Sustained wall contact | Re-arm after separation and at least 1 s | One impact response per incident. Wall riding must still cost time. |

Classify impacts using speed into the wall. A fast parallel graze should feel different from hitting it head-on. Give players an option to disable audio filtering. Compare the proposed effect with a gentler version at normal listening volume.

### Keep the rhythm bonus small

Test a 70 m strip along the wider line. Entering it earns half a charge. An entry within ±100 ms of the nearest beat adds **one eighth of a charge**. The timing bonus alone would take eight perfect crossings to earn a boost. The player still gets a useful reward for choosing the line at any time.

- Telegraph entry two beats ahead with travelling lights and a clear fixed marker. Measure the instant the nose crosses that marker, once per pass. Staying on the strip for a beat earns nothing extra.
- Show a small flash in the energy display for a timed entry. Avoid timing prompts, missed-note messages or steering locks. Let the player spend stored energy instantly, on or off beat.
- Test partial charges, a full meter and a nearly full meter. If drivers brake just to wait for the beat, reduce the bonus. If the meter is always full before the corner, adjust the clean-driving recharge first.
- Check keyboard, controller, speakers and wireless headphones. Offer timing calibration if the bonus feels inconsistent. A player with sound off should be able to read the visual pulse.

## 4. Choreography without forced pace

**The song controls what changes in the world. Distance controls what the pilot can hit.** Road geometry, collisions and race order follow driver progress. A pilot can arrive early, fall behind or stop. Never pull the ship toward a cue or change the song's pitch to hide a timing mismatch.

| Song section | What to design after song selection | Driving purpose |
|---|---|---|
| Opening motif | Establish a recognisable shape and repeat it along the route. | Show the rival, teach steering and establish scale. |
| Build | Gradually limit the horizon and increase the density of passing details. | Let the pilot anticipate a line choice before the biggest change. |
| First major release | Change the visible world on one downbeat across a broad section of road. | Pair the reveal with the exit of a satisfying corner. Keep the apex legible. |
| Breakdown | Expose a distant landmark and simplify the mix of moving details. | Offer a breath and room to set up the next pass. |
| Final phrase | Bring the opening motif back at a different scale or angle. | Frame the last overtaking opportunity and an unmistakable finish. |

### Timing the Dimension course

Use [the current level data](../Game/data/level01_dimension.json) for tempo, offset and beat numbers. At 115 BPM, the first drop lands at beat 96, about 50.11 seconds including the 0.02 s offset. The second lands at beat 256, about 133.59 seconds. Carry each effect across a stretch of scenery long enough to cover different drivers’ positions. The field always reacts to physical proximity and impact immediately, even between beats.

Use audio playback position corrected for mixing and output latency. Trigger all crossed cues once after a slow frame. Measure timing at the instant of crossing the strip. Pause, resume, loop and restart must keep the clock and visuals together. On restart clear cue flags, field impulses, energy, filters and race positions.

## 5. Art direction for integrated graphics

### Dimension environment review · 18 December 2026

Keep the existing floating route, cloud sea, tilted basalt and smoked glass. Break up repeated silhouettes by swapping selected assets after review. Preserve the observatory approach, landing areas and far view through each turn.

**P07 · Violet moss.** Small, uneven colonies follow the shaded rock grooves. Leave broad areas of bare stone and the warm sunlit edges visible. Each colony varies with the fin position. On high detail the raised tufts recede into the surface from 104 to 185 m. A sparse violet material remains on lower detail levels. The original Batch 02 moss study is superseded.

[Editable Blender study](../Art/Dimension/P07_Violet_Moss/P07_Violet_Moss.blend) · [Surface detail](../Art/Dimension/P07_Violet_Moss/Violet_Moss.png) · [Rock face](../Art/Dimension/P07_Violet_Moss/Basalt_Face.png)

**R07 and R08.** Two independent poles frame each line. Keep the open space above the road free of solid structures. Both projections are wordless. The start uses inward cyan arrows with five enlarged countdown lamps in the centre. The finish uses four rows of amber chequers across the opening. Static scanlines recede at distance.

**VFX.** The current build combines road lighting, softened seams and a track-following peripheral filter. Check the effect in motion on the target laptop. See [visual tests](Dimension_VFX.md) and [patch notes](../Game/PATCH_NOTES.md).

### Dimension · Two selected biomes above the cloud sea

Artem selected **C · Alien Frontier** and **B · Atmospheric Megacity** for one continuous race. A · Solar Highlands remains a reference only. Use the same cloud sea, distant planet and warm architectural accents to connect both regions. The suggested sequence and all asset designs remain open.

Use the jump at checkpoint 6 as the comparison view. All three paintovers place the road in open air, with no supports or visible ground. The camera, pod and HUD are approximate. These images explore the environment and do not change the prototype or approve any production assets.

| Concept | Main visual idea |
|---|---|
| [A · Solar Highlands](../Art/Dimension/Environment/Studies/Dimension_CP06_A_Solar_Highlands.png) | Bright alpine ridges, white glass terraces and a waterfall disappearing into mist. |
| [B · Atmospheric Megacity](../Art/Dimension/Environment/Studies/Dimension_CP06_B_Atmospheric_Megacity.png) | Tall dark towers, warm window bands and fog obscuring the lower city. |
| [C · Alien Frontier](../Art/Dimension/Environment/Studies/Dimension_CP06_C_Alien_Frontier.png) | A ringed planet, tilted stone fins, coral trees and observatories on the peaks. |

### Approved environment sketches and Blender review · 17 December 2026

The R01 notes below describe the approved direction and initial targets. Measured M01 dimensions follow both briefs. Heights include the section hidden below the cloud layer. Use the four elevations to judge proportions. The end views show shape and surface treatment, with the tower plans enlarged in the sketch. Each M01 sheet uses the same scale for all six views. Use the front view to locate features if the illustrations differ.

#### P02 · Alien Frontier · Tilted basalt fin

[Six views · R01](../Art/Dimension/Environment/P02/R01/P02_R01_Tilted_Basalt_Fin_Six_Views.png) · Approved by Artem on 17 December 2026.

[Editable M01](../Art/Dimension/Environment/P02/M01/P02_M01_Tilted_Basalt_Fin.blend) · [Six rendered views](../Art/Dimension/Environment/P02/M01/P02_M01_Tilted_Basalt_Fin_Six_Views.png) · Model approved on 17 December 2026.

- Start at 320 m high with an envelope about 180 m wide and 84 m deep. The tip leans about 16° to the right of a vertical through the centre of the base in the front elevation. Turn the narrow end toward the road for a different silhouette.
- Preserve the pointed summit, stepped shoulder and long triangular planes. Use indigo rock and violet shade. Warm edges come from sunlight and should cool at night. Keep fine striations in a shared texture. The flat base stays beneath the mist.
- Test the same fin at 65%, 100% and 130% scale with different rotations. Start with 4,000–8,000 triangles for a close pass, 800–1,500 at medium range and a simple outline beyond. Keep the notch visible where it still reads.

#### P03 · Atmospheric Megacity · Glass tower

[Six views · R01](../Art/Dimension/Environment/P03/R01/P03_R01_Glass_Tower_Six_Views.png) · Approved by Artem on 17 December 2026.

[Editable M01](../Art/Dimension/Environment/P03/M01/P03_M01_Glass_Tower.blend) · [Six rendered views](../Art/Dimension/Environment/P03/M01/P03_M01_Glass_Tower_Six_Views.png) · Original geometry reference. M02 updates the facade finish.

- Start at 280 m high, 104 m across the broad foot and 54 m deep. The chisel roof rises to the right in front view. Three copper ribs run up the left part of the front face. A single amber garden recess wraps around the front-right corner roughly 78–100 m above the base. Keep that corner visible on the approach.
- Use opaque smoked glass with a reflected sky gradient and a shared facade texture. Model the roof bevels, ribs and terrace cut. Put individual windows in an emissive mask and vary their brightness by district. Align any copper side highlights with the front ribs. Avoid a second set of fins across the garden opening.
- Try 6,000–12,000 triangles for a close pass. At medium distance simplify to 600–1,500 and replace the garden with a lit inset. Preserve the roof angle and one bright band in the distant skyline. Avoid individual window lights.

#### M01 · Blender review

| Asset | Height × width × depth | Editable parts | Triangles, near / mid / far | Materials, near / mid / far |
|---|---|---:|---:|---:|
| P02 | 320 × 180 × 84 m | 101 | 6,824 / 1,390 / 360 | 1 / 1 / 1 |
| P03 | 280 × 104 × 55.16 m | 93 | 6,602 / 828 / 90 | 12 / 3 / 3 |

**P02.** The summit sits 89.24 m right of the origin, a 15.6° lean. The stepped shoulder and long ridges are separate, interlocking stone forms. The foot has small height offsets to prevent overlapping faces. Sink it into the fog. The close version uses procedural grain without bitmap textures. The two simpler meshes use plain stone. Inspect the change in surface detail under grazing light.

**P03.** The shell is 54 m deep. The copper fins project 1.16 m beyond it. The near model has an open planted terrace. At medium distance an illuminated inset replaces the planting. The far version retains a single copper trace and a thin amber band. Two packed 1,024 × 2,048 images provide the dusk reflection and window mask. The reflection stays fixed as the sun moves. Adapt its tint for the night section before game use.

**Inspect in Blender.** Use the monitor and camera icons in the Outliner to enable one LOD collection at a time. LOD0 contains editable parts. LOD1 and LOD2 each contain one mesh. All three share a base origin. Z is up and the front is viewed from −Y. F12 renders a three-quarter view. Exclude the studio from future exports.

**Checks.** Both saved files reopened in Blender 5.3.1. All six versions passed checks for finite coordinates, unit scale, unused vertices, zero-area triangles and zero-length face normals. Both tower images are embedded. Additional camera studies varied the light and angle and simulated the fin at 65%, 100% and 130% scale.

**Distance study.** Front views used a 1,080 px frame height and 72° vertical field of view. At 1 km the near silhouettes were about 243 px high for P02 and 211 px for P03. At 3 km the far versions measured 79 px and 70 px. The mid and far silhouettes overlapped by 92.5% for the fin and 98.9% for the tower at 3 km, using the intersection divided by the union of their masks. Keep the medium fin longer where the summit breaks the skyline. At 250 m the fin filled the frame and its foot was cropped. Check the terrace lighting and rock edges during a moving pass before setting switch distances.

**Approved.** P02 M01 and P03 M02 passed visual review. Game exports, collisions, shader adaptation and Godot profiling follow model approval. These Blender checks give no frame-time measurement on integrated graphics.

#### P03 M02 · Glass material review and Godot notes

[Editable Blender study](../Art/Dimension/Environment/P03/M02/P03_M02_Glass_Tower.blend) · [Lighting comparison](../Art/Dimension/Environment/P03/M02/P03_M02_Glass_Study.png) · [Panel data](../Art/Dimension/Environment/P03/M02/P03_Glass_Data.png) · [Normal map](../Art/Dimension/Environment/P03/M02/P03_Glass_Normal_GL.png)

**Review.** Compare frames 1 and 61 with F12. The three Pass cameras give matched views of the approach, reflected highlight and terrace. The comparison sheet uses studio renders over illustrative sky gradients. The six orthographic cameras remain available. Meshes, transforms and UVs match M01 at all three detail levels. Both maps are packed into the file and supplied separately. The sky colour and broad specular highlight come from the lighting. The faint silhouette of the surrounding city is painted into the panel tone and stays fixed. The pod, road and other towers have no live reflections in this design.

**For Claude after approval.** Preserve the Facade UVs. Assign a shared opaque, lit glass material to Smoked mirror and Shadow return. Use a darker multiplier of 0.60 for the return panels. Keep the copper, garden and roof materials separate. The Blender studio lights and world are review aids. Use the existing procedural sky, sun and fog in the game. Tune against the two review frames with the game's own exposure.

| Texture | Import | Meaning |
|---|---|---|
| P03_Glass_Data.png · 1024 × 2048 | Linear RGB data, mipmaps, no sRGB conversion | R is the neutral panel tone, including seams and skyline. G controls reflection strength and polish. B masks illuminated windows. |
| P03_Glass_Normal_GL.png · 512 × 1024 | Tangent-space normal, +Y, mipmaps | Near glass only. Preserve subtle variation between panes. Check for lost detail after compression. |

**Starting values.** Use linear blue-grey (0.105, 0.116, 0.204) times R for base colour, with metallic 0.48. Start roughness at 0.46 − 0.29 × G and specular at 0.08 + 0.50 × G. Use normal strength 0.86 nearby. The materials in the two engines respond differently, so tune visually. For the middle mesh, omit the normal map and increase roughness by 0.05. At skyline distance fade individual windows and the grid into a broad colour, keeping the terrace stripe. Test one plain distant material if the skyline costs too much.

**Music and fog.** In the tower material, replace the placeholder window bands with B times warm linear RGB (1, 0.46, 0.15) times (1.05 + 2.95 × district_glow). Use the existing second-drop transition in world_fx.gd. Keep the cloud-height fade from scenery.gdshader and suppress window emission and specular highlights together near the base. Keep the terrace visible above the brightest cloud layer. Use a steady glow between section changes. No point lights per window or per-tower capture.

**Test in the game.** Start with one tower on a pass at 324 km/h. Verify moving sky highlights, clear road markers, a blue night facade free of sunset tint and stable windows at both LOD transitions. Repeat with a district and compare frame time with the placeholder run on integrated graphics. If tiny panels shimmer, fade the normal detail earlier. Godot shaders, exports and profiling are pending.

### P09 · Ringed planet · R01 artwork approved

[Transparent artwork](../Art/Dimension/Environment/P09/R01/P09_R01_Ringed_Planet.png) · [Interactive framing study](../Art/Dimension/Environment/P09/R01/P09_R01_Sky_Preview.html)

**Direction.** One indigo gas giant with a peach sunlit edge and fine pearl rings ties the city and the frontier together. Keep the rings below the top of the globe and leave the centre of the race view open. The 1,774 × 887 RGBA image contains the entire ring system with transparent gaps. The globe spans about 792 pixels. Its lighting is baked into the artwork. Use the existing sky and atmosphere for colour changes. The approved 2D artwork still needs a placement test. No Blender mesh is needed.

**Placement proposal.** Try a 31° globe diameter, 27° elevation and a fixed yaw of −88° using the track's yaw convention (zero along −Z). The angular diameter applies to the globe alone. The ring tips span just over twice its width in the texture. At the second jump the road points at −130°, placing the planet about 42° to the left. On straight D the heading is −70°, placing it 18° to the right. Let the planet leave the frame when the road turns away. Use world orientation so the planet rolls with the horizon and stays at infinite distance.

**Review and test.** The offline HTML uses approximate camera projection, illustrative colours, and existing rock and tower renders. It omits road, pod and HUD. The 34° trial touched a foreground peak, so 31° is the starting size. Check the actual moving chase camera at 72–80° vertical FOV, especially the crest and landing. Check the brightest rim against the position readout, the rings during a roll and the texture edges against dark skies. Preserve alpha, use filtered mipmaps, avoid wrapping the edges and check fine rings for flicker. Keep the planet behind all world geometry. No Godot integration or performance measurement yet.

### Dimension · Interface R03 and asset review R01

[Dimension_Studio.html](../Art/Dimension/Preview_R01/Dimension_Studio.html) · [Dimension_Interface.pdf](../Art/Dimension/Preview_R01/Dimension_Interface.pdf) · [Dimension_Previews.zip](../Art/Dimension/Preview_R01/Dimension_Previews.zip)

**Review flow.** Open the standalone HTML in a browser. Choose Race to see the planet briefing, then Start Race for the countdown. Use Race HUD to jump to checkpoint 6. Space spends a charge, Esc pauses and R restarts. Finish jumps to the final six seconds. Assets opens the 16-sheet gallery. Use the arrow keys to browse and Enter to enlarge. Expand hides the review toolbar. The PDF preserves all 13 interface states. The ZIP holds the original PNGs and three background paintings.

**Working title.** The opening screen reads **Anti Gravity Racer**. Dimension is the name of the first level and its song. Keep that name on the race briefing, course graphics and music credits.

**Readability.** Keep all grid lines, crosshairs and decorative arcs outside the text column. Group rows with subtle alternating tones. Put small diagram labels on solid dark backings and leave space around the leader lines. Check at 1280 × 720 before export.

**Technical backgrounds.** Display settings show a schematic of the prototype course. Sound settings use a stylised plot of the song’s amplitude with the two drops marked at beats 96 and 256. Controls show a wireframe from the C01 M02 game mesh. The credits frame the approved planet with orbital guides. Use static artwork behind the live controls. The map depth, orbit paths and waveform perspective are illustrative.

**Proposed interface.** Place the pod against the sunset in the main menu. Carry its amber engine colour into selected actions. Keep the centre clear for the apex, the rival and the landing zone. Put position and gap at upper left, time at upper right, course progress across the top, map and hull at lower left, speed and two cyan charge segments at lower right. A short checkpoint message clears once the driver passes it. A steady-light setting stops the charge pulse. The results screen prioritises place, finish time, change from the previous best and the rival gap.

**What to test in Godot.** The mockup is silent. Its paintings, sample times, route map, positions and segment changes illustrate the design. Compare small labels over the brightest rings and against the night skyline at 1280 × 720, with the camera banked and with boost active. Check whether a stronger shadow is needed behind the gap and pause hint. Keep the driving line visible and preserve the map toggle. Measure on integrated graphics before choosing any live background effects.

**Art review.** Compare R01 and R02 together, then R03–R06 against the same cyan edge. Compare R07 and R08 at distance. Check C02 against the fog, the P01 gallery against the rocks and P05 at three times of day. P10 and P11 are optional. For game integration, generate the R02 transition from the track path and repeat the R06 inlay along the 70 m lane.

## Dimension · Batch 01 · Historical model review

[Offline review](../Art/Dimension/Batch_01/Dimension_Review_01.html) · [Blender master](../Art/Dimension/Batch_01/Dimension_Batch_01.blend) · [Master, gallery and full-resolution PNGs](../Art/Dimension/Batch_01/Dimension_Batch_01.zip)

Open the HTML in a browser. Select a render to enlarge it, expand the concept under each new model and use the notes fields to identify changes by ID. Save the text file before closing the page. The review includes the earlier models as images and R03-B as a clip. Their editable files remain in their original folders.

Use the Blender scene menu to choose one of nine individual studios or three layout studies. Switch to Rendered mode or press F12 to evaluate glass, glow and mist.

- **00 · Finish.** Compare the [city approach](../Art/Dimension/Batch_01/Views/City.png) with the [144 m camera](../Art/Dimension/Batch_01/Views/Finish_144m.png). The bridge sits above the sign in the chase view. C02 shares the approved M04 chassis with independent pearl paint, red engine bands and 02 markings. Both craft retain amber exhausts without blue trails.
- **01 · Alien Frontier.** In the [chase view](../Art/Dimension/Batch_01/Views/Frontier.png), the observatory gallery extends right in front view. The arch sits off the racing line. Low patches of coral shrubs follow the slopes. Leave the upper rock tips bare. The ringed planet uses the approved P09 image in the sky.
- **02 · Skyline.** Compare frames [1](../Art/Dimension/Batch_01/Views/Skyline_Dawn.png), [61](../Art/Dimension/Batch_01/Views/Skyline_Dusk.png) and [121](../Art/Dimension/Batch_01/Views/Skyline_Night.png) for dawn, dusk and night. P05 has four editable rows of buildings. P08 adds two planted terraces. P10 and P11 add a split silhouette and a glazed bridge with its docking axis along Y.

Measured in Blender after reopening the packed file. Bounds use the editable version in metres. Triangle counts include evaluated geometry. Each environment studio has two simplified single-mesh alternatives. Enable one version at a time in the Outliner for viewport and render.

| Model | Width × depth × height (m) | Editable triangles | Medium | Distant | Editable materials |
|---|---:|---:|---:|---:|---:|
| R08 · Finish gate | 34.04 × 4.91 × 11.37 | 17,680 | — | — | 11 |
| C02 · Rival 02 | 2.10 × 4.74 × 0.83 | 37,655 | — | — | 16 |
| P01 · Frontier observatory | 249.50 × 202.00 × 277.17 | 6,342 | 1,918 | 852 | 4 |
| P06 · Basalt arch | 378.30 × 158.51 × 234.81 | 13,350 | 3,316 | 150 | 5 |
| P07 · Coral shrub M02 | 5.67 × 3.33 × 2.03 | 11,382 | 1,358 | 182 | 5 |
| P05 · Distant skyline | 2122.26 × 498.19 × 433.60 | 6,688 | 2,232 | 996 | 6 |
| P08 · Terraced block | 186.07 × 108.77 × 120.87 | 12,276 | 400 | 84 | 9 |
| P10 · Split tower | 204.00 × 102.00 × 315.17 | 5,520 | 328 | 112 | 6 |


**Game handoff after approval.** The layout scenes use copies of earlier assets. The mist layers face the review cameras. Exclude these layers and studio helpers from exports. Prepare separate game meshes, combine static pieces by material and test distance changes in motion. Confirm performance on integrated graphics in Godot before setting draw distances. The master has no external Blender library dependencies or unpacked file textures.

### Archive · P07 coral shrub M02 · Replaced by moss

[Six views](../Art/Dimension/Batch_01/Sheets/P07_Shrub_M02_Six_Views.png) · [Frontier chase view](../Art/Dimension/Batch_01/Views/Frontier.png)

Retain this study as a record of the old silhouette. P07 now uses low violet tufts and a sparse material on P02. No shrub geometry remains active.

### Archive · R08 solid finish M02 · Replaced by projected finish

[Six-view concept](../Art/Dimension/Track/R08/R02/R08_Finish_R02.png) · [R07 start reference](../Art/Dimension/Track/Gates_M01/R07_Start_M01.png)

Reuse the R07 straight crossbeam, angled graphite uprights, white guide lights, copper corner joints and titanium feet. Fit a two-row black and ivory chequered panel in the centre of the beam on both approaches. A thin amber strip stays lit beneath the panel. Reserve the five round countdown lamps for the start.

[M02 six views](../Art/Dimension/Batch_01/Sheets/R08_Finish_M02_Six_Views.png). M02 reuses the start frame and carries a chequered insert on both approaches and underneath. At 324 km/h the alternate camera shows the gate 1.6 seconds before crossing. Check recognition in motion during the game pass.

### Archive · Original solid gates · Retired

The Blender file and video below still show the curved R08. Their measurements apply to the original build.

Open [Dimension_Gates_M01.blend](../Art/Dimension/Track/Gates_M01/Dimension_Gates_M01.blend) or watch [Dimension_Gates_Chase_M01.mp4](../Art/Dimension/Track/Gates_M01/Dimension_Gates_Chase_M01.mp4). Scene 00 follows M04. A second instance of M04 stands in for another racer. Scenes 07 and 08 contain the editable gates. Use Rendered mode or F12 to see the lamp sequence. Both collection origins mark the line at deck height, with travel along Blender +Y.

| Gate | Outside width × depth × height | Minimum clearance across 22 m road | Meshes | Base triangles | With modifiers | Materials |
|---|---|---:|---:|---:|---:|---:|
| R07 start | 34.04 × 4.93 × 11.33 m | 7.99 m | 90 | 13,912 | 21,960 | 14 |
| R08 finish | 36.12 × 7.27 × 15.25 m | 8.23 m | 50 | 16,160 | 18,528 | 6 |

**R07 rolling start.** Five amber lamps illuminate in sequence every 0.4 seconds. At 2.0 seconds all five go dark together while the white guides stay lit. This is the proposed instant for the first downbeat, race timer and control handoff. The pilot crosses the physical line one second later. The countdown stays outside the song. Check whether the lamps are large enough in the chase view. The two-second timing and 37.5 m run to the line are review assumptions.

**Superseded R08 M01.** The curved checker panels face both approaches. A warm light follows each inner edge, leaving a 1.59 m gap at the crown. The transverse strip on the deck marks the finish under the swept tips. Judge recognition from 144 m out, where the second shot begins. The approach runs at 90 m/s (324 km/h). The preview uses the nose crossing as a visual reference. Race logic remains in Godot.

**Five-second silent preview.** The Blender scene runs at 60 fps. The MP4 uses every other frame at 30 fps. Frame 121 is release, 181 is the start crossing, 191 cuts to the finish approach and 287 is the finish crossing. The clip uses a temporary straight to compare silhouettes, with no change to the actual course. The gap between the gates in the study has no gameplay significance.

**Checks and handoff.** Both gates attach to the floating deck through short side platforms. The feet leave the cyan strips clear. Clearance values come from the evaluated gate surfaces over the full driving width, rounded to the nearest centimetre. Counts exclude the stands, deck markings and pod instances in scene 00. All 140 gate meshes passed the manifold edge check before and after modifiers. No self-intersections were found within individual evaluated meshes. The file reopened with no external libraries or unpacked textures. The gate materials use no image maps. After approval, consolidate the five lamp materials, bake the checker pattern for distance and profile the exported meshes on integrated graphics.

### Blender track signals · M01 approved

Open [Dimension_Signals_M01.blend](../Art/Dimension/Track/Signals_M01/Dimension_Signals_M01.blend) or watch [Dimension_Approach_M01.mp4](../Art/Dimension/Track/Signals_M01/Dimension_Approach_M01.mp4). Scene 00 follows M04 along the open left lane into the approach to a right bank. The source includes local copies of the pod, R01 and R02. Scenes 04, 05 and 06 contain editable originals. Render a frame with F12 or use Rendered mode for the pulse.

| Part | Review dimensions in metres | Meshes | Base triangles | With modifiers | Materials |
|---|---|---:|---:|---:|---:|
| R04 corner marker | 4.045 wide × 0.46 deep × 1.31 high | 30 | 1,052 | 8,852 | 7 |
| R05 beat light | 1.557 long × 0.548 wide × 0.365 high | 19 | 820 | 6,236 | 6 |
| R06 entry bay | 17.50 long × 4.26 wide × 0.250 deep | 39 | 600 | 4,472 | 6 |

**R04.** The master points left. A mirrored instance on a short deck bracket points right and follows the roll of the road. The three chevrons stay lit. This test covers one corner severity. Check whether a second arrow pattern is needed for tighter turns.

**R05.** Only the amber lens pulses. Both cyan sides and the road edge stay steady. At 324 km/h and 115 BPM, 46.96 m separates each pair of lamps from the next on the straight. The lamp reads more subtly than the arrows in the chase view. Check its visibility at laptop resolution before increasing the illuminated area.

**R06.** The strip follows Blender +Y. The timing bar sits 1.08 m inside the first panel. Its centre defines the collection origin. Four linked 17.5 m panels form the 70 m lane. Only the first has a timing bar. The three following panels repeat the forward arrows without creating further scoring points.

**Timing check.** The pod moves 1.5 m per frame at 60 fps. At frame 85 its nose reaches the bar at Y = 2 m and both lamps peak. This uses the nose as a visual reference. The gameplay trigger still needs testing against the pod pivot. The silent 30 fps clip samples every second frame, with entry at 1.40 s. This study uses the song tempo and a local timing origin.

**Production notes.** Counts cover one master of each part, excluding the mounting arm, reference track and pod. Each of the 88 component meshes passed a manifold edge check before and after modifiers. All three use procedural materials with no bitmap textures. For the game copy, simplify the fasteners and underside, share materials across repeated parts, and handle the light pulse from the music clock. Validate the timing and profile the exported meshes in Godot after approval.

### Blender track assembly · M01 approved

Open [Dimension_Track_M01.blend](../Art/Dimension/Track/M01/Dimension_Track_M01.blend) in Blender. In the Outliner, toggle collection 03 to remove the rail on the right. Collection 04 holds the local field on the left. Collection 05 is a copy of the C01 game pod for scale. The approved pod master is unchanged. The source includes the preview materials, six cameras and a short guide in the Text Editor.

**Review the contact.** [R03B_Contact_M01.mp4](../Art/Dimension/Track/M01/R03B_Contact_M01.mp4) follows the pod sideways for 2.4 seconds. The Blender file uses a fixed close-up at frame 74. Switch to camera 02 for chase framing at contact and 05 for the full assembly. Scrub in Rendered view or render a still with F12. The field begins to rise before contact, bows out from a fixed base, then settles. Check frames 1, 57, 72, 74, 84 and 109 at 60 fps. This is a timed clearance study. Live collision, sound and controller response belong in Godot.

| Part | Reviewed geometry | Base triangles | With modifiers | Materials |
|---|---|---:|---:|---:|
| R01 | 72 m floating straight, 22 m driving width, 12 m panels and closed underside | 2,748 | 19,548 | 7 |
| R02 | 180 m right turn, 90° heading change, 35° peak bank and two 45 m transitions | 95,920 | 255,280 | 7 |
| R03 | Two 6 m smoked-glass bays on the outer shoulder, 1.18 m high | 240 | 2,040 | 6 |
| R03-B | 11 m local field with a membrane and four filaments | 1,584 | 1,584 | 5 |

**Review priorities.** Check whether the thin deck reads from below, whether the far cyan line stays visible as the bank rises, and whether the field leaves enough of the skyline visible during a scrape.

**Working assumptions.** The lengths, 35° bank and panel rhythm are M01 choices for reviewing the sketches at prototype scale. Travel starts along Blender +Y, then exits along +X. The rail sits beyond the 11 m half-width. Its posts overhang the bay centres, so share the end post when adjoining bays. Each six-view PNG uses matching scale within opposite pairs. The front and rear end views are enlarged for inspection. The materials are procedural, with no external texture maps.

**Checks.** All 86 distinct base-mesh join positions match at Y = 72 m to 0.1 mm. The three solid parts passed a manifold-edge check per mesh. At frame 74, the membrane bows 22.9 cm from the outer blue line while the base stays fixed. The file reopened with no external dependencies.

**Runtime plan.** Use the spline in Godot to reproduce the visible profile. Keep the two edge channels and panel seams in the surface shader. Reserve detailed underside geometry for places where players see it. Use one short local ribbon for the field. The evaluated bank alone has over 255,000 triangles, so repeating the Blender assembly across 14.9 km would waste the laptop budget. Measure the reduced version on an integrated GPU. No game mesh or performance result is implied by these renders.

### R03-B · Reactive field on an open track edge

[Reactive_Edge.html](../Art/Dimension/Preview_R01/Reactive_Edge.html) uses the approved C01 game mesh rendered from above. Select a state, scrub through contact or replay at quarter, half or normal speed. The framing, glow and motion are a visual study. Test the final effect from the chase camera.

**Design choice.** Keep the existing R03 physical rail available. Give the course designer a choice of rail or open field, independently by section and side. Start by trying an open edge on a bank overlooking the cloud sea. Both options retain the same racing width and contact response. Physical rails remain useful where a continuous silhouette helps the driver read a turn.

| Situation | What the driver sees | Initial values to test |
|---|---|---|
| Clear | Two thin cyan lines follow the deck. The skyline remains open. | Zero field above the lines beyond 1.8 m of hull clearance. |
| Approaching | A translucent cyan sheet rises from the nearer outer line and fades at both ends. The inner line stays steady. | Ease from zero to about 1.1 m high over the last 1.8 m. Limit the visible length to roughly 10 m. |
| Impact | A bright cyan-white spot forms alongside the touching part of the pod. A small outward bow travels through the sheet while its root stays attached. | Peak around 35 ms. Use a gentle 5 cm bend on a scrape and up to 23 cm for hard contact. Concentrate it within 1–2 m of the hit. |
| Sliding and release | A sustained scrape leaves a restrained glow. The bend springs back once and the sheet subsides as the pod pulls away. | Settle in about 0.3 s. Require separation before a fresh flash. Suppress the sharp pulse under steady lights and remove overshoot under reduced motion. |

**Godot implementation notes for Claude**

1. Keep the two edge modes independent of vehicle physics. In [track.gd](../Game/scripts/track.gd), skip the raised wall and raised strip geometry on field sections. End a rail cleanly at a section boundary. Keep tunnel walls and roof connections intact. Avoid a floating light strip at the old wall height.
2. In [road.gdshader](../Game/scripts/road.gdshader), the two current lines sit 0.45 m and 0.95 m inboard. Align the outer emitter visually with the collision limit on open sections and keep the inner marking parallel. Preserve cyan through the finale and use separate accents for boost and banking. A hit must read at the same place the ship stops.
3. Reuse the four projected footprint corners in [player_craft.gd](../Game/scripts/player_craft.gd) to find the smallest clearance on each side before penetration correction. At impact retain the side, longitudinal contact position and inward speed already available in `_collide_walls`. Scale the peak by normal speed. Do not trigger an edge flare for a landing, rival contact or a near miss. Keep the existing impulse, friction, damage and music response.
4. Draw a short, pooled ribbon on the affected side, oriented by the track’s local right and up vectors. Keep the bottom row fixed and displace the upper vertices outwards with a soft falloff around the hit. Let the proximity effect follow the hull, while the initial impact stays at its track coordinate and fades. A second short ribbon can carry that fading impact at high speed. Use a single emissive material and soft vertex alpha. Skip full-course transparency, refraction, dynamic lights and shadows.
5. Match the collision rules over gaps, jumps and landings. Never bridge a missing deck with a field. Where airborne contact is possible, extend the glow to contact height. Check both edges during a roll, close passes with the rival, continuous rubbing, a restart during contact, and a crossing between rail and field. Compare frame time against the rail version on integrated graphics with bloom off.

### First environment test · proposed for Claude

**Route.** Start among towers, use the three tunnels to transition to open terrain, frame jump 2 with basalt fins, and repeat their angles in the towers on the return to the city. Place geography by track distance. Trigger lighting changes by the song clock. At the second drop, light up all visible districts so early and late racers see the same event.

**Trial section.** Use the last chicane before the second jump, the 110 m gap, its landing and the banked left that follows. Start with simple placeholder shapes. Compare a bare run with the cloud sea, then add a nearby fin and a tower, then the background. Change one layer per run. At 324 km/h the pod travels 90 m per second. Keep at least 180 m of clear sightline for decisions there, and about 210 m at peak boost.

**Prototype baseline.** The current Mobile renderer uses a 12 km camera far plane, a 220 m sun shadow range and road pieces up to about 240 m long. Retain the camera range for the first comparison. Separate the road and gameplay cues from scenery detail. Split scenery into local spatial groups, including across switchbacks where a later section is visible. Test groups roughly 250–500 m across. Group repeated rocks or towers per cell and material. Keep the scene stable when reversing or viewing it upside down.

| Approximate camera distance | Alien Frontier | Atmospheric Megacity |
|---|---|---|
| 0–250 m | Sculpted rock edges and a few individual tree crowns | Recessed terraces, bevels and opaque smoked glass |
| 250 m–1 km | Simplified, instanced fins with large colour shapes | Tower shells with shared facade textures and emissive window masks |
| 1–3 km | Low-poly ridges and a recognisable arch | Several buildings merged into a simple silhouette per district |
| Beyond 3 km | Distant horizon art and a planet in the sky | Skyline silhouettes in haze, retaining world-space geometry for districts the player will approach |

These are initial test bands. Use projected size and visible changes in perspective to tune them. A 100 m facade at 2 km covers about 37 vertical pixels at 1080p and a 72° vertical field of view. Preserve the outline and simplify the windows. Use a margin when switching detail levels to prevent flickering. Keep transparent layers sparse and disable shadows for distant scenery. Fog conceals transitions. Mesh visibility and detail controls reduce rendering work.

**Performance test.** Compare exported runs on the target integrated GPU at 1080p. Record median and 95th-percentile frame times, draw calls and rendered primitives. Target 60 fps, about 16.7 ms per frame. Check for spikes and visible transitions during jumps, rolls and fast turns. No environment measurements have been taken yet. Review each R01 sheet independently. Only begin Blender work for an asset after Artem approves its sheet.

Godot references include [visibility ranges](https://docs.godotengine.org/en/stable/tutorials/3d/visibility_ranges.html), [MultiMesh grouping](https://docs.godotengine.org/en/stable/tutorials/performance/using_multimesh.html) and [renderer support for volumetric fog](https://docs.godotengine.org/en/stable/tutorials/3d/volumetric_fog.html).

**Cloud test.** Keep track collision, gap and recovery logic intact. Skip the visual supports in `world_fx.gd` and keep `ground_y` as a placement reference. Replace the appearance of the existing floor with an opaque cloud surface below the lowest road. Test two scales of slowly scrolling noise in world space, tinted by the existing sky palettes. Fade the bases of cliffs and towers to the same cloud colour with an uneven height mask. Soften the horizon with distance fog. Add a few translucent wisps only where needed.

**Review at speed.** Start at jump 2 and its landing. Check the banked turn, an inverted loop and a missed jump for exposed scenery bases or a visible edge to the cloud layer. Keep the landing and route markers clear in every palette. Compare frame times with the current prototype at 1080p on integrated graphics.

### Visual priorities

The scene should read at racing speed. Keep the route edge and rivals easy to pick out against a quieter middle distance. Use a large silhouette in the sky or landscape to give a sense of direction. Save the strongest contrast change for a musical event. Establish the final colours and location with the chosen song.

| Element | First technique to try | What to watch for |
|---|---|---|
| Glass | Use an opaque tinted canopy with a bright grazing edge and a stylised sky reflection. For building glass, paint interior bands behind a sliding highlight. Reserve transparent panes for a few actual views through a surface. | Check that glass reads in motion with reflections turned down. Avoid several transparent layers across the whole screen. |
| Fog | Shift distant geometry toward the sky colour. Stack a few broad silhouettes at different depths and use local mist very sparingly. | The outside rail, turn marker and rival must stay legible through every transition. |
| Light | Bake broad colour and shadow into static surfaces or vertex colours. Animate strips via shared emissive materials. Use one dominant sun direction and a cheap grounding shadow under each craft. | Avoid placing a live light on every lamp. Pulses should leave braking and steering cues stable. |
| Speed | Place regular seams and small markers close to the camera. Use slower parallax for the middle distance and a largely stationary skyline. Keep the view behind the engine rings clear. | Watch a run with motion blur and camera widening disabled. Speed should still read. |
| Scenery | Reuse modular road edges and grouped distant structures. Vary silhouette and orientation. Simplify far detail and hide transitions behind curves. | Inspect shimmering, repeated patterns, sudden changes of detail and reflection cost at speed. |
| Pack | Use a shared craft mesh with per-rival colour and markings. Try simpler distant versions and shorter rival effects. | Profile the starting grid and several overlapping vehicles in one turn. |

**Art review.** Use the object register in section 1. An approved composition sketch can establish the mood of a course. Each model still needs its own approved multi-view sheet.

**Blender handoff.** Keep editable source files and separate game exports. Use metres, +Y up and −Z forward in the exported GLB. Check the pivot, applied scale, silhouette from behind and simple collision proxy. Keep animated parts separate and measure actual draw calls in Godot.

### Performance test, proposed targets

Aim for a stable **60 fps at 1920 × 1080** with a lower 1600 × 900 internal resolution option. That allows about 16.7 ms per frame at 60 fps. No performance has been measured yet. Start on the M4 MacBook Air and repeat on a representative Windows laptop with integrated graphics before claiming general laptop support.

1. Claude compares Godot's Mobile and Compatibility renderers with the same small scene. Choose from measured frame times, appearance and target hardware support. Keep the base look independent of volumetric fog, real-time reflections and expensive post-processing.
2. Run an exported build for ten minutes. Capture median and 95th-percentile frame times, slow frames, draw calls, resolution and hardware. Repeat with a full starting grid, the busiest vista and the largest musical change.
3. Disable mist layers, shadows, distant detail and rival effects one by one to identify the cost. Lower expensive scenery settings before removing any useful racing information. Retest after the laptop warms up.

## 6. Build plan and responsibilities

| Stage | Lead and deliverable | Move on when |
|---|---|---|
| 01 · Music | Dimension chosen. Save the credit and change notices with the build. | A specific recording is chosen and documented for in-game use. This unlocks planet design. |
| 02 · Driving test, possible in parallel | Claude builds a neutral course with one rival, two viable lines, steering, airbrake, boost, timer and immediate restart. | Artem can win or lose on driving alone and wants to replay the corner with sound off. |
| 03 · Musical response | Claude connects the test beat map, impact filter, clean-driving feedback and small timing bonus. | A clean run, a wall hit, a stopped run and a restart all preserve clear control and correct timing. |
| 04 · Planet 01 | After stage 01, Artem approves the setting and sketch briefs. ChatGPT prepares the sheets and builds only objects with an approved sketch revision. | Each major musical shift has a visible change and at least one real driving decision fits the arrangement. |
| 05 · Playable section | Claude integrates the licensed audio and approved models into a 45–75 second representative run. ChatGPT revises assets against the frame-time measurements. | Fast and slow runs see the main event, first-time players can read the turn and the laptop profile is acceptable. |
| 06 · Full race | Extend to the complete song, add rivals in stages, tune the finish and test credits, accessibility and distribution. | The full route is fun across multiple runs and the public build includes only cleared assets. |

Defer further planets, online multiplayer, vehicle progression and a large menu system until the first race proves itself. Pick the final pack size from playtesting and performance.

### Brief for Claude's next session

> Remove the blue exhaust ribbons from the player in [player_craft.gd](../Game/scripts/player_craft.gd). Stop feeding the player’s CraftTrails mesh. Preserve trail_amount for [chase_camera.gd](../Game/scripts/chase_camera.gd) until renamed and keep reset and benchmark paths safe if removing the node. Leave the amber rings, rival colours, peripheral speed lines and cyan road edges intact. Check the chase view at idle, full speed, boost and restart.
>
> Add the open cyan field as an alternative to the existing physical rail following R03-B above. Compare both options on the same bend with identical collision and steering settings. Keep the art and HUD legible in both biomes. Capture a clean pass, a glancing scrape and a hard impact with frame times. Leave the Blender masters untouched.

### Playtest record

| Test | Pass condition | Status |
|---|---|---|
| Two lines, five runs each | Both lines can produce a pass. The player can explain the tradeoff. | Pending |
| Muted run | The race can be won without listening for the beat. | Pending |
| Mistimed entry | The base reward remains. Waiting for the beat costs more than it gains. | Pending |
| Brush, hard hit, sustained contact | Distinct feedback, no repeated music suppression, controls remain responsive. | Pending |
| Early, late and stationary at the big cue | A visible change occurs on the same downbeat. The road remains passable. | Pending |
| Loop, pause and restart | No repeated one-time events or lingering impact filter. | Pending |
| Laptop and pack test | Record frame-time measurements and identify the slowest scene. | Pending |

## 7. Project references and decision history

This document governs art approvals and creative decisions. Relative links work from the project’s Design folder.

- [Current Dimension level and cues](../Game/data/level01_dimension.json)
- [Dimension race audio](../Game/audio/Dimension.mp3)
- Godot references for [music synchronisation](https://docs.godotengine.org/en/stable/tutorials/audio/sync_with_audio.html) and [renderer selection](https://docs.godotengine.org/en/stable/tutorials/rendering/renderers.html)

### Decision log

- **17 December 2026 · Joint review.** Artem approved all reviewed assets except the placement and form of the P07 trees. M02 replaces them with low coral shrubs on the rock slopes. The city gardens remain unchanged.

- **17 December 2026 · Batch 01.** Artem accepted R08 R02 and authorised all remaining Dimension assets for one review. R08 M02 replaces the curved finish. C02, P01, P05–P08, P10 and P11 have first Blender models. Visual decisions remain open.

- **17 December 2026 · R08 R02.** Artem requested a closer match to R07. The new sketch uses a straight beam with a chequered insert and steady amber light. The curved M01 remains in the previous review scene.

- **17 December 2026 · R07 and R08.** Continued with the start and finish sketches in the agreed track order. M01 models and the rolling start sequence are ready for review. Approval of earlier track models remains open.

- **17 December 2026 · Track signals.** Artem accepted C01 M04 and asked to continue with the next assets. R04, R05 and R06 were selected in track review order. Their first Blender models await visual approval. The Godot project remains unchanged.

- **17 December 2026 · C01 M04.** Rebuilt the canopy seating after Artem flagged the jagged seam in the Blender viewport. Artem subsequently approved M04.

- **17 December 2026 · C01 M03.** Artem authorised R03 with a cleaner connection at each intake. M03 now has integrated lower supports and flush amber lines. It awaits model approval.

- **17 December 2026 · C01 R03.** Artem requested a midpoint between M02 and R02. The new tapered nose with a rounded tip is ready for sketch review.

- **17 December 2026 · C01 R02.** Artem requested a broader swept nose and two corrections beside the intakes. The new six-view sketch is ready for review. M02 remains the active model.

- **17 December 2026 · Track M01.** Artem asked to start modelling and removed blue engine lines from the player design. R01, R02, R03 and the R03-B contact study are ready for a joint visual review. Claude still needs to update the prototype. Other model approvals remain open.

- **17 December 2026 · Open edge and legibility.** Artem liked the preview set and technical screens. Preserve the rail option and add the cyan field as an alternative. The new interface separates text from diagrams. Removed the retired Vela archive, timing audio, cue file and early brief.

- **17 December 2026 · Title and interface.** Artem chose Anti Gravity Racer as the working title. The updated main menu and four technical screens are ready for review.

- **17 December 2026 · P09.** Artem approved the ringed planet artwork. Size and placement remain open for testing.

- **17 December 2026 · Interface and remaining artwork.** Added 14 pending concepts and two optional city studies. The interface and the new sheets are awaiting review. No new models were commissioned.

- **17 December 2026 · P03 glass.** Artem agreed to test sky reflections with a neutral facade and masked windows. M02 changes the material only. M01 remains available for comparison. Model approval is pending.

- **17 December 2026 · Environment sketches.** Artem approved P02 and P03 R01 for modelling. Both M01 sources and six-view renders are ready for review. The distance bands still need testing in Godot.

- **17 December 2026 · Dimension biomes.** Artem selected Alien Frontier and Atmospheric Megacity. The checkpoint 6 paintovers establish the two visual references. Asset approvals remain separate.

- **17 December 2026 · C01 approved.** Artem chose M02 as the editable Blender master for Dimension. Keep its lowered canopy and long single-point nose. Retain M01 for comparison.

- **17 December 2026 · C01 correction.** Artem retained the original sketch and requested a Blender correction directly. This supersedes the proposed nose choice and additional sketch pass. This produced M02.

- **17 December 2026 · C01 shape review.** Artem found the M01 canopy too prominent and wanted to reconsider the nose. [C01_Nose_Studies.png](../Art/Dimension/C01/Studies/C01_Nose_Studies.png) compares A (sculpted needle), B (shorter blade) and C (split needle) with a lower, recessed cockpit. These are exploratory sketches. Reconcile nose length between the top and side views, especially for B, and check pilot clearance in the selected six-view revision. M01 stays unchanged pending sketch approval.

- **17 December 2026 · C01.** Artem accepted sketch R01 and authorised Blender work. M01 is ready for review. Game export and handoff await model approval.

- **17 December 2026 · Presentation format confirmed.** One six-view PNG per future object revision. Keep C01’s existing sketches for reference.

- **17 December 2026 · Confirmed by Artem.** Free game, point-to-point races, one song per planet, pack racing, one prototype rival, responsive drift with airbrake, small timing advantage. Music permission and song choice precede world design.
- **17 December 2026 · Art direction confirmed by Artem.** Review each object from all six sides before any Blender work. Maintain individual approval records. Earlier unapproved artwork and models were removed.
- **17 December 2026 · Music budget confirmed by Artem.** €0. No paid music. Prioritise recognisable electronic tracks with free, documented game rights.
- **Level order confirmed by Artem.** Work exclusively on Dimension until Artem declares it finished. Start with C01. Showdown is queued for later.
- **18 December 2026 · Confirmed by Artem.** Race against holo opponents and Time Trial against your personal best are the two game modes. The one-rival prototype served its initial purpose. The capture is a promising work in progress. Improve VFX and stage additional models across both Dimension biomes.
- **Open.** Final game name, biome sequence, field size, release platforms and exact hardware baseline.
- **18 December 2026 · Main game.** Merged the VFX playtest. Replaced the solid gates with paired projectors and the shrubs with moss. Retired overpasses and excluded the waterfall and plateau. Keep new variants out of the game pending review.

- **18 December 2026 · Moss revision.** Artem requested violet, sporadic growth with volume. Keep review files in ordinary folders and supply the PNGs and Blender master individually.

- **18 December 2026 · Gates and skyline.** Remove both projected words. P25 Orbital Terraces is retired for now. Keep the existing P08 stepped blocks. Preserve the editable P25 source in the previous review.

- **Next entry.** Record date, decision, reason, evidence and any earlier assumption it replaces. Update the relevant section so Claude and ChatGPT work from the same choices.
