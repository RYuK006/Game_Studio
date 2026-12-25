extends Node
## Single source of truth for campaign flags, canonical time scale, and active game mode.
## Canonical time ratio: 1 real second = 1 in-game minute (PlatformSim ticks every 5 real sec).

enum GameMode {
	FREE_ROAM,
	OS_FOCUS,
	COVER_COMBAT,
	DIALOGUE,
	INTERROGATION,
	ESCAPE_ARC,
}

const IN_GAME_MINUTES_PER_REAL_SEC: float = 1.0
const SCHEMA_VERSION: int = 1

var mode: GameMode = GameMode.FREE_ROAM
var in_game_minutes: float = 22.0 * 60.0 # Start at 22:00 rain-slicked noir night.
var flags: Dictionary = {}
var active_ward_id: StringName = &"saltline_vice"
var paused_time: bool = false


func _process(delta: float) -> void:
	if paused_time or mode == GameMode.INTERROGATION:
		return
	in_game_minutes += delta * IN_GAME_MINUTES_PER_REAL_SEC


func transition_mode(next_mode: GameMode) -> void:
	if mode == next_mode:
		return
	var previous: GameMode = mode
	mode = next_mode
	EventBus.game_mode_changed.emit(previous, next_mode)


func set_flag(flag_id: StringName, value: Variant = true) -> void:
	flags[String(flag_id)] = value


func get_flag(flag_id: StringName, default_value: Variant = false) -> Variant:
	return flags.get(String(flag_id), default_value)


func to_save_dict() -> Dictionary:
	return {
		"schema_version": SCHEMA_VERSION,
		"mode": mode,
		"in_game_minutes": in_game_minutes,
		"active_ward_id": String(active_ward_id),
		"flags": flags.duplicate(true),
	}


func from_save_dict(data: Dictionary) -> void:
	mode = int(data.get("mode", GameMode.FREE_ROAM)) as GameMode
	in_game_minutes = float(data.get("in_game_minutes", 22.0 * 60.0))
	active_ward_id = StringName(str(data.get("active_ward_id", "saltline_vice")))
	var loaded_flags: Variant = data.get("flags", {})
	flags = loaded_flags.duplicate(true) if loaded_flags is Dictionary else {}
