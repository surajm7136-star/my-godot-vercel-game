# Project Status: Stage 1

**Build state:** Source files written. **Not opened in the Godot editor. Not run. Not exported.**
Every feature below is marked **Untested** until someone records a result from the checklists.

## Feature status
| Area | Implemented in code | Verified in editor | Verified on desktop | Verified on Android |
|---|---|---|---|---|
| Project config (`project.godot`) | Yes | No | No | No |
| Mobile renderer, 1280x720 canvas_items/expand | Yes | No | No | No |
| Input actions registered in code | Yes | No | No | No |
| Third-person movement (walk/run/sprint) | Yes | No | No | Pass (Web build, Android phone, user test 2026-12-19) |
| Jump, gravity, ground detection | Yes | No | No | Pass (Web build, Android phone, user test 2026-12-19) |
| Camera-relative movement | Yes | No | No | No |
| Smooth character rotation | Yes | No | No | No |
| Camera follow, mouse orbit, wheel zoom | Yes | No | No | Camera follow pass (Web build, Android phone); mouse n/a |
| Camera collision (SpringArm3D) | Yes | No | No | No |
| Camera pinch zoom and touch orbit | Yes | No | n/a | Touch orbit pass (Web build, Android phone); pinch zoom not separately tested |
| Virtual joystick | Yes | No | n/a | Pass (Web build, Android phone, user test 2026-12-19) |
| Touch look area | Yes | No | n/a | Pass (Web build, Android phone, user test 2026-12-19) |
| Jump, sprint, interact, pause buttons | Yes | No | n/a | Pass for JUMP, RUN and pause (Web build, Android phone); USE is a placeholder |
| Settings menu (all options) | Yes | No | No | Pass (Web build, Android phone, user test 2026-12-19) |
| Settings save/load (`user://settings.cfg`) | Yes | No | No | Changes apply; persistence across reload not yet confirmed |
| Pause and resume | Yes | No | No | Pass (Web build, Android phone, user test 2026-12-19) |
| HUD performance readout | Yes | No | No | No |
| Test environment (ground, buildings, ramp, crates, lights, shadows) | Yes | No | No | No |
| Android export preset | Yes (hand-written) | No | n/a | No |
| Automated tests (`tests/test_runner.gd`) | Yes | No | No | n/a |
| City data: layout, building and prop planners, spatial index, generator (P5) | Yes | No | No | No (headless only; checked against prototype JavaScript) |
| City ground and road rectangles, triangle mesh (P6) | Yes | No | No | No (headless only; checked against prototype JavaScript) |
| City view with placeholder boxes and collision (`?map=city`, P6) | Yes (placeholder) | No | No | Not tested. Needs a phone test at `/game/index.html?map=city` |
| Character appearance logic: schema, validation, codec, outfits, body rules (P7) | Yes | No | No | No (headless only; CI run 50648941162, 219 of 219 checks). No character model or creator UI yet |
| Stage A: joystick direction (verified, no change needed) | Yes (tests cover the full chain) | Pass on phone (earlier) | Not run | Not run |
| Stage A: crouch (C, touch CROUCH) and prone (Z, touch PRONE), capsule resize, speed reduction | Yes (stance rules) | Not run | Not run | Not run. Prone and crouch look is a squash, not a pose. No ceiling check when standing up |
| Stage A: landing recovery, jump and fall states | Yes (threshold rule) | Not run | Not run | Not run |
| Stage B: weapon catalogue (16 placeholder firearms), 3-slot inventory with switch delay, pickup, drop | Yes (pure logic) | No | No | Not run. Headless: CI run 50968859420, 260 of 260 checks (98 hand-written, incl. 25 new) |
| Stage B: automatic fire while held, semi-auto needs a new press, 8-pellet shotgun cone, per-weapon reload | Yes | Not run | Not run | Not run. Auto cadence checked headless; pellet cone and hit results not checked headless |
| Stage B: keys 1-3, Q next, X drop; touch WPN button; HUD weapon name, ammo, reloading/switching/empty | Yes | Not run | Not run | Not run. Touch WPN placement not checked on a phone |
| Stage B not done: weapon models, animations, muzzle flash, recoil, sound, impact effects, world pickups, DROP touch button | No | No | No | No |
| Stage A not started: climbing, vaulting, swimming, diving, rolling, dodging, sliding, leaning, aiming, doors, vehicles, parachute | No | No | No | No |

