#!/usr/bin/env python3
"""Blender headless script: import fuji-drift r34.glb, strip trademarked emblems/badges,
rename to fictional Kuroda V-Spec coupe, preserve wheel rig hierarchy, and export GLB.

Usage:
  blender --background --python First_Game/tools/blender/debrand_coupe.py -- <input.glb> <output.glb>
"""

import sys
from pathlib import Path

try:
    import bpy
except ImportError:
    print("Run this script inside Blender: blender --background --python debrand_coupe.py -- in.glb out.glb")
    sys.exit(1)

EMBLEM_KEYWORDS = ("skyline", "gtr", "gt-r", "nissan", "emblem", "badge", "plate")


def main() -> None:
    argv = sys.argv
    if "--" not in argv:
        raise SystemExit("Missing '-- <input.glb> <output.glb>' arguments")
    args = argv[argv.index("--") + 1 :]
    if len(args) < 2:
        raise SystemExit("Provide input and output GLB paths")
    in_path = Path(args[0]).resolve()
    out_path = Path(args[1]).resolve()

    bpy.ops.wm.read_factory_settings(use_empty=True)
    bpy.ops.import_scene.gltf(filepath=str(in_path))

    removed = []
    for obj in list(bpy.data.objects):
        lname = obj.name.lower()
        if any(k in lname for k in EMBLEM_KEYWORDS):
            removed.append(obj.name)
            bpy.data.objects.remove(obj, do_unlink=True)
        elif obj.name == "R34":
            obj.name = "Coupe_Mk4"

    # Scrub material names mentioning trademarked brands
    for mat in bpy.data.materials:
        ml = mat.name.lower()
        if "skyline" in ml or "nissan" in ml or "gtr" in ml:
            mat.name = "Kuroda_Mat_" + mat.name.replace("SKYLINE", "MK4").replace("Nissan", "Kuroda")

    out_path.parent.mkdir(parents=True, exist_ok=True)
    bpy.ops.export_scene.gltf(
        filepath=str(out_path),
        export_format="GLB",
        use_selection=False,
        export_yup=True,
        export_apply=False,
    )
    print(f"DEBRAND_OK removed={len(removed)} items={removed} out={out_path}")


if __name__ == "__main__":
    main()
