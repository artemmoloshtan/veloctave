<h1 align="center">veloctave</h1>

<p align="center"><b>Anti-gravity racing game with music focus. Currently with one track: Dimension by Creo.</b></p>

<p align="center">
  <a href="https://github.com/artemmoloshtan/veloctave/releases/latest/download/veloctave-1.0-macos-apple-silicon.zip"><img src="https://img.shields.io/badge/%E2%AC%87%20macOS-Apple%20Silicon-ffffff?style=for-the-badge&logo=apple&logoColor=black" alt="macOS, Apple Silicon" height="40"></a>
  <a href="https://github.com/artemmoloshtan/veloctave/releases/latest/download/veloctave-1.0-windows-x86_64.zip"><img src="https://img.shields.io/badge/%E2%AC%87%20Windows-x86__64%20%C2%B7%20untested-0b1020?style=for-the-badge" alt="Windows x86_64, untested" height="40"></a>
  <a href="https://github.com/artemmoloshtan/veloctave/releases/latest/download/veloctave-1.0-linux-x86_64.zip"><img src="https://img.shields.io/badge/%E2%AC%87%20Linux-x86__64%20%C2%B7%20untested-0b1020?style=for-the-badge" alt="Linux x86_64, untested" height="40"></a>
</p>
<p align="center"><sub>The macOS app is not notarised by Apple. The first time you open it, macOS may block it; you can allow it in System Settings &gt; Privacy &amp; Security &gt; Open Anyway.</sub></p>

---

<p align="center">
  <img src="docs/screenshots/race_01.jpg" width="49%" alt="veloctave: the City">
  <img src="docs/screenshots/race_02.jpg" width="49%" alt="veloctave: the City">
  <img src="docs/screenshots/race_03.jpg" width="49%" alt="veloctave: the Outlands">
  <img src="docs/screenshots/race_04.jpg" width="49%" alt="veloctave: the Outlands">
  <img src="docs/screenshots/race_05.jpg" width="49%" alt="veloctave: the Outlands">
  <img src="docs/screenshots/race_06.jpg" width="49%" alt="veloctave: the Outlands">
  <img src="docs/screenshots/race_07.jpg" width="49%" alt="veloctave: the City">
  <img src="docs/screenshots/race_08.jpg" width="49%" alt="veloctave: the City">
</p>

## Running it