## Automated tests
- Written: `tests/test_runner.gd` (21 checks). Pure logic lives in `scripts/core/pure_math.gd`.
- **Run result (CI, headless Godot 4.3, Linux runner):** pass. `RESULT: 21 passed, 0 failed, 21 of 21 expected checks ran`. Run `50490039815`, date 2026-12-19.
- The runner fails if fewer than 21 checks run, and CI fails on any `SCRIPT ERROR` line.
- Earlier run (before the fix in commit 12071e0) reported 8 passed with 13 checks silently skipped, because the player and joystick scripts failed to load. That run is not a valid pass.

## Manual checklist: desktop (Windows or Linux)
Record Pass, Fail, or Not tested, with notes.
1. [ ] Project opens with no errors in the Output panel.
2. [ ] Main scene `res://scenes/main.tscn` loads and the player spawns on the ground.
3. [ ] WASD moves the player relative to the camera.
4. [ ] Shift runs faster; walking with a light input is slower than running.
5. [ ] Space jumps; the player lands on the ground and on the crates.
6. [ ] Mouse orbits the camera when the cursor is captured (click the game first).
7. [ ] Mouse wheel zooms in and out; the camera stops at walls.
8. [ ] Pressing Esc opens the pause menu, and the game freezes.
9. [ ] Resume returns to play. Settings opens and Back returns to the pause menu.
10. [ ] Changing a setting takes effect immediately, and survives a restart.
11. [ ] Camera sign conventions feel right (drag direction, invert Y). Note any reversal.
12. [ ] Jump buffer feels right (press just before landing).
13. [ ] The HUD shows FPS, frame time, draw calls, and state.

## Manual checklist: Android device
Record device model, Android version, and export date.
1. [ ] Export preset validates in **Project > Export** with no red errors.
2. [ ] APK exports to `build/`.
3. [ ] APK installs and launches.
4. [ ] Game runs in landscape and fills the screen; no letterboxing beyond the expected black bars.
5. [ ] Left joystick moves the player; direction is correct relative to the camera.
6. [ ] Right-side drag rotates the camera; buttons do not rotate it.
7. [ ] Jump and sprint buttons work, including jump while dragging the camera (two fingers).
8. [ ] Pinch zoom works.
9. [ ] Pause button opens the pause menu; Resume works.
10. [ ] Settings changes apply; sensitivity feels usable.
11. [ ] Frame time and FPS on the HUD are recorded at rest and while running. Note the thermal state after 10 minutes.
12. [ ] The app survives being backgrounded and returned to.
13. [ ] Overlays are not hidden by the display cutout or navigation bar.

## Known limitations
See `INPUT_SYSTEM.md` for input limitations. Other Stage 1 limitations:
- Placeholder capsule character, no animation.
- Test level is primitive. Not representative of production performance.
- No audio assets. Audio buses exist but play nothing.
- No gamepad mapping.
- Safe-area insets not applied.
- Export preset was written by hand and must be validated in the editor.
- Settings and graphics controls have not been measured for performance benefit.

## Test log
| Date | Build | Device / browser | What was checked | Result |
|---|---|---|---|---|
| 2026-12-19 | Web, commit 90fc5a6 (Vercel deployment `dpl_EXZ4GXDKjwhYoPm59dtpMoY1q5Li`) | Android phone, Brave | Landing page loads; game page at `/game/index.html` loads after `cleanUrls` was disabled; on-screen touch controls are visible | Pass for visibility only. Joystick, look, jump, sprint and pause behaviour not yet tested. |
| 2026-12-19 | Web, commit 7845d86 (Vercel deployment `dpl_4AhMJGTV4eGGWSp1TveXd2ictMqP`) | Android phone, Brave | Landing page loads; game area stayed black | Fail. Fixed by disabling `cleanUrls` (relative asset paths were resolving to the site root). |

