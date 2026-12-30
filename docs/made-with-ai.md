# Made with AI

[Back to the front page](../README.md)

The game was vibe coded between 17 and 22 December 2026: two AI models wrote the code and made the assets, directed through chat, without hand-written code. This is not a controlled experiment, only a record of what was used.

## Roles

| | |
|---|---|
| **Claude Opus 5.5** (Anthropic), high effort | Game code, shaders, physics, hologram rivals, menus, music-driven effects, sound effects and menu music, test and build tools, the three platform builds, documentation |
| **ChatGPT, Astra 6.3** (OpenAI), High | Concept art, Blender models (pod, towers, rock fins, gates), game design document, interface and visual effects design, name and app icon, an alternative sound set |
| **Human** | Idea, song choice, decisions, play-testing on a Mac, annotated screenshots and recordings |

## Resources

| | Claude | ChatGPT |
|---|---|---|
| Prompts | about 5,000–6,000 words (estimate) | 2,044 words in 61 messages |
| Output | ~10,200 lines of GDScript, ~1,200 lines of shaders, ~1,100 lines of Python tools | 24 concept images, 19 Blender projects, 16 game models, 64 sound effects in two versions, 1 menu track, ~2,300 lines of helper scripts, design documents |
| Usage | about 1,500–2,000 model calls, 0.6–0.8 billion tokens processed (over 99 % re-reading cached context) and about 1 million tokens generated (estimate) | not available |

The Claude figures are an estimate. One stretch of the work was measured exactly (265 calls, 103 million tokens, 174 thousand generated, 22 prompts with 983 words) and scaled by its share of the changes in the patch notes, about one sixth. The ChatGPT figures are its own count. The two are not directly comparable.

## How the models performed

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