Download a zip from the [latest release](https://github.com/artemmoloshtan/veloctave/releases/latest).

| Platform | Status | How to open |
|---|---|---|
| **macOS**, Apple Silicon (macOS 11+) | Tested on a MacBook Air M4 | Unzip and open `veloctave.app`. It is not notarised: the first time, open **System Settings > Privacy & Security** and click **Open Anyway** (macOS 14 and older: right-click the app > Open). |
| **Windows**, x86_64 | Untested | Unzip and run `veloctave.exe`. It is unsigned: in the SmartScreen warning choose **More info** > **Run anyway**. Needs Vulkan or Direct3D 12. |
| **Linux**, x86_64 | Untested on real hardware (a headless run completed a full race) | Unzip, `chmod +x veloctave.x86_64` if needed, run it. Needs Vulkan drivers. |

## Performance

Measured on 22 December 2026 with the built-in benchmark: the release build, an autopilot driving the full race (163 s, 25,243 frames), all graphics settings at their defaults (everything on), 1920×1080, 2× MSAA, vsync off.

| MacBook Air M4 | Median | 95th percentile | 99th percentile |
|---|---|---|---|
| Frame time | 6.0 ms (about 168 fps) | 9.2 ms | 16.7 ms |
| GPU time | 5.7 ms | 7.5 ms | 8.8 ms |
| CPU (game logic) | 0.7 ms | 1.8 ms | 2.4 ms |

- 1.0 % of frames took longer than 16.7 ms (one frame at 60 Hz), 0.03 % longer than 33 ms. The worst single frame was 61 ms.
- The heaviest parts are the City straights at the start and the final City section, at a median 7.5–8.8 ms of GPU time.
- Up to 1.3 million triangles and 860 draw calls per frame.
- Windows and Linux have not been measured. The game uses Godot's Mobile renderer (Vulkan); recent dedicated GPUs should be fine, older integrated graphics will probably need the clouds off and a lower render scale.
- If it stutters (Settings > Graphics): turn off Volumetric clouds (the most expensive effect), Reflections or Shadows, or lower Render scale. P shows a performance overlay.
- In the background the game draws 10 frames a second, and 30 on the pause screen.

Full results: [docs/benchmarks](docs/benchmarks/).

## Repository

| Folder | Contents |
|---|---|
| [`Game/`](Game/) | The Godot 4.8 project. Developer notes: [Game/README.md](Game/README.md). Changes: [Game/PATCH_NOTES.md](Game/PATCH_NOTES.md). |
| [`Design/`](Design/) | Game design document and visual effects spec |
| [`docs/`](docs/) | Screenshots and benchmark results |
| `Build_veloctave.command` | Builds the macOS, Windows and Linux versions (macOS with Godot 4.8) |
| `Play_veloctave.command` | Runs the game from the project |

Made with Godot 4.8 and Blender. Music: [Dimension](https://creo.bandcamp.com/track/dimension) by Creo, CC BY 4.0. Credits and licences: [Game/CREDITS.md](Game/CREDITS.md) and in the game under Credits > Licences.

---

## Made with AI

The game was vibe coded between 17 and 22 December 2026: two AI models wrote the code and made the assets, directed through chat, without hand-written code. This is not a controlled experiment, only a record of what was used.

### Roles

| | |
|---|---|
| **Claude Opus 5.5** (Anthropic), high effort | Game code, shaders, physics, hologram rivals, menus, music-driven effects, sound effects and menu music, test and build tools, the three platform builds, documentation |
| **ChatGPT, Astra 6.3** (OpenAI), High | Concept art, Blender models (pod, towers, rock fins, gates), game design document, interface and visual effects design, name and app icon, an alternative sound set |
| **Human** | Idea, song choice, decisions, play-testing on a Mac, annotated screenshots and recordings |

### Resources

| | Claude | ChatGPT |
|---|---|---|
| Prompts | about 5,000–6,000 words (estimate) | 2,044 words in 61 messages |
| Output | ~10,200 lines of GDScript, ~1,200 lines of shaders, ~1,100 lines of Python tools | 24 concept images, 19 Blender projects, 16 game models, 64 sound effects in two versions, 1 menu track, ~2,300 lines of helper scripts, design documents |
| Usage | about 1,500–2,000 model calls, 0.6–0.8 billion tokens processed (over 99 % re-reading cached context) and about 1 million tokens generated (estimate) | not available |

The Claude figures are an estimate. One stretch of the work was measured exactly (265 calls, 103 million tokens, 174 thousand generated, 22 prompts with 983 words) and scaled by its share of the changes in the patch notes, about one sixth. The ChatGPT figures are its own count. The two are not directly comparable.

### How the models performed

**Claude: strong at**
- Systems and code: physics, the track, AI rivals, menus and settings, three platform builds.
- Shaders: interior-mapped windows, a volumetric cloud sea, holograms, reflections and the window equaliser.
- Testing its own work: it drives the race with an autopilot, checks lap times and crashes, and renders screenshots of exact moments before a build is delivered.
- Large, careful changes across many files, with patch notes kept up to date.

**Claude: weaker at**
- Problems that only appear on the real GPU. Most of its testing runs on a software renderer, so several issues that only showed on the Mac (Metal) took multiple rounds. Black buildings took three fixes over two days: first shadows, then tower materials that skipped the scenery shader, then the reflection probe picking up the dark road. Flickering pixel lines on the towers and z-fighting under the airbrakes needed screen recordings and frame-by-frame analysis.
- Visual judgement. The menu skyline equaliser, the hangar camera and the start lights each needed two to four rounds; an annotated screenshot or sketch usually settled a visual change in one.
- Long sessions. The conversation is summarised when it grows long, and small earlier decisions can get lost; written patch notes and a project memory reduce this.

**ChatGPT: strong at**
- Concept art, design documents, art direction and naming.
- Blender modelling from reference sheets, with consistent results once six-view sketches and approval stages were used.

**ChatGPT: weaker at**
- Precise modelling details: canopy intersections, intakes and the pod's nose needed several revisions.
- Assets that survive the trip into the engine: procedural Blender glass did not transfer, so four towers were rebuilt around texture masks.
- Sound: technically clean effects did not always fit the game, and its sound set was not adopted.

**Testing on real hardware:** Claude can open the game on the Mac through computer use: it clicked through the menus, took screenshots, dumped the reflection probe and ran the benchmark there. It cannot race in real time that way, because every action takes seconds, so the feel of the race was tested by a human. ChatGPT worked only from files and screenshots in this project. Performance was measured once early on and again only at release; a benchmark after every larger change would have caught costs sooner.
