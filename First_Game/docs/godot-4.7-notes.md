# Godot 4.7.2 Technical Guardrails

Sourced from `Claude-Code-Game-Studios/docs/engine-reference/godot/{VERSION.md,current-best-practices.md,breaking-changes.md}`:

1. **`AudioStreamPlayer3D.area_mask`:** Default changed to `0` in Godot 4.7 — always set `area_mask = 1` (via `AudioDirector.configure_spatial_player()`) for reverb/interior bus zone overrides.
2. **Packed-array element setters:** Mutating `arr[i] = val` skips property setters in 4.7; reassign the full array or emit an explicit dirty signal.
3. **`WorldBoundaryShape3D` `plane.d`:** Sign convention flipped in 4.7 — never copy 4.6 values blindly.
4. **`SoftBody3D` mass:** Interpreted as `1 kg` total mass in 4.7 — avoid for vehicles/drapes unless explicitly re-tuned.
5. **`@abstract` & typed overrides:** Override methods must include explicit `return` statements matching parent signature.
6. **Headless testing:** Matches `Claude-Code-Game-Studios/.claude/engines/engines.tsv` convention using `addons/gdUnit4/bin/GdUnitCmdTool.gd` (deferred until compatibility verified on `4.7.2`).
