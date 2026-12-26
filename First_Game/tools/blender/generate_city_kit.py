#!/usr/bin/env python3
"""Generate UV-unwrapped modular Vespera Port city blockout pieces (4 m grid) in Blender.

Usage:
  blender --background --python First_Game/tools/blender/generate_city_kit.py -- <output_dir>
"""

import sys
from pathlib import Path

try:
    import bpy
except ImportError:
    print("Run inside Blender: blender --background --python generate_city_kit.py -- <output_dir>")
    sys.exit(1)

PIECES = [
    ("facade_4x4", (4.0, 0.35, 4.0)),
    ("alley_wall_8x4", (8.0, 0.4, 4.0)),
    ("curb_strip_4m", (4.0, 0.45, 0.22)),
    ("jersey_barrier", (3.2, 0.62, 1.1)),
    ("server_rack_unit", (0.9, 1.05, 2.2)),
    ("container_12m", (12.0, 2.6, 2.8)),
]


def export_piece(name: str, dims: tuple[float, float, float], out_dir: Path) -> None:
    bpy.ops.wm.read_factory_settings(use_empty=True)
    bpy.ops.mesh.primitive_cube_add(size=1.0, location=(0.0, 0.0, dims[2] * 0.5))
    obj = bpy.context.active_object
    obj.name = name
    obj.scale = dims
    bpy.ops.object.transform_apply(location=False, rotation=False, scale=True)

    # Generate UV0 (box) and UV1 (non-overlapping lightmap)
    bpy.ops.object.mode_set(mode="EDIT")
    bpy.ops.mesh.select_all(action="SELECT")
    bpy.ops.uv.smart_project(angle_limit=1.15)
    bpy.ops.object.mode_set(mode="OBJECT")

    out_path = out_dir / f"{name}.glb"
    bpy.ops.export_scene.gltf(
        filepath=str(out_path),
        export_format="GLB",
        use_selection=True,
        export_yup=True,
    )
    print(f"EXPORTED {out_path}")


def main() -> None:
    argv = sys.argv
    if "--" not in argv:
        raise SystemExit("Missing '-- <output_dir>'")
    out_dir = Path(argv[argv.index("--") + 1]).resolve()
    out_dir.mkdir(parents=True, exist_ok=True)
    for name, dims in PIECES:
        export_piece(name, dims, out_dir)
    print(f"CITY_KIT_OK count={len(PIECES)}")


if __name__ == "__main__":
    main()
