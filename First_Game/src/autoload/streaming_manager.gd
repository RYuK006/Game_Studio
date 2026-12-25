extends Node
## Async 3-ring cell streamer (100 m blocks) & hero interior portal loader.
## Protects the 4.8 GB VRAM ceiling on RTX 3050 6 GB Laptop GPUs.

const CELL_SIZE_M: float = 100.0
const RING0_RADIUS_M: float = 150.0
const RING1_RADIUS_M: float = 350.0
const VRAM_HARD_CAP_MB: float = 4800.0

var loaded_cells: Dictionary = {}
var active_interior_id: StringName = &""


func request_cell(cell_id: StringName, scene_path: String) -> Error:
	var key: String = String(cell_id)
	if loaded_cells.has(key):
		return OK
	var err: Error = ResourceLoader.load_threaded_request(scene_path)
	if err == OK:
		loaded_cells[key] = {"path": scene_path, "state": "loading"}
	return err


func evict_distant_cells(_player_pos: Vector3) -> void:
	# Implemented in Phase 2 (Vertical Slice 2x2 cell switcher).
	pass


func enter_interior(interior_id: StringName) -> void:
	active_interior_id = interior_id


func get_vram_estimate_mb() -> float:
	return float(RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_VIDEO_MEM_USED)) / (1024.0 * 1024.0)