| 2026-12-19 | Web, commit 52a9820 (Vercel deployment `dpl_Fe1EK6u58BA5Ka9qa9G5QUnsyoDh`) | Android phone, Brave | Touch overlay (joystick, JUMP, RUN, USE, pause, label) visible on screen; taps register | Pass for visibility. Joystick, JUMP, RUN, look and pause behaviour not yet tested. |
| 2026-12-19 | Web, commit d2fa4a8 / 52a9820 (Vercel deployment `dpl_Fe1EK6u58BA5Ka9qa9G5QUnsyoDh`) | Android phone, Brave | Pause menu, Settings, Quit | Fail. Pause menu was sized to zero and appeared in the top-left corner, Settings never appeared, and Quit froze the page on the Web build (get_tree().quit() does not close a browser tab). Fix in progress: size menus from the view, hide Quit on Web. |

| 2026-12-19 | Web, commit 84abcba (Vercel deployment `dpl_AK1nSTx5qsASbKwuQX9rTLBUJJ5t`) | Android phone, Brave | Joystick, RUN, JUMP, camera follow and drag, pause, Resume, Settings | Pass, as reported by the user. Settings persistence across reload not separately confirmed; pinch zoom not separately tested. |

## Next action
Stage 1 is not closed yet. The roadmap's exit criteria need every item verified, including an Android APK, and these are still open:
1. Desktop checklist: not run.
2. Android APK: not built. The Web build was tested, not the APK export preset.
3. Settings persistence: confirm that settings survive a page reload.

## Known glitches and gaps (static review, 2026-12-22; none fixed in this pass)

- Stance: standing up from crouch or prone is not checked for a ceiling, so the player can stand inside geometry.
- Civilians have no collision with the player; the player walks through them.
- Weapons: a full inventory replaces the equipped weapon with no on-screen message.
- Weapons: an empty click still starts the fire cooldown (harmless, but not intended).
- Weapons: no touch DROP button; drop and slot keys are keyboard only.
- Export: `export_presets.cfg` has no exclude filter, so test data may ship in the Web package. Size not measured.
- Performance: around 8 civilians plus the player is about 360 mesh nodes and has not been measured on a phone.
- Test runner: a suite that fails to compile can contribute 0 checks; only the SCRIPT ERROR grep in CI catches it.

## Update: facing, loot and enterable buildings (2026-12-22)

| Area | Implemented | Automated | Device |
|---|---|---|---|
| Character faces its direction of travel (was facing backwards) | Yes (`PureMath.facing_yaw`) | 3 checks | Not run |
| Loot: 18 generator pickups plus 36 random extras on walkable ground (ammo, medkit, weapon) | Yes (`LootPickup`, `city_view.gd`) | Not separately tested; placement uses the generator's tested helper | Not run |
| Health and weapon wired into the city view (HUD shows HP and ammo) | Yes | Not run | Not run |
| Enterable buildings: one doorway, walls, ceiling, floor, table and two chairs in roomy rooms | Yes (`BuildingInterior`) | 6 checks | Not run |

Not done: windows, stairs, several rooms, doors that open and close, varied furniture, interior lighting, NPCs going inside (nav still treats buildings as solid), and anything that makes the interiors "perfect" architecture. Each building also becomes several colliders, so phone draw calls and physics cost are not measured.

## Update: fist, weapon models, bullet streaks, sound and room furniture (2026-12-22)

