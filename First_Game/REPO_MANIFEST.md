# `RYuK006/Game_Studio` — Repository Manifest & Sorting Matrix (`Vespera Port`)

> **Baseline Commit:** `52cbe599` (15 top-level folders, 1 squashed commit)  
> **Target Engine:** Godot `4.7.2.stable` (Forward+/Vulkan, pure GDScript, built-in Jolt + Recast/Detour)  
> **Host Envelope:** RTX 3050 6 GB Laptop GPU · 15.3 GB RAM · `~52.2 GB` free `C:\` (sparse-checkout) · **No local C++/MSVC/CMake/WinSDK toolchain**

## Sparse-Checkout Reproduction (`First_Game` branch)

```powershell
git config user.name "RYuK006"
git config user.email "RYuK006@users.noreply.github.com"
git config core.longpaths true
git sparse-checkout init --no-cone
git sparse-checkout set /First_Game/ /godot-mcp/ /Claude-Code-Game-Studios/ /ACE-Step-1.5/
git checkout First_Game
```

Footprint drops from **`1,554.89 MB`** full checkout (excl. `Saved shares` + `motionbricks` LFS) to **`25.72 MB`** locally while keeping all 15 folders intact in git history.

## Master Disposition Table (All 15 Folders)

| # | Folder | Files / Disk | Version / License | Blockers / Notes | Disposition | Sparse Checkout | Exact Action |
|---|---|---|---|---|---|---|---|
| 1 | `godot-mcp` | 11 / `0.15 MB` | `0.1.1` (fixed); **MIT** | Had ESM `require('fs')` bug at `src/index.ts:1438`, version drift `0.1.0` vs `0.1.1`, unused `axios`, missing `build/` | **KEEP** | **Yes** | Patched ESM bug & version, build with `npm install && npm run build`, expose 14 stdio tools |
| 2 | `Claude-Code-Game-Studios` | 793 / `7.03 MB` | `v1.3.0`; **MIT** | 49 agents, 78 skill dirs, 74 templates; pins Godot `4.7`/`4.7.2` in `docs/engine-reference/godot/VERSION.md`; 18 bash `.sh` hooks tied to Claude Code | **REFERENCE** | **Yes** | Adopt Godot 4.7 refs, directory layout, templates & `gdUnit4` flow; skip `.sh` hooks |
| 3 | `material-maker` | 2,962 / `122.64 MB` | `1.8`; **MIT** | Source `project.godot:23` tagged `4.8` vs `CHANGELOG.md:34` `4.7.2`; bundles `addons/godotsteam` (`49.01 MB`) | **KEEP** | Optional | Prefer official Material Maker `1.8` binary; batch export `--export-material -t "Godot/Godot 4 ORM"` |
| 4 | `fuji-drift` | 500 / `348.74 MB` | Three.js `0.187` / TS `5.9`; **MIT** | Not Godot; 0 city/building exports, 0 audio files; **Nissan Skyline R34 trademark**; synthetic `imagegen` maps | **PORT** | Temp only | Extract/de-brand `r34.glb`/`.blend` + `driver.glb` + `skiffs.glb`; port `driving.ts` math to `VehicleRig3D`, `motor.js` DSP ref & `roadGrime` shader; exclude `concept/` (`138.77 MB`) |
| 5 | `ACE-Step-1.5` | 1,221 / `18.54 MB` | `v1.5.0`; **MIT** | 0 weights (`~10 GB` HF download); Python `>=3.11,<3.13` (use `uv`, not local `3.14.5`); Tier 2 4–6 GB VRAM OK (2B `turbo` DiT, LM off, INT8 + offload) | **DEFER** *(weights)* | **Yes** *(code)* | Keep code; defer `~10 GB` weights until Phase 2 (`≥ 25 GB` free `C:\`); log outputs in `docs/ai-asset-log.md` |
| 6 | `Terrain3D` | 453 / `47.42 MB` | `1.2.0-dev`; **MIT** | Compatible 4.6+; no `bin/` prebuilts; missing `godot-cpp/` submodule; unbuildable locally | **DEFER** | **No** | Not needed for 2×2 urban VS; Phase 3+ install official prebuilt GDExtension zip (AssetLib #3134) |
| 7 | `godot_voxel` | 1,369 / `48.01 MB` | `1.7.1-dev`; **MIT** | Module-first, no `bin/`, `SConstruct:64` hardcoded path, GDExtension warned "not ready for production" | **DROP** | **No** | Use modular static meshes for Server Bunker/sewers |
| 8 | `WickedEngine` | 2,154 / `715.71 MB` | `0.72.168`; **MIT** | Targets VS 2026 (`v145`); unbuildable locally; no engine `.exe`/`.lib`; weak authoring/navmesh/UI editors | **DROP** | **No** | Excluded — locked to Godot 4.7.2 |
| 9 | `JoltPhysics` | 1,326 / `37.93 MB` | `5.7.0+`; **MIT** | Unbuildable locally; redundant (Godot 4.6+ includes Jolt as default 3D physics) | **DROP** | **No** | Use built-in Godot 4.7.2 Jolt |
| 10 | `recastnavigation` | 207 / `8.13 MB` | `1.6.0`; **zlib** | Unbuildable locally; Godot `NavigationServer3D` already uses Recast/Detour | **DROP** | **No** | Use built-in `NavigationServer3D` + RVO |
| 11 | `ozz-animation` | 711 / `123.66 MB` | `0.17.0`; **MIT** *(check Quaternius in `media/`)* | Unbuildable locally (`CMake >= 3.30`); overlaps `Skeleton3D`/`AnimationTree` | **DROP** | **No** | Revisit only if crowd animation profiling bottlenecks |
| 12 | `Effekseer` | 2,226 / `40.78 MB` | `1.80.8` WIP; **MIT**+deps | Master WIP "not for production"; 16 missing submodules; stylized magic/laser samples only | **DEFER** *(ext zip)* | **No** | Use `GPUParticles3D` + shaders; optional external `EffekseerForGodot4` zip later |
| 13 | `humanoit` | 2,900 / `33.91 MB` | MIT code **only**; **assets BLOCKED** | Private **UE EULA** MetaHuman pack; `SAFE-Hair` **noncommercial**; `Nano Banana` **no redistribution**; `Stocking Tears` **pending review**; 0 NSFW/nude controls | **DROP** | **No** | Legally barred for shipping; use CC0 VS placeholders + Phase 4 AO-licensed rigs |
| 14 | `motionbricks` | 235 / `2.24 MB` *(432 in HEAD)* | Apache/ONNX; **motions Eval License** | **197 missing LFS pointers (`2,366.70 MB`)**; `assets/motions/LICENSE.txt` §2(e)(viii),(x),(xi) **bans obscene/pornographic, violent/threatening, and illegal use** | **DROP** | **No** | Do NOT run `git lfs pull`; sample clips permanently banned. ONNX optional distant re-eval only |
| 15 | `Saved shares` | 0 / `0 MB` *(8 `.mp4` in HEAD, `71.91 MB`)* | N/A | Windows `MAX_PATH > 260` checkout failure | **DROP** | **No** | Permanently excluded from sparse-checkout |
