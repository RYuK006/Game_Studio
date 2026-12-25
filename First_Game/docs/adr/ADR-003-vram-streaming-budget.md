# ADR-003: VRAM, RAM, Disk & Streaming Cell Budgets

- **Status:** Accepted
- **Context:** RTX 3050 6 GB Laptop GPU (must reserve `≥ 1.2 GB` for OS/DWM/Vulkan), `15.3 GB` system RAM, and `~52.2 GB` free `C:\` disk.
- **Decision:** Enforce **`≤ 4.80 GB` VRAM** (VS `≤ 3.65 GB`, hard fail `> 5.3 GB`), **game-process RAM `≤ 4.0 GB` VS / `≤ 6.5 GB` full** (`≤ 10.0–11.5 GB` total system RAM), **hard floor `≥ 15 GB` free `C:\`**, `100 m × 100 m` 3-ring streaming cells, baked `LightmapGI` (SDFGI/VoxelGI OFF), single-active focus `SubViewport` OS, and single recycled `512×288` CCTV `SubViewport`.
- **Consequences:** Phase 3–4 full builds + `ACE-Step` weights (`~10 GB`) + Blender sources will require an external SSD / cloud archive before Phase 3 begins.
