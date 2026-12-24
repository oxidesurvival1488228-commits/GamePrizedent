# IRON MANDATE — Unity migration

## Direction

The new implementation is being developed in Unity 6 with C# and URP.
The existing Godot project remains intact as a reference and feature
specification until the Unity version reaches feature parity.

## Product requirements

- Android-first, landscape-only presentation.
- Third-person 3D open-world action / presidential-life simulation.
- Republic of Veloria and the city of Novograd.
- Presidential decrees, government reputation, public order and city rating.
- Player health, weapons, ammunition and persistent player state.
- Drivable vehicles, presidential motorcade and persistent vehicle transforms.
- NPC roles: civilians, police, bodyguards and hostile actors.
- Interiors: presidential vehicle, government buildings, police station and hospital.
- Russian-language interface and content.

## Visual target

Use URP with a scalable mobile renderer:
- improved PBR materials and consistent art direction;
- baked lighting for static architecture where practical;
- restrained real-time shadows and reflection usage;
- LODs and occlusion culling for city assets;
- GPU-friendly vegetation and repeated props;
- quality tiers tuned on actual Android hardware.

The target is a noticeably richer presentation than the previous
primitive low-poly prototype, without sacrificing mobile stability. Visible player, vehicle and city art must use authored meshes/prefabs; primitive geometry is prohibited as final game art.

## Migration sequence

1. Establish Unity project structure, packages and landscape platform policy.
2. Import the authored city environment and rigged player model.
3. Add Humanoid locomotion animations and a landscape mobile HUD.
4. Add a drivable presidential vehicle and camera/entry/exit interactions.
5. Port NPC, combat, interaction and interior systems.
6. Port presidential systems, decrees and save data.
7. Validate the Unity project, automate Android builds, then test APK on real devices.

## Validation policy

A script or project scaffold is not considered a playable build.
Do not mark features complete until the Unity project imports, compiles,
runs and the relevant gameplay has been exercised. Android performance
must be measured on target devices.

## Current status

- Unity project foundation: in progress.
- Landscape runtime policy: added.
- Initial mobile quality defaults: added; device tuning pending.
- Importers, third-person controller, Humanoid locomotion pipeline and first vehicle prototype: source implemented; Unity execution pending.
- Remaining gameplay systems: not yet ported.
- Android APK: not yet built.


## Prototype implementation update
- The initial runtime-generated street block and placeholder geometry were removed from the Unity port. They are superseded by the authored CC0 city importer described below.
- Third-person CharacterController and follow camera are source implementations; Unity compile and runtime are not yet verified.
- Landscape HUD now reads movement, camera and sprint touch zones through the Input System. Device behavior remains untested.
- The Editor initializer creates the project scene scaffold, registers a default scene when needed and sets Android landscape defaults.

The Unity source is not a verified playable build until it has been imported, compiled and exercised in Unity Editor.


## Art pipeline update — 2.1
The visible primitive city/player generation has been removed. The project now provides Editor importers for authored CC0 assets:
- Community Core Stack City 01: complete authored city scenes, FBX architecture/roads/vehicles, prefabs, materials and textures.
- Quaternius Universal Base Characters: full-body humanoid FBX models, texture maps, Humanoid rig setup and a skinned player prefab.

The city pack is stylized rather than photorealistic, but uses authored meshes and prefabs. More realistic custom vehicle, uniform, weapon and architecture assets remain a later art pass. The importers have been committed but still require execution and validation in Unity Editor.


- Editor baseline aligned with the authored city source project: Unity 6.3.11f1 and URP 17.3.0.
- Character importer now requires the imported Community City scene to be active, preventing accidental player setup in an empty scene.


## Quality and gameplay pipeline update — 2.3
- Added a Unity Editor audit for the playable scene, player prefab, Humanoid skinned mesh, locomotion Blend Tree, vehicle prefab, URP assignment, Input System, Android application identifier and Build Settings.
- Added a guarded Android APK build method using BuildPipeline, ARM64 and IL2CPP; build is blocked when the audit reports errors or Android Build Support is missing.
- Added a manual GitHub Actions workflow for Unity 6.3.11f1, including a CI gate against primitive placeholder geometry. Unity Personal uses UNITY_LICENSE; Unity Pro/Plus uses UNITY_EMAIL, UNITY_PASSWORD and UNITY_SERIAL.
- Added Quaternius Universal Animation Library (CC0) import and a Humanoid Blend Tree for Idle/Walk/Sprint.
- Added a first vehicle gameplay prototype based on the Kenney luxury SUV prefab: Rigidbody, BoxCollider, mobile/keyboard driving, camera, entry/exit and speed display.
- The previous Godot APK workflow was removed; the Godot prototype remains available through a separate manual legacy validation workflow.
- Importers, audit, Unity compilation, Android build and device runtime have not yet been executed. The Android APK is not available yet.
