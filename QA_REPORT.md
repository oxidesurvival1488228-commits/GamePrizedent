# QA report — IRON MANDATE final stage

## Scope and evidence
- Repository inventory: 41 tracked project files in the main branch (GDScript, Godot scenes and project/export configuration).
- Static review covered the 17 GDScript files, scene/resource paths, rating and operation logic, weapon values, lighting setup and Android export configuration.
- GitHub Actions run for Godot 4.2.2: **SUCCESS** — resource import and headless startup of the main scene both completed.
- This is not a full interactive playtest, a device benchmark or an APK export.

## Balance changes
- Presidential rating starts at 55 and is clamped to 0–100 when loading a save and when applying decree/operation effects.
- Decrees can only be signed once per terminal session. The terminal has an Active Decrees page; emergency status can be cancelled there.
- Emergency status: rating −6, order +10; cancellation: rating +1, order +2. It remains active until cancelled.
- Operation rewards (success/failure): clearance +14/−10; hostages +20/−15; arrest +16/−10.
- Pistol: 30 rounds in magazine, 90 reserve, 2-second reload, 35 damage. Enemy profiles: shooter 55 HP, runner 42 HP, heavy 150 HP.

## Mobile settings
- Compatibility renderer remains configured for desktop and mobile.
- Project frame-rate cap: 60 FPS.
- One directional light retains shadows; three local night OmniLight3D sources are used and have shadows disabled. Maximum simultaneous scene lights from these systems: four.
- The city and model assets are primitive low-poly geometry. No separate LOD implementation is present.
- No texture files are currently in the repository; therefore 1024/512 texture-size compliance cannot yet be measured.
- Physics bodies remain where required for ground, buildings, player/NPC collision and interaction. No per-frame object creation was found in the reviewed process loops.

## Fixed issue
- Removed an extra closing parenthesis from `scripts/interior_system.gd`.

## Remaining risks and known missing assets
1. Ten OGG paths in `scripts/audio_asset_manager.gd` are not backed by files in the repository. The manager checks resource existence and skips playback, so the likely result is silence rather than a missing-resource crash.
2. Two optional texture paths in `scripts/city_atmosphere.gd` are not present. Their guarded fallback is procedural flat materials.
3. No LOD or Android device profiling is present. The 60 FPS setting is a cap, not evidence that a mid-range phone sustains 30–60 FPS.
4. Dynamic UI and scene construction can still expose layout, focus, camera, collision or signal-order issues during interactive testing.
5. The Godot CI checks import and a short headless main-scene startup only; it does not exercise every gameplay branch, touch input, long-running operations, save/restore, lighting transitions or APK installation.
6. A debug APK was successfully exported by GitHub Actions and uploaded as an artifact. It uses a temporary CI debug keystore and package id com.ironmandate.game; no release keystore is configured.

## Android build verification\n- GitHub Actions run #51506142071 completed successfully.\n- Godot 4.2.2 imported the project, started the main scene headlessly and exported a non-empty ARM64 debug APK.\n- Artifact name: `IRON-MANDATE-Android-APK`; archive size: 21,648,472 bytes; retention: 30 days.\n- Android build dependencies: Java 17, Android platform 33, Build Tools 33.0.2, NDK 23.2.8568313, CMake 3.10.2.4988404.\n- APK has not been installed or tested on a physical Android device.\n\n## Review notes
- No empty `pass` function bodies were found in the reviewed GDScript files.
- All explicit model scene paths in `AssetModelLoader.MODEL_FILES` correspond to the 17 in-repository low-poly scenes.
- The 10 optional audio paths and two optional texture paths above are the known unresolved external asset references.
