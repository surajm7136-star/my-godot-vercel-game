# Android Build Guide

Nothing here has been run on a device yet. Treat each step as a checklist to confirm, not as proof.

## 1. Editor setup
1. Install the Godot 4.3 editor (or the version you choose; keep it consistent).
2. Open **Editor > Editor Settings > Export > Android**:
   - Set the Android SDK path (Android SDK Platform-Tools, Build-Tools, and a platform matching the export template).
   - Set the Java SDK path if Godot asks for it.
   - Debug keystore: leave blank to use the default debug keystore, or point to your own.
3. Install **export templates** for your exact Godot version (**Editor > Manage Export Templates**).

## 2. Export preset
- The preset is in `export_presets.cfg` as "Android Stage 1 (debug)".
- Architecture: arm64-v8a only. 32-bit ARM and x86 are disabled to keep the APK small.
- Package name: `com.lastfrontier.battlezone`. Change it before any store release.
- Internet permission: off. Turn it on only when a feature needs it.
- Immersive mode: on.
- Gradle build: off. Stage 1 has no Android plugins.

Open **Project > Export**. If the preset shows a red error, read it before exporting. Common errors are a missing SDK path or templates for a different version.

## 3. Build
1. **Project > Export > Android Stage 1 (debug) > Export Project**.
2. Save the APK to `build/LastFrontierBattleZone-stage1.apk` (the default path in the preset).
3. Or use **Run on device** with a connected phone and USB debugging on.

## 4. Device test
Use the checklist in `PROJECT_STATUS.md`, section "Android device". Record the device model, Android version, and Godot version with each result.

## 5. Release signing (later)
Do not commit keystores. Keep `*.keystore` and `*.jks` out of git (already in `.gitignore`). Release builds need a keystore you control.

## Performance notes for first device runs
- Watch the HUD: FPS, frame time, draw calls.
- If FPS drops below target, lower **Resolution scale** first, then **Shadow quality**.
- Do not add post-processing until profiling on device says it is affordable.
