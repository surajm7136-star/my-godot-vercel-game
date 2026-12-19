# Input System

## Layers
1. **Raw input** (Godot): key events, touch events (`InputEventScreenTouch`, `InputEventScreenDrag`), mouse events.
2. **InputMap actions** registered by `GameInput` in code.
3. **Touch widgets** that call `press_action`/`release_action` or write to `touch_move` and `touch_look_delta`.
4. **Gameplay** reads `GameInput.get_move_vector()` and `Input.is_action_pressed/just_pressed`.

## Actions
| Action | Keyboard | Touch |
|---|---|---|
| `move_forward` / `move_back` / `move_left` / `move_right` | W A S D, arrows | Left joystick |
| `jump` | Space | JUMP button (bottom right) |
| `sprint` | Shift | RUN button (bottom right) |
| `interact` | E | USE button (placeholder, nothing listens yet) |
| `pause` | Esc | Pause button (top right) |

## Camera input
| Source | Behaviour |
|---|---|
| Mouse (cursor captured) | Orbit with mouse motion, scaled by `camera_sensitivity` |
| Mouse wheel | Zoom |
| One-finger drag on right half | Orbit, scaled by `touch_sensitivity` |
| Two-finger pinch | Zoom |
| Invert Y setting | Flips vertical orbit |

Desktop: click the game to capture the mouse. Esc pauses and releases it.

## Multi-touch design
- Each widget tracks only the finger that pressed inside it (`InputEventScreenTouch.index`).
- Buttons do **not** use Godot's GUI buttons. GUI buttons only respond to the first finger when touch is emulated as mouse, which breaks jump-while-looking.
- The look area ignores touches that start on a button.

## Known limitations (Stage 1)
- **Two-finger look.** If two fingers are down, the look area may rotate the camera as well as pinch-zoom.
- **Jump timing.** Jump uses `is_action_just_pressed` in physics. A short jump buffer (0.12 s) covers most timing gaps. Test on device.
- **Touch while paused.** Touch widgets keep receiving input while paused. They are covered by the pause overlay, but a held button can stay "pressed" across a pause. Release it and re-press to clear.
- **Notch and safe area.** Overlays do not yet inset for display cutouts.
- **Gamepad.** Not mapped in Stage 1.
