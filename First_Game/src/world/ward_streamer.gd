class_name WardStreamer
extends RefCounted
## Simple deterministic ward boundary tracker between Saltline Vice (Z<100) and Berth 14 (Z>=100).

const BERTH14_Z_THRESHOLD: float = 100.0


static func resolve_ward_id(world_pos: Vector3) -> StringName:
	if world_pos.z >= BERTH14_Z_THRESHOLD:
		return &"berth_14"
	return &"saltline_vice"