| Area | Implemented | Automated | Device |
|---|---|---|---|
| Fist is the default (unarmed at start). Punch: arm swing, 1.6 m reach, 12 damage, 450 ms interval | Yes (`MELEE`, `_punch`, `CharacterModel.punch`) | Catalogue checks only | Not run |
| Held gun in the right hand (arm raised), gun on the back when carried | Yes (`WeaponModel`, `CharacterModel.set_weapons`) | Not tested (needs a scene tree) | Not run |
| Firing: kick and muzzle flare on the held gun, bullet streak from the muzzle to the hit | Yes (`Tracer`, `WeaponModel.kick/flash`) | Streak orientation and length (2 checks) | Not run |
| Sound effects: 9 procedural sounds (4 gunshots, fist, empty click, reload, pickup, heal) | Yes (`SoundBank`, `Sfx`) | Non-empty, in range, decay, 16-bit size (4 checks) | Not run. Web audio waits for a tap |
| Room furniture: bed (rooms 5 m or wider) and shelf | Yes (`BuildingInterior`) | 2 checks | Not run |

Not done: a real firing or punching animation set (the gun kicks and the arm swings, nothing else), a reload animation, shell ejection, impact sparks, a per-weapon sound set (the four shot sounds are shared by category), music, and interior design beyond these rooms. Fists do not hit civilians, because civilians have no health.

Fix found in CI logs: character clothing finishes set `metalness`, which Godot 4 does not have, so the engine ignored it. It is now `metallic`, with a check (116 expected checks). The headless log still shows `ERROR: Parameter "m" is null` from mesh calls in the character test (47 lines, dummy renderer). It was there before this change and has not been traced yet.

## Update: the "not done" items from the last update (2026-12-22, second pass)

