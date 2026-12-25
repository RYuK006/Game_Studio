extends Node3D
## Minimal Phase 0 boot scene printing verified Godot 4.7.2 runtime diagnostics.

func _ready() -> void:
	var ver: Dictionary = Engine.get_version_info()
	var physics_engine: String = str(ProjectSettings.get_setting("physics/3d/physics_engine", "unknown"))
	var renderer: String = str(ProjectSettings.get_setting("rendering/renderer/rendering_method", "unknown"))
	var vram_mb: float = StreamingManager.get_vram_estimate_mb()
	print("[Vespera Port] Boot OK | Godot %s | Physics: %s | Renderer: %s | VRAM: %.1f MB" % [
		str(ver.get("string", "?")),
		physics_engine,
		renderer,
		vram_mb,
	])
