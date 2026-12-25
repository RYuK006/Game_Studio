# *Vespera Port* — Art Bible & Photorealism Budget

- **Visual Target:** Grounded rain-soaked wet-noir photorealism (Miami neon / Vancouver fog / Seoul vertical signage) at **`1080p 30–45 FPS`** on **RTX 3050 6 GB Laptop GPU** (FSR 2.2 Balanced fallback option).
- **Lighting Architecture:** **Baked `LightmapGI` + static `ReflectionProbe` (`ONCE`)**. **NO SDFGI / NO VoxelGI.** Directional shadow atlas `4096`, positional atlas `2048`, max `4–6` dynamic shadow lights (VS) / `6–8` (Full), half-res volumetric fog.
- **PBR Standard:** Material Maker `1.8` exporting **`Godot/Godot 4 ORM`** (AO=R, Roughness=G, Metallic=B). Textures VRAM-compressed (`BC7` albedo/ORM, `BC5` normals, mipmaps ON). Hero props `2048²`, streets/walls `1024²–2048²` trim sheets, minor props `512²`. **Zero uncompressed 4K PNGs.**
- **Modular City Grid:** `4 m × 4 m` kit grid, `3.5–4.0 m` floor height, `100 m × 100 m` cell blocks (`2×2` VS = **`200 × 200 m`**), UV0 tiling + UV1 non-overlapping lightmap unwrap, LOD0/1/2 + merged `_hlod` + `-colonly` / `-convcolonly` suffixes + `OccluderInstance3D` shells.
- **3-Ring Streaming:** Ring 0 (`0–150 m`, full LOD/collision/AI/portal interiors), Ring 1 (`150–350 m`, LOD1–2 visuals only), Ring 2 (`> 350 m`, ward HLOD + emissive cards + coastal fog).
- **Hard Budgets:** VRAM `≤ 3.65 GB` (VS) / **`≤ 4.80 GB` (Full, hard fail `> 5.3 GB`)** · Game RAM `≤ 4.0 GB` (VS) / `≤ 6.5 GB` (Full) · System RAM `≤ 10.0–11.5 GB` · Draw calls `≤ 1,200` (VS) / `≤ 1,800` (Full) · Tris `≤ 1.2 M` (VS) / `≤ 2.0 M` (Full).
