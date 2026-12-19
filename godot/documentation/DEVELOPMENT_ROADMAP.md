# Development Roadmap

The roadmap is a proposal. Each stage must be tested on the target before the next starts. Stages are not dates.

## Stage 1: Technical foundation (current)
Exit criteria: all items in `PROJECT_STATUS.md` marked verified, including on an Android device.

## Stage 2: Character and camera refinement
- Replace the capsule with a rigged placeholder character.
- Locomotion animation blending (walk, run, sprint, jump, fall, land).
- Camera: occlusion fade for the player model, touch pinch tuning, dead-zone tuning from device feedback.
- Profile on a mid-range Android phone. Record frame time and thermals.

## Stage 3: Interaction and combat foundation
- Interact system (replaces the Stage 1 placeholder).
- Basic melee or ranged hit detection, with damage events, no balance.

## Stage 4: Weapons and NPCs
- Weapon resources, firing, reload, ammo.
- NPC pathing and simple behaviour states.

## Stage 5: Vehicles
- One vehicle type, simple arcade physics, enter and exit.

## Stage 6: Map pipeline and production city slice
- Replace the test level with a single production district.
- Streaming and visibility rules tuned against the Stage 2 profile.

## Stage 7: Save/load and character creator
- Save format versioning from day one.
- Character creator UI, touch-first.

## Later, not scheduled
- Multiplayer. No networking code exists in Stage 1. Any multiplayer work starts with a design document.
- PC-only quality tiers (higher shadows, post-processing) after profiling confirms the Android baseline.
