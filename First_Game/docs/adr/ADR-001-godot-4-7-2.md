# ADR-001: Godot 4.7.2 (Forward+/Vulkan, Pure GDScript) as Target Engine

- **Status:** Accepted
- **Context:** Host has `Godot 4.7.2.stable` (standard GDScript build), `.NET 9.0.316`, RTX 3050 6 GB, `15.3 GB` RAM, `~52.2 GB` free `C:\`, and **no usable C++/MSVC/CMake/Windows SDK toolchain** (broken VS 2022 UE5 stub `state: 14`).
- **Decision:** Lock **Godot 4.7.2 (Forward+/Vulkan, pure GDScript)** with built-in Jolt 3D Physics and Recast/Detour `NavigationServer3D`. Matches `Claude-Code-Game-Studios` `docs/engine-reference/godot/VERSION.md` (`4.7`/`4.7.2`), `material-maker` `Godot 4 ORM` export, `godot-mcp`, and deferred `Terrain3D` prebuilt zip.
- **Rejected:** `WickedEngine 0.72.168` (VS 2026 `v145` unbuildable locally, weak gameplay/navmesh/UI authoring) and external UE5 (cannot fit on `52 GB` disk, toolchain broken).
- **Consequences:** Lower top-end raytracing ceiling than WickedEngine/UE5; compensated via baked `LightmapGI`, `ReflectionProbe`, ORM trim sheets, and tight `200×200 m` VS → `1.8 km²` ward streaming.
