# Changelog

## 0.1.0-stage1 (unreleased, untested)
### Added
- P4: enemies chase the player through an A* navigation grid built from the test level, and hit for 9 on a 1.1 s cooldown. Player health (100) shows in the HUD; dying respawns the player (placeholder rule).
- P2: placeholder enemies (red capsules, not final models) take weapon damage and die; kills counted in the HUD. Enemies have no AI yet.
- Weapon wired into the game: F or FIRE button fires a hitscan ray from the camera centre, R or R button reloads. Ammo and reserve show in the HUD. No enemies yet, so shots only count impacts.
- Port milestone P1 from the Three.js prototype: health, weapon ammo and reload rules, and tuning constants, with headless tests. See `documentation/PORT_FROM_THREEJS.md`.

### Changed
- Added headless tests for joystick direction (down, left, right, up-right diagonal) through the full input-to-world chain. Joystick mapping was already correct in code; tests now prove it in CI.
- Touch overlay is always visible (device detection was hiding it on the Web build).
- The mouse is no longer captured on Web or touch devices (pointer-lock banner).
- HUD shows the detected web, mobile and touch flags for diagnosis.
- Touch overlay is laid out from the real viewport size (explicit positions, not anchors), with higher opacity and a visible label.

### Added
- Godot 4.3 project `LAST FRONTIER: BATTLE ZONE`, Mobile renderer, 1280x720 canvas_items/expand stretch.
- Autoloads: `GameSettings` (persistent settings, graphics, audio buses), `GameInput` (input actions, touch state).
- Third-person character controller (`PlayerController`): walk, run, sprint, jump, coyote time, jump buffer, gravity, camera-relative movement, smooth rotation.
- Third-person camera rig (`ThirdPersonCamera`): follow, mouse and touch orbit, wheel and pinch zoom, SpringArm3D collision.
- Touch overlay: virtual joystick, look area, jump, sprint, interact placeholder, pause.
- Settings menu: graphics quality, shadow quality, resolution scale, camera and touch sensitivity, master volume, invert Y.
- Pause menu and HUD with FPS, frame time, and draw calls.
- Temporary primitive test level with spawn point.
- Android export preset (hand-written, not yet validated in editor).
- Automated headless tests for pure logic.
- Documentation set.

### Not yet verified
Everything above. See `PROJECT_STATUS.md`.
