# Dimension • Speed, lighting and visibility

**Main game • Godot 4.8 • 18 December 2026**

## Integrated effects and checks

[Main patch notes](../Game/PATCH_NOTES.md) · [Current design register](Anti_Gravity_Racer.md)

The VFX pass is integrated in Game. It adds low-cost grazing sky colour, warm bands over the shoulders, and two soft amber spots tied to yaw, throttle, boost and ground contact. It averages narrow road joins across a speed-dependent exposure distance. A six-sample peripheral pass follows a projected point along the track, fades with unreliable aim, and protects a soft region around the pod. This uses a screen-space approximation. It has no true per-pixel velocity or sky mask. The boost spray falls from 40 to 12 shorter particles and player trail haze drops. Holo trails retain their original treatment.

The initial VFX merge matched its baseline at 162.843 s. After the later corner changes, the violet moss build matched its new baseline at 163.208 s. Time Trial finished in 163.243 s. Both versions show the same resource warnings at shutdown. Headless checks cover gameplay and resource bindings. Visual quality and GPU cost still need a graphical playtest.

**First graphics check.** Start in Game. Set Motion Blur off to inspect road and engine lighting alone, then on to include the shutter and peripheral filter. Compare the bank, loop and overtake. Check the pod mask during drift at widescreen aspect ratios. The experiments below include alternatives such as a baked lighting lookup that remain unimplemented.

Start with one change on the night straight. At 330 km/h the windows rush by, yet the graphite pod almost disappears into the road between its two bright engines. Give the player enough reflected light and passing surface detail to feel the speed even with the exhaust and screen blur disabled.

## What to compare

Open the [36-second gameplay capture](../Video%20captures/Screen%20Recording%202026-12-18%20at%2015.00.17.mov). Times below count from the start of the clip. The timer in the HUD starts later in the race. The Fast Fusion reference is one still. Its bright road has long directional streaks, warm light spills across the shoulders, the mountain layers soften with distance and the craft remains distinct. These are visual targets. The still cannot establish the renderer, exposure time or boost timing.

| Clip time | What is visible | Pass condition for a repeat run |
|---|---|---|
| 00:04 | The bank turns across the frame at 364 km/h. | Road streaks follow the local road direction. The outside chevrons remain legible. |
| 00:07.90–08.30 | The left facade rushes by. The centre of the road and much of the hull merge at 330 km/h. | With trails off, both shoulders of the craft stand out. At least two surface cues pass underneath it. |
| 00:12–16 | The checkpoint opens onto peach sky and bright glass. The deck stays very dark. | A cool skylight reflection rolls across the bank. Windows retain colour and the checkpoint stays readable. |
| 00:20 | The road fills the screen as the player follows a red holo up the loop. | The effect stays attached to the deck through inversion. No sudden jump in the focus point. |
| 00:24–26.70 | The frontier opens. Repeated fins overlap the distant skyline. | One near silhouette sweeps by while an identifiable distant landmark stays easy to follow. |
| 00:28.24–29.78 | Amber spokes cross the view as the player closes on ACE and takes first. | Both engine rings, the holo and the next road edge stay separate through the pass. |

## Why a stronger blur alone falls short

[The deck shader](../Game/scripts/road.gdshader) already draws seams every 12 m, shoulder lamps and centre dashes. Its dark base, narrow range of panel colours and roughness of 0.60–0.78 leave little visible contrast in shadow. Smearing a near-black surface yields another near-black surface.

[The screen shader](../Game/scripts/motion_blur.gdshader) takes ten samples towards the same normalised point (0.50, 0.45) for the entire 3D image. It has no information about the distance or movement of individual objects. [The camera](../Game/scripts/chase_camera.gd) follows a lagged heading and rolls with the craft. The shader focus never follows that motion. At 324 km/h on a steady straight, the current strength tends to 0.467. At the side edge on the focus row that spans about 40 pixels at 1920 pixels wide. Full strength spans 86 pixels. These are calculations from the shader, not measurements of the reference. The HUD already draws after this pass. Keep that ordering.

## Pass 1 • Give the road light and texture

1. **Make a repeatable comparison.** Record the same line through `exit_straight` at 90–92 m/s in the dark palette. Lock the camera, vehicle input, sky and exposure. Toggle the screen effect and engine trails separately. Use the same on-screen time for each comparison.
2. **Work in metres.** Keep the existing 22 m open deck. In `road.gdshader`, use lateral `UV.x` and longitudinal `UV.y`. Try a mipmapped tile with brushed grain, alternating broad satin panels and thin recessed joins in the outer 3 m on each side. Sample it in track space. Keep the centre line, shoulder emitters and the boost markings as separate readable signals. Fade fine detail once it approaches subpixel size. Check for shimmer on a slow approach.
3. **Light the surface locally.** Mix a muted blue-grey sky tint with the road normal and view direction for a broad grazing highlight. Add a low-contrast, warm reflection beneath illuminated structures. Bake the position, width, colour and strength along the course into a small lookup texture keyed by distance and lateral position. Keep the highlight inside the decal and edge contrast limits. Test against the dusk bank and a cool night sky. No real-time mirrors or lamps per window.
4. **Separate the hull.** Let the same cool sky tint catch the pod shoulders and preserve the small dark centres in the amber nozzles. Test the silhouette with emission turned down. Do not lift the entire scene to reveal one vehicle.

