# Models

[Back to the front page](../README.md) · [Developer readme](../Game/README.md)

Paths such as `scripts/` and `tools/` are inside the `Game` folder.

`models/Active` holds the game exports. `scripts/asset_lib.gd` loads those GLBs. The projected signs use `gate_projection.gdshader`. The P02 rock surfaces use `scenery.gdshader` across three detail levels. Retired models live only in `Art` now. See the [patch notes](../Game/PATCH_NOTES.md) for the register.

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

Not used: C02 (pearl and red livery), because the opponents are holograms as you asked; R01, R02 and R03 as meshes (the design doc's runtime plan keeps the deck in the road shader, which has the R01 slate deck, 12 m panel seams, twin cyan edge lines and small amber lights at each panel joint). The edges are open (R03-B, see [Open edge](design.md#open-edge-with-reactive-field-r03-b)); the R03 rail is not placed.
