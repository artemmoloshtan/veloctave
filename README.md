<h1 align="center">veloctave</h1>

<p align="center"><b>Anti-gravity racing game with music focus. Currently with one track: Dimension by Creo.</b></p>

<p align="center">
  <img src="docs/screenshots/race_02.jpg" width="99%" alt="veloctave: flying through the City">
</p>

<!-- GAME DESCRIPTION GOES HERE
## The game

-->

## Download

| Platform | Status | First start |
|---|---|---|
| [**macOS**, Apple Silicon](https://github.com/artemmoloshtan/veloctave/releases/latest/download/veloctave-1.1-macos-apple-silicon.zip) (macOS 11+) | Tested on a MacBook | Unzip and open `veloctave.app`. It is not signed with an Apple Developer ID or notarised, so macOS will probably block it the first time. Then open **System Settings > Privacy & Security** and click **Open Anyway** (macOS 14 and older: right-click the app > Open). |
| [**Windows**, x86_64](https://github.com/artemmoloshtan/veloctave/releases/latest/download/veloctave-1.1-windows-x86_64.zip) | Tested on Windows 11 with an RTX 3070 (an automatic full race) | Unzip and run `veloctave.exe`. It is unsigned: in the SmartScreen warning choose **More info** > **Run anyway**. Needs Vulkan or Direct3D 12. |
| [**Linux**, x86_64](https://github.com/artemmoloshtan/veloctave/releases/latest/download/veloctave-1.1-linux-x86_64.zip) | Untested on real hardware | Unzip, `chmod +x veloctave.x86_64` if needed, run it. Needs Vulkan drivers. |

All versions are on the [releases page](https://github.com/artemmoloshtan/veloctave/releases/latest).

## Controls

| Action | Key |
|---|---|
| Steer | A / D or ← / → |
| Accelerate (automatic by default) | W or ↑ |
| Brake | S or ↓ |
| Boost | Space |
| Pause | Esc |
| Restart | R |
| Fullscreen | F |

All keys and driving tips: [docs/controls.md](docs/controls.md).

## Screenshots

<p align="center">
  <img src="docs/screenshots/race_01.jpg" width="49%" alt="veloctave: racing a hologram in the City">
  <img src="docs/screenshots/race_05.jpg" width="49%" alt="veloctave: boosting through the Outlands">
  <img src="docs/screenshots/race_06.jpg" width="49%" alt="veloctave: the Outlands at night">
  <img src="docs/screenshots/race_08.jpg" width="49%" alt="veloctave: the City at night">
</p>

## Performance

- Version 1.0 ran a full race on a MacBook Air M4 at about 168 fps (median) at 1920×1080 with everything on.
- A Windows 11 PC with an RTX 3070 runs version 1.1 at about 455 fps (median) at the same settings. Linux has not been measured.
- Older integrated graphics will probably need the clouds off and a lower render scale.
- If it stutters, open Settings > Graphics and turn off Volumetric clouds, Reflections or Shadows, or lower Render scale.

All measurements: [docs/performance.md](docs/performance.md).

## Run or build it from source

Open `Game/project.godot` in Godot 4.8 and press **F5**. On a Mac you can also double-click `Play_veloctave.command`.

| Folder | Contents |
|---|---|
| [`Game/`](Game/) | The Godot project, with the [developer readme](Game/README.md) and [patch notes](Game/PATCH_NOTES.md) |
| [`Design/`](Design/) | Game design document and visual effects spec |
| [`docs/`](docs/) | Pages on [design](docs/design.md), [models](docs/models.md), [sound](docs/sound.md), [physics](docs/physics.md) and [performance](docs/performance.md), plus screenshots and benchmark results |
| `Build_veloctave.command` | Builds the macOS, Windows and Linux versions (macOS with Godot 4.8) |
| `Play_veloctave.command` | Runs the game from the project (macOS) |

## Credits and licences

Made with Godot 4.8 and Blender. Music: [Dimension](https://creo.bandcamp.com/track/dimension) by Creo, CC BY 4.0. Credits and licences: [Game/CREDITS.md](Game/CREDITS.md) and in the game under Credits > Licences.

## Made with AI

Version 1.0 was vibe coded between 17 and 22 December 2026. Claude (Anthropic) wrote the code and ChatGPT (OpenAI) made most of the art and models, directed through chat, without hand-written code. The idea, the decisions and the play-testing are human. The full story, with what each model did well and badly: [docs/made-with-ai.md](docs/made-with-ai.md).