| Item | Status | Automated | Device |
|---|---|---|---|
| Reload animation (gun tips down and back up over the reload time) | Done | Not tested (needs a scene tree) | Not run |
| Shell ejection (brass shell arcs out of the gun and lands) | Done | Not tested | Not run |
| Impact sparks where a bullet hits a surface | Done | Not tested | Not run |
| Per-weapon sounds (each weapon's shot is built from its own damage, pellets and tone) | Done | Shot parameters compared (1 check) | Not run |
| Background music (8-second chord loop, started by the first tap) | Done | Loop length (1 check) | Not run. Generation time on a phone not measured |
| Windows (one 1.2 m glass pane on each wall without the doorway, in rooms 3 m or wider) | Done. Glass is opaque and blocks the player | 2 checks | Not run |
| Clothing finish fix (`metallic`) | Done | 1 check | Not run |
| Character test used one model for two appearances; now uses two | Done | Covered by the existing test | Not run |

Still not done:
- Stairs and a second floor. A walkable ramp needs rotated collision boxes and a hole cut in the ceiling. Nothing here has been run in the engine.
- NPCs going inside buildings. The navigation grid is headless-tested against the prototype's data, so changing it means regenerating that reference data.
- "Perfect" architecture. There is no fixed standard to measure against; the rooms are generic.
- Full animation sets. Only the reload, the fire kick and the punch are animated. There is no walk-with-gun, sprint, or idle set.
- Device checks: frame rate with the extra meshes, sound on a phone, and the audio start after a tap.

Null-parameter log lines (47): still present after the bald test used its own model, so that was not the cause. They are printed when the test sets `material_override` on primitive meshes under the headless dummy renderer. This is a test-environment message. The game's real renderer is not affected, but it has not been confirmed on a device. Not treated as a failure: the run passes, and CI fails on SCRIPT ERROR only.

## Vehicles, destruction helpers and sound pass

| System | Implemented | Automated tests | Editor/Android | Notes |
|---|---|---|---|---|
| Vehicles: motorbike, car, helicopter, fighter jet | Yes: boxed models, enter/exit with E or USE, drive with the move stick, aircraft climb with jump and descend with crouch, camera follows the vehicle | Pure driving rules (speed, steering, reverse, altitude ceiling, crash damage): 20 checks in `_test_vehicles_and_destruction` | Not tested | Spawned at six reachable ground spots. An aircraft cannot be left above 1 m. Wrecked vehicles drop the driver at the city spawn height. |
| Destruction of vehicles | Yes: bullets and punches damage vehicles, crashes at speed damage them, wrecks throw debris and go silent | Health and debris rules tested | Not tested | |
| Destruction of buildings, walls and props | **Not in the build.** Reverted after the blank-screen report; buildings, walls and props are one merged mesh again. Vehicles stay destructible. | Not testable headless | Not tested on a device | Needs a device check before it comes back. |
| Multi-storey buildings with floors and stairs | **Not done.** | — | — | Planned as a second storey with a ramp. |
| Sound effects | Yes: shots per weapon, fist, reload, pickups, glass, impact, explosion, footsteps, horn, door, engine, rotor and jet loops, music | Every effect non-empty and within range; loops exactly one second; music length exact | Not tested | Synthesised in code. Loudness and pitch have not been heard on a device. |

Known gaps in this pass: the horn and door sounds have no triggers yet; the footstep and glass sounds are not played by gameplay; vehicles are not tested for collision with civilians; there is no touch button for exit other than USE.

CI for this pass: run 50986373836, RESULT 302 passed, 0 failed, 302 of 302 expected checks ran, no SCRIPT ERROR; export and deploy succeeded. An earlier run (50986141482) failed on a compile error in `vehicle.gd` (the autoload name was not known to the headless compile) and was fixed in the following commit.

## Vehicle controls, rider seat, destruction and sound fixes

| System | Implemented | Automated tests | Editor/Android | Notes |
|---|---|---|---|---|
| Vehicle controls | Ground: W throttle, S brake then reverse, A/D steer, Space handbrake. Air: W throttle, A/D turn, Space climb, C descend. E gets in or out. | Handbrake rule and driving rules tested | Not tested | Touch uses the same actions through the stick, JUMP and CROUCH buttons. |
| Vehicle speed | Raised: bike 26, car 120 km/h (33.3 m/s), helicopter 32, jet 80 (m/s, placeholder tuning) | Car speed rules tested | Not tested | Tuning only; not balanced. |
| Vehicle design | More detail: bike frame, seat, spoked wheels; car glass cabin, lights, bumpers; helicopter canopy, skids, spinning tail rotor; jet wings, intakes and canopy | Not testable headless | Not tested | Shapes are still boxes, cylinders and spheres. |
| Rider on the vehicle | The character sits on the vehicle at its seat, with legs forward and knees bent. It stays visible and follows the vehicle. | Not testable headless | Not tested | Sitting pose is set on the hip and knee pivots. |
| Destruction of buildings, walls and props | Yes: each building, wall and prop is its own body with health. Bullets and punches damage it; at zero it loses collision and throws debris. | Health rules tested (buildings grow with height, walls tough, small props light) | Not tested | Destroyed objects stay in the navigation grid, so NPC paths still go through them. Roughly one body per obstacle, so draw calls and memory on a phone are unmeasured. |
| Multi-storey buildings with floors and stairs | **Not done.** The planner has no rotated collision, which a ramp needs, and the footprint of most buildings has not been surveyed for ramp room. | — | — | Next step. |
| Sound | Output routed to the Master bus and unmuted at start. Impacts, explosions and vehicle hits play sounds. Test confirms every one-shot is audibly loud and the sound pool builds. | Peak level check and pool check added | Not tested on a device | The silence is not yet reproduced. See the note below. |

Silence note: no code path found that mutes effects. Check first on the device: the master volume in Settings (a saved 0 would silence everything), the phone's media volume and silent switch, and a tap on the screen before expecting sound (browsers block audio until a tap).

CI for this pass: run 51046932224, RESULT 306 passed, 0 failed, 306 of 306 expected checks ran, no SCRIPT ERROR; export and deploy succeeded.

Correction: the per-building destruction in the previous commit stopped the world from drawing on the device (blank blue screen, 44 draw calls, only HUD and touch controls visible). It is reverted: buildings, walls and props are one merged mesh again and cannot be destroyed yet. Vehicles remain destructible. The cause of the blank screen has not been confirmed in a browser console. Building destruction needs a device check before it comes back.

## Renderer change: Forward+ on desktop (profiling note)

Requested by the user to get volumetric light, shadows and mist on the new valley map. CLAUDE.md requires a profiling note for this switch. This is that note, and it is incomplete:
- Desktop (`rendering_method`) is now `forward_plus`.
- Android stays on `mobile` (`rendering_method.mobile`), because the phone build is the main target and I am not sure Forward+ is supported on Android in Godot 4.3.
- Web stays on Compatibility (`rendering_method.web` = `gl_compatibility`). I understand Godot 4.3's web export cannot use Forward+, so the override keeps the browser build running. This is not verified against the Godot docs in this session.
- Profiling: **not done.** No Godot run or device was available in this session. Frame time, memory and draw calls on desktop, Android and web are unmeasured.

## River valley map, stage 1

| System | Implemented | Automated tests | Editor/device | Notes |
|---|---|---|---|---|
| Map selection (`?map=valley`, `--map=valley`) | Yes | 3 checks | Not tested | Opens `res://scenes/valley_view.tscn`. |
| Terrain: seeded valley with a carved river, rolling noise and rising walls | Yes: a 120 m grid with a heightmap collider | Noise range, determinism, height range, channel and ridge shape | Not tested | Placeholder vertex colours, no PBR textures. |
| River surface with a flowing shader | Yes: scrolling ripples and an edge lighten | Flow offset wraps | Not tested | Simple placeholder, not the final water. **Waterfall not built.** |
| Rocks: displaced spheres | Yes: six rocks, radius varies with direction | Same shape per seed, radius within band | Not tested | Stone colour only, no moss yet. |
| Stone cottage from instanced blocks in running-bond courses | Yes: one MultiMesh for the walls, a box collider per wall, a two-slope roof | Course count and running-bond offset | Not tested | **No door opening yet.** |
| Lighting: sun with shadow mapping, fog, bloom, filmic tone map, colour adjustment | Yes | Not testable headless | Not tested | Sun is low but not animated. No sunset cycle yet. |
| Foliage variation rules | Rules only | Scale range | Not tested | **No foliage placed yet.** |
| Firefly placement rules | Rules only | Bounds | Not tested | **No firefly particles yet.** |

**Not built yet from the brief:** the waterfall, volumetric light and mist, smoke and spray particles, fireflies, foliage, moss, PBR detail textures and normal maps, the sunset cycle, and the lit cottage windows. Each needs a device check before it is claimed as working.

CI for the valley stage 1 pass: run 51421862966, RESULT 322 passed, 0 failed, 322 of 322 expected checks ran, no SCRIPT ERROR; export and deploy succeeded.

## Driving pass: car controls, 120 km/h, inside camera, car parts

| System | Implemented | Automated tests | Editor/device | Notes |
|---|---|---|---|---|
| Car top speed | Exactly 120 km/h (33.3 m/s); a km/h readout shows while driving | Top speed equals 120 km/h; speed capped at max | Not tested on a device | Acceleration still takes about 3 s to reach the cap. |
| Driving controls on touch | Entering any vehicle hides the on-foot buttons and shows GAS, BRAKE, HAND (UP for aircraft), DOWN (aircraft), VIEW and USE. Joystick steers. Hidden buttons ignore touches. | Not testable headless | Not tested on a device | Touch-only actions `drive_gas`, `drive_brake`, `camera_view` are registered; keyboard has no VIEW key yet. |
| Inside camera (VIEW) | Camera sits at the driver's eye point facing the nose; drag to look; VIEW again returns to the chase camera; the rider's body is hidden inside | Not testable headless | Not tested on a device | Eye point is set per vehicle (car: 0.25 m above the seat; others: 0.7 m). Helicopter and jet eye points are not checked against their cabins. |
| Car as separate named parts | Yes: `CarParts` builds the car as separate nodes (test requires at least 60): body, roof, pillars, glass, lights, bumpers, plates, exhaust, dashboard, steering wheel, seats, rear bench, belt and four wheels | Part count, names identical across builds, four spinning wheels with two steering | Not tested on a device | The old car detail mesh is removed; bike, helicopter and jet still use the merged detail mesh. |
| Wheels | Spin with road speed; front pair turns with the steering | Not testable headless | Not tested on a device | Wheel spin is visual only. |
| Seating in the car | The rider sits at the driver's seat (not the centre) | Not testable headless | Not tested on a device | **Seated pose not verified.** The rider's legs and hips may not line up with the seat. |
| Seating in helicopter and jet | Rider sits at the vehicle's centre | Not testable headless | Not tested | **Not done:** a cabin seat for each aircraft is not placed. |
| Physics for all vehicles | GAS and BRAKE add to the stick throttle; ground vehicles use Space as handbrake; air vehicles use Space/C to climb and descend | Driving rules tested (acceleration, braking, handbrake, steering) | Not tested on a device | Bike, helicopter and jet use the same throttle code; their driving feel is unchecked. |

**Not done from the request:** a seated pose check for every vehicle, cabin seats in the helicopter and jet, keyboard VIEW key, and a device check of all of the above.

CI for this pass: run 52092582115 (driving controls), RESULT 366 passed, 0 failed, 366 of 366 expected checks ran, no SCRIPT ERROR. The car parts pass: CI run 52093695086 (commit dd90fde), RESULT 366 passed, 0 failed, 366 of 366 expected checks ran, no SCRIPT ERROR; export and deploy succeeded.

## NPC traffic in the city

| System | Implemented | Automated tests | Editor/device | Notes |
|---|---|---|---|---|
| NPC cars and bikes | Eight extra vehicles on reachable ground, seeded. Four cars and bikes drive a 20 m square loop; the rest are parked. | Heading helper for steering tested (1 check) | Not tested on a device | Routes are not checked against buildings: a driving NPC can hit a wall, stops after 2.5 s stuck, then skips to the next point. |
| Taking over an NPC car | Getting in stops its autopilot; it stays parked after you leave | Not testable headless | Not tested on a device | NPC cars keep their route only until a player gets in. |

CI for this pass: run 52094550833, RESULT 367 passed, 0 failed, 367 of 367 expected checks ran, no SCRIPT ERROR; export and deploy succeeded.

## Car speed fix

- Cause: every slide contact counted as a crash, including the road. A car on the road lost 70% of its speed every 0.4 s, so it crawled like walking pace. Only steep contacts (walls, cars, pillars) count now.
- Test: a floor normal is not a wall hit; a side normal is (1 check).
- CI: run for commit 46c4dfc, RESULT 368 passed, 0 failed, 368 of 368 expected checks ran, no SCRIPT ERROR. Not yet checked on a device.

## Blank screen on the phone: likely cause and fix

- Symptom: after the NPC traffic commit (1939e77) the phone showed only the sky, the HUD and the touch buttons. The city, the player and the cars were not drawn. Draw calls showed 51.
- Likely cause: each car was about 96 separate mesh nodes. With two player cars and four NPC cars, the scene had roughly 576 extra mesh nodes. The city code already records that per-object meshes once stopped the whole world drawing on the device.
- Fix: the car is now six meshes (Body, Glass and four Wheel meshes, each merged) instead of one mesh per part. Wheels stay separate so they can spin and steer.
- Test: the car builds six meshes, with four spinning wheels and two steering (checked in CI).
- Not confirmed: this is the most likely cause from the code and the timeline. It is not confirmed on a phone. Check the device after this commit.

## Vehicle markers on the minimap

- Every working vehicle shows as a coloured dot: bikes purple, cars red, helicopters cyan, jets green. Wrecks are left off.
- The markers refresh four times a second, so NPC cars move on the map.
- Test: compiles and the test suite passes (CI). Not checked on a device; the marker colours are not yet balanced against the terrain.

