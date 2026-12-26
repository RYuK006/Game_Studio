class_name WardStreamer
extends RefCounted
## Deterministic 4-ward boundary tracker for Saltline Vice, Berth 14, Glass Basin, and Undergrid.

const BERTH14_Z_THRESHOLD: float = 100.0
const GLASS_BASIN_X_THRESHOLD: float = 100.0
const UNDERGRID_X_THRESHOLD: float = -100.0


static func resolve_ward_id(world_pos: Vector3) -> StringName:
	if world_pos.z >= BERTH14_Z_THRESHOLD:
		return &"berth_14"
	if world_pos.x >= GLASS_BASIN_X_THRESHOLD:
		return &"glass_basin"
	if world_pos.x <= UNDERGRID_X_THRESHOLD:
		return &"undergrid"
	return &"saltline_vice"
