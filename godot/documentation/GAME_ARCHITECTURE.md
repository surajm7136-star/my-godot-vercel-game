# Game Architecture

## Folder layout
```
scenes/          Scene files (.tscn). Only composition lives here.
  main.tscn      Entry scene: wires everything together.
  player/        Player scene.
  camera/        Camera rig scene.
scripts/         Behaviour (.gd). One responsibility per file.
  core/          Autoloads and engine-level helpers (settings, performance).
  input/         Input layer: actions, touch widgets.
  player/        Character controller.
  camera/        Third-person camera rig.
  ui/            HUD, pause, settings, UI root.
  test_level/    Temporary primitive test environment.
  combat/        (empty, Stage 2+)
  weapons/       (empty, Stage 2+)
  npcs/          (empty, Stage 2+)
  vehicles/      (empty, Stage 2+)
  maps/          (empty, production map pipeline)
  audio/         (empty, audio manager; bus setup lives in core/game_settings.gd for now)
  save/          (empty, save/load beyond settings)
  multiplayer/   (empty, no code yet; see roadmap)
  character/     (empty, character creator)
assets/          Imported art, audio, fonts. Empty in Stage 1.
resources/       Godot .tres resources (materials, presets). Empty in Stage 1.
documentation/   Project docs (this folder).
tests/           Automated tests.
```

## System boundaries
| System | Lives in | Talks to |
|---|---|---|
| Input | `scripts/input/game_input.gd` (autoload) | Player, camera, touch widgets |
| Settings | `scripts/core/game_settings.gd` (autoload) | Camera (sensitivity), viewport, audio, engine FPS |
| Player | `scripts/player/player_controller.gd` | Input (reads), camera rig (yaw), HUD (state signal) |
| Camera | `scripts/camera/third_person_camera.gd` | Input (look deltas), settings, player (target) |
| UI | `scripts/ui/ui_root.gd` | Pause state, HUD, touch overlay, settings |
| Level | `scripts/test_level/test_level.gd` | Provides spawn point and geometry |

## Rules
- **Autoloads are few.** Only `GameSettings` and `GameInput`. Everything else is a scene or a node.
- **Systems talk through signals or small method calls.** No system reaches into another's children.
- **Pure logic is static and testable.** Examples: `camera_relative_direction`, `speed_for`, `shape_input`, `sanitize_value`.
- **Pausable vs always-on.** Gameplay nodes pause with the tree. UI and input nodes use `PROCESS_MODE_ALWAYS`.
- **Input is abstracted.** Gameplay asks for actions (`jump`, `sprint`) and a move vector. It never asks which device produced them.

## Known architecture debt (Stage 1)
- The test level builds its geometry in code. The production map should use authored scenes.
- UI is built in code, not in editor-authored scenes. This keeps Stage 1 reviewable without an editor, but it is harder for artists and designers to adjust. Revisit before the first real UI pass.
- `GameInput` registers actions in code. A future move to editor-authored InputMap entries is fine, but must keep the same action names.
