extends Node
## Audio bus routing & adaptive noir/heat music hooks.
## Godot 4.7 note: AudioStreamPlayer3D must explicitly set area_mask = 1 for bus zone overrides.

const DEFAULT_SPATIAL_AREA_MASK: int = 1

var combat_intensity: float = 0.0
var active_radio_station: StringName = &"saltline_nights"


func configure_spatial_player(player: AudioStreamPlayer3D) -> void:
	player.area_mask = DEFAULT_SPATIAL_AREA_MASK


func set_combat_intensity(level: float) -> void:
	combat_intensity = clampf(level, 0.0, 1.0)


func play_radio_station(station_id: StringName) -> void:
	active_radio_station = station_id


func trigger_stinger(_stinger_id: StringName) -> void:
	# Wired to assets/audio/sfx/ during Phase 1–2.
	pass
