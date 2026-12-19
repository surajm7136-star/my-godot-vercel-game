# LAST FRONTIER: BATTLE ZONE: Project Overview

**Status:** Stage 1, technical foundation. Not yet run or verified. See `PROJECT_STATUS.md`.

## Vision
A realistic, third-person, open-world action game for Android and Windows PC.

## Priorities
1. **Android performance first.** Every system is built for the Mobile renderer and a phone's thermal and memory budget.
2. **Keep PC open.** Nothing in the Android path blocks higher-fidelity PC features later. Those are added behind quality settings, not forked into a second codebase.
3. **Modular systems.** No system lives inside one giant script. See `GAME_ARCHITECTURE.md`.

## Engine and tooling
- Godot 4.3 (match the version installed in your editor; Godot will rewrite `project.godot` on first open).
- GDScript as the primary language.
- Mobile renderer, 3D project.
- Target display: 1280x720 reference space, `canvas_items` stretch, `expand` aspect.

## What Stage 1 contains
- Third-person character controller (capsule placeholder).
- Camera rig with orbit, zoom, pinch, and collision.
- Touch controls: left joystick, right drag area, jump, sprint, interact placeholder, pause.
- Settings (graphics, shadows, render scale, sensitivity, volume, invert Y) with save/load.
- Pause menu and HUD with FPS, frame time, and draw calls.
- Temporary primitive test level (not the production map).
- Automated tests for pure logic.

## What Stage 1 does not contain
Production city, real character, animation, combat, weapons, NPCs, vehicles, audio assets, save games beyond settings, multiplayer, and the character creator. See `DEVELOPMENT_ROADMAP.md`.