**Stop and compare here.** If the unblurred night straight still reads as one black plane, adjust lighting and material contrast first.

## Pass 2 • Control where motion appears

**First laptop test.** Disable the full-screen pass and apply directional filtering to the road detail alone. For a starting shutter of 1/120 s at 90 m/s, the visible travel is 0.75 m. Average three weighted samples of the grain and panel detail along the road over this span, using signed forward speed. Fade the effect on distant pixels using the projected footprint. Keep decals, emitters and markings crisp. Reduce the filter at low speed. Let the road mesh supply perspective and banking. Compare it with the original pass at identical speed.

**Optional peripheral pass.** Only add this if the nearby walls still feel slow. Project a point about 35–55 m ahead on the current track segment after the camera settles. Use normalised viewport coordinates, bound the shift and smooth it in time. Reject points behind the camera or far off-screen. During jumps or inversion fade the effect out when the direction becomes unreliable. Clear history on reset, teleport and camera cuts. This approximates the travel direction on a curve.

- Start with four to six taps near the sides. Use a single original sample in the protected centre. Compare bandwidth and the cost of the screen copy with the effect switched off entirely. The existing shader explicitly samples LOD 0. Test a non-mipmapped screen sampler if no other effect needs those mipmaps.
- Protect the projected pod bounds with a feathered margin. Reject taps that pull bright engine pixels outside the margin. Keep the HUD on its separate layer. If the pass cannot isolate sky and distant objects cheaply, omit it and use the material-only version. A screen-space radial filter cannot recover object velocity or depth.
- Replace the fixed 0.12 per-update interpolation in `_update_lines` with a time-dependent factor such as `1.0 - exp(-dt / 0.13)`. Pass delta through callers. Compare acceleration and recovery at 30, 60 and 120 fps. Drive blur from actual speed and boost state independently of the FOV preference.

## Pass 3 • Make boost feel like acceleration

| Moment | First tuning experiment | What must remain visible |
|---|---|---|
| Cruise | Reduce the long amber haze and keep a compact hot core with a softer outer edge. | Twin circles, canopy and road behind the hull |
| First 0.10 s | Let the existing camera kick and hot engine cores lead. Compare with the 40-particle boost burst disabled. | Holo silhouette, braking cue and route |
| 0.10–0.35 s | If sparks add useful feedback, bring back a few short streaks behind the nozzles and fade them before they reach the lens. Add a brief warm patch on the deck below each nozzle. | Centre of the frame and the inside corner |
| Sustained boost and release | Hold a modest peripheral stretch. Ease back over roughly 0.25 s without a second kick. | Halo-free dark engine centres at cruise |

Use [craft_vfx.gd](../Game/scripts/craft_vfx.gd), [engine_fx.gd](../Game/scripts/engine_fx.gd), [engine_trail.gdshader](../Game/scripts/engine_trail.gdshader) and the existing camera controls. Keep the player exhaust amber. No blue ribbons. Reserve cyan for track guidance. Holo fade on overlap still takes priority. A wall scrape gets a local flash and bending field at the contacted edge. Keep boost and damage visually distinct.

**Reduced motion.** Check the camera kick, FOV, peripherals, embers and particle burst individually. The current blur and shake guards do not cover every effect. Keep static cues for boost, damage and field contact. Avoid full-screen flashes.

## Placement test with existing art

[World placement](../Game/scripts/world_fx.gd) places Frontier landmarks before filling the surrounding scenery. Preserve that order. P20–P24 are review candidates only. After approval, replace individual repeated silhouettes at the same density. Leave a clear view of upcoming choices.

- **City.** Keep open sky above the track. Compare the night road with its adjacent glass towers and watch the cyan gates dissolve into distance.
- **Frontier.** Look for small violet colonies on shaded P02 faces. Check that they recede into the rock at 104–185 m. Compare low detail with high detail through the same bank. Check that the P01 sightline and the approach to landing_2 remain open.
- Clear at least two seconds of upcoming decisions at the current speed, about 180 m at cruise. Check the camera swept through both edges, banking and jumps. Check nearby track sections in 3D. Use the existing LOD bands for repeated distant forms. Time proximity from distance along the road. Use music cues for broad light changes so a slower player still encounters every landmark in the right place.

## What to return for review

Use identical input and lighting for four short clips. Show current build, material only, material with directional filtering, then the best version with boost. Include the loop and the ACE overtake. Check in both modes and with reduced motion. Provide matched stills plus moving clips. The same seed alone does not guarantee a repeatable drive.

Measure a warmed-up build on the target integrated GPU at 1920 × 1080. Log median and 95th-percentile frame times, CPU and GPU separately where available, and draw calls. Aim for 60 fps (16.67 ms per frame). Treat 1 ms added GPU time as an initial experiment budget. If the budget slips, drop the full-screen pass first. Verify the benchmark camera follows the player and that each toggle changes the intended pass. No performance numbers have been measured for these proposals.

