# LAST FRONTIER: BATTLE ZONE: Stage 1

Technical foundation build. **Not yet run or verified in Godot.** See `documentation/PROJECT_STATUS.md`.

## Open and run
1. Install Godot 4.3 (or your chosen 4.x; Godot rewrites `project.godot` on first open).
2. In Godot, choose **Import** and select `project.godot` in this folder.
3. Press **F5** (Run Project). The main scene is `res://scenes/main.tscn`.

Desktop controls: WASD move, Shift run, Space jump, mouse wheel zoom, click to capture mouse, Esc pause.
Touch controls (Android or touch screen): left joystick move, right-side drag look, JUMP, RUN, pause top right.

## Run automated tests
```
godot --headless --path . --script res://tests/test_runner.gd
```

## Build for Android
See `documentation/ANDROID_BUILD_GUIDE.md`.

## Folder map
See `documentation/GAME_ARCHITECTURE.md`.
