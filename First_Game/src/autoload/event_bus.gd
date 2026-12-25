extends Node
## Global typed event bus decoupling Platform, Hacking, Sandbox, and Heat systems.

signal heat_tier_changed(old_tier: int, new_tier: int)
signal raid_timer_started(location_id: StringName, duration_sec: float)
signal raid_timer_cleared(location_id: StringName)
signal platform_alert(node_id: StringName, kind: StringName)
signal paranoia_threshold_crossed(level: float, band: StringName)
signal arrest_triggered(context: Dictionary)
signal intel_acquired(flag_id: StringName)
signal ward_cell_ready(cell_id: StringName)
signal ledger_updated(fiat: float, hot_balance: float, frozen: bool)
signal game_mode_changed(old_mode: int, new_mode: int)
