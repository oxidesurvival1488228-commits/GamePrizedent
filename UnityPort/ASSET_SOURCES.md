# IRON MANDATE — 3D asset sources and art rules

## Non-negotiable art rule

Do not create player, NPC, vehicle, building, weapon or environment visuals from Unity primitive shapes (Cube, Sphere, Capsule, Cylinder, Plane, Quad). Do not use primitive meshes as visible placeholders. Missing art stays unspawned or uses a clearly marked editor-only greybox that is never included in a release build.

Gameplay collision primitives are allowed only as invisible colliders where needed; they are not visual models.

## Imported city environment

- Pack: Community Core Stack — City 01, assembled from Kenney CC0 assets.
- Repository: https://github.com/lucrybpin/unity-community-core-city-01
- License: CC0 according to the source repository.
- Pinned source commit: 0116d89cb4d4986a7d5a9ea4fce354cda78fcd09 (2026-05-22).
- Included: authored city day/night/sunset scenes, FBX building and road meshes, prefabs, cars, textures and lighting assets.
- Importer: Unity menu **IRON MANDATE → Install CC0 City Assets (90 MB)**.
- The installer downloads the upstream archive, preserves .meta GUID files, imports the asset folder and opens the authored day scene.
- Car prefab examples include sedan, SUV, police car, ambulance, fire truck and van.

## Humanoid player model

- Pack: Quaternius Universal Base Characters (Standard).
- Official source: https://quaternius.com/packs/universalbasecharacters.html
- License: CC0 1.0 Universal, as stated by the official pack page and bundled license.
- Includes full-body male/female humanoid FBX models and texture maps.
- Importer: Unity menu **IRON MANDATE → Import CC0 Humanoid Characters**.
- The importer configures Humanoid rig import and creates a skinned player prefab with a URP material.
- Source mirror used by the importer: https://github.com/zongjunlv/FPS/tree/43d750b81ba3b86033656fa281e8a6d59f37609d/Assets/ThirdParty/Quaternius/UniversalBaseCharacters. Pinned commit: 43d750b81ba3b86033656fa281e8a6d59f37609d (2026-09-30). The mirrored source includes the pack's license and source manifest.

## Humanoid locomotion animations

- Pack: Quaternius Universal Animation Library (UAL1, Standard FBX).
- Official source: https://quaternius.com/packs/universalanimationlibrary.html
- License: CC0, as stated by the upstream animation-library README; the downloaded README is retained beside the FBX.
- Pinned mirror: https://github.com/guillaumeblanc/ozz-animation/tree/744eb9d99f606eda849acb0b1204f7a3dc20bca1/media/fbx/quaternius.
- The importer extracts Idle_Loop, Walk_Loop and Sprint_Loop from the FBX, retargets them onto the player's Humanoid Avatar, creates an Animator Controller and blends the three clips from the movement speed parameter.

## Visual direction

The first asset pass uses a cohesive stylized city kit rather than photoreal assets. It is a real authored mesh/prefab environment, not primitive geometry. Later art passes should replace or augment it with more realistic custom vehicles, government architecture, uniforms, weapons, and character outfits while preserving mobile budgets.

## Attribution

CC0 does not require attribution, but the project records creator and source information for provenance. Follow the individual pack license files if assets are replaced or upgraded.
