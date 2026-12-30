# Physics

[Back to the front page](../README.md) · [Developer readme](../Game/README.md)

Paths such as `scripts/` and `tools/` are inside the `Game` folder.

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
