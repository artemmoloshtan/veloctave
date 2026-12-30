# Performance

[Back to the front page](../README.md) · [Developer readme](../Game/README.md)

Paths such as `scripts/` and `tools/` are inside the `Game` folder.

## Version 1.0

Measured on 22 December 2026 with the built-in benchmark: the release build, an autopilot driving the full race (163 s, 25,243 frames), all graphics settings at their defaults (everything on), 1920×1080, 2× MSAA, vsync off.

| MacBook Air M4 | Median | 95th percentile | 99th percentile |
|---|---|---|---|
| Frame time | 6.0 ms (about 168 fps) | 9.2 ms | 16.7 ms |
| GPU time | 5.7 ms | 7.5 ms | 8.8 ms |
| CPU (game logic) | 0.7 ms | 1.8 ms | 2.4 ms |

- 1.0 % of frames took longer than 16.7 ms (one frame at 60 Hz), 0.03 % longer than 33 ms. The worst single frame was 61 ms.
- The heaviest parts are the City straights at the start and the final City section, at a median 7.5–8.8 ms of GPU time.
- Up to 1.3 million triangles and 860 draw calls per frame.
- Linux has not been measured; for Windows see version 1.1 below. Version 1.1 has not been measured on a Mac yet. The game uses Godot's Mobile renderer (Vulkan); recent dedicated GPUs should be fine, older integrated graphics will probably need the clouds off and a lower render scale.
- If it stutters (Settings > Graphics): turn off Volumetric clouds (the most expensive effect), Reflections or Shadows, or lower Render scale. P shows a performance overlay.
- In the background the game draws 10 frames a second, and 30 on the pause screen.

Full results: [benchmarks](benchmarks/).

## Version 1.1 on Windows

Measured on 30 December 2026 the same way (release build, full race, default settings, 1920×1080, 2× MSAA, vsync off, 163.6 s, 63,746 frames) on Windows 11 with a Ryzen 9 5900X and an RTX 3070.

| RTX 3070 | Median | 95th percentile | 99th percentile |
|---|---|---|---|
| Frame time | 2.2 ms (about 455 fps) | 4.0 ms | 6.7 ms |
| GPU time | 1.5 ms | 1.9 ms | 2.1 ms |
| CPU (game logic) | 0.4 ms | 1.0 ms | 3.2 ms |

0.01 % of frames took longer than 16.7 ms and none longer than 33 ms.

## Measuring it yourself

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
