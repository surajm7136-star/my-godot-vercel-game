# Port from the Three.js prototype (0.6.0-dev)

The Three.js + Vite prototype (`last-frontier-battle-zone-0.6.0-dev.zip`) is the reference for gameplay rules, city layout and character schema. The Godot project is the target. Rendering is rebuilt in Godot; no Three.js code is copied.

## Rules
- Port pure rules first, with headless tests in `godot/tests/test_runner.gd`.
- Keep the numbers from the prototype's `src/config.js` in `scripts/gameplay/tuning.gd` and check them in tests.
- Stage 1 (the touch/camera/pause build) stays open until its own checks are done. Porting does not change the Stage 1 scenes.

## Milestones
| # | Scope | Source in prototype | Status |
|---|---|---|---|
| P1 | Health, weapon ammo/reload/cooldown, tuning constants | `src/game/health.js`, `weapon.js`, `src/config.js` | Wired to the game (F/R keys, FIRE/R buttons, ammo HUD). Tested headless in CI; the scene wiring is not yet tested on a phone. Earlier: 45 of 45 checks pass (run 50644325794). Not yet played in a browser. |
| P2 | Hitscan resolution and enemy hit state | `src/game/combat.js`, `collision.js` | Written: placeholder enemies take weapon damage and die; kills in HUD. Headless tests added; not yet tested on a phone. |
| P3 | Movement rules and collision | `src/game/movement.js`, `collision.js` | Ported. 70 reference checks match the prototype's JavaScript output (CI run 877414a). Not yet wired to the player controller. |
| P4 | Enemy AI (pathing, aggro, attack) | `src/game/enemyAI.js`, `src/city/navgrid.js` | Ported and wired. Enemies chase through the nav grid built from the test level and damage the player on a cooldown. 55 reference checks match the JavaScript (CI d2383dc). Not yet tested on a phone. |
| P5 | City layout, building and prop planning, spatial index, city generator (data only) | `src/city/layout.js`, `buildings.js`, `props.js`, `spatial.js`, `generate.js`, `src/core/rng.js` | Ported and tested (CI run 50648074404, 194 of 194 checks). Not yet wired to a scene. About 1,100 generated values checked against the prototype (`tests/reference/p5_city.json`, from `gen_p5.mjs`). The old arena in `src/game/world.js` is not ported; the city replaces it. Headless CI only; no phone test. |
| P6 | City ground and roads as meshes; placeholder building and prop boxes with collision; opened with `?map=city` | `src/city/roadGeometry.js`, `meshBuilder.js`, `src/render/cityMeshes.js` | Partly ported. Ground and road rectangles match the prototype (2,905 rectangles, 5,810 triangles). Building facades, roof details, prop models and chunk streaming are not ported; boxes are placeholders. Headless CI only; CI run 50648468612 passed (204 of 204 checks). Not tested on a phone. |
| P7 | Character appearance: schema, validation, codec, outfits, body rules | `src/character/schema.js`, `appearance.js`, `codec.js`, `outfits.js`, `rules.js` | Pure logic ported and checked against prototype output (`tests/reference/p7_character.json`, from `gen_p7.mjs`). CI run 50648941162: 219 of 219 checks. Not ported: `characterModel.js` (needs rigged models and facial morphs, not in the zip), `profile.js` (saved profiles), and the character creator UI. Headless CI only. |

## How reference tests are made
Ported pure rules are checked against the prototype's own JavaScript output, not only against hand-written values.
1. `node godot/tests/reference/gen_p3.mjs <prototype-root> > ref.json` runs the prototype's collision and movement code and writes its outputs.
2. The matching `reference_p3.gd` was produced from that JSON by a short Python conversion. Keep the JSON and conversion in step if the prototype changes.

## Not ported
- Three.js rendering, the asset manifest and loader, the test stubs, and the Vite build.
- Multiplayer. The prototype's own rules say a separate authoritative server comes later.
