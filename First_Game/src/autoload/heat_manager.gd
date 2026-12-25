extends Node
## 5-tier heat escalation, trace/doxxing, paranoia meter, and raid/burn protocol hooks.
## Tiers: 0 Clear, 1 Local PD, 2 Cyber TF, 3 Syndicate Hit, 4 Joint TF, 5 Federal Raid.

enum HeatVector {
	STREET_VIOLENCE,
	CCTV_HACK,
	PLATFORM_POLICY,
	WITNESS_REPORT,
	SAFEHOUSE_BURN,
}

const DOXX_WARNING_THRESHOLD: float = 60.0
const RAID_TRIGGER_THRESHOLD: float = 85.0

var heat_score: float = 0.0 # 0.0 .. 100.0 mapped across 6 states (0..5)
var current_tier: int = 0
var trace_exposure: float = 0.0
var paranoia: float = 0.0
var active_raid_location: StringName = &""
var raid_time_remaining: float = 0.0


func _process(delta: float) -> void:
	if active_raid_location != &"" and raid_time_remaining > 0.0:
		raid_time_remaining = maxf(0.0, raid_time_remaining - delta)
		if raid_time_remaining <= 0.0:
			var loc: StringName = active_raid_location
			active_raid_location = &""
			EventBus.arrest_triggered.emit({"reason": "raid_timer_expired", "location": String(loc)})


func add_heat(amount: float, _vector: HeatVector) -> void:
	heat_score = clampf(heat_score + amount, 0.0, 100.0)
	trace_exposure = clampf(trace_exposure + maxf(amount * 0.6, 0.0), 0.0, 100.0)
	_refresh_tier()
	if trace_exposure >= RAID_TRIGGER_THRESHOLD and active_raid_location == &"":
		start_raid_timer(&"safehouse_saltline", 180.0)


func add_paranoia(delta: float, _reason: StringName) -> void:
	var old_band: StringName = get_paranoia_band()
	paranoia = clampf(paranoia + delta, 0.0, 100.0)
	var new_band: StringName = get_paranoia_band()
	if new_band != old_band:
		EventBus.paranoia_threshold_crossed.emit(paranoia, new_band)


func get_paranoia_band() -> StringName:
	if paranoia >= 70.0:
		return &"spiraling"
	if paranoia >= 35.0:
		return &"strained"
	return &"low"


func start_raid_timer(location_id: StringName, duration_sec: float) -> void:
	active_raid_location = location_id
	raid_time_remaining = duration_sec
	EventBus.raid_timer_started.emit(location_id, duration_sec)


func execute_burn_protocol(safehouse_id: StringName) -> void:
	GameState.set_flag(StringName("burned_" + String(safehouse_id)), true)
	heat_score = maxf(0.0, heat_score - 35.0)
	trace_exposure = maxf(0.0, trace_exposure - 50.0)
	if active_raid_location == safehouse_id:
		active_raid_location = &""
		raid_time_remaining = 0.0
		EventBus.raid_timer_cleared.emit(safehouse_id)
	_refresh_tier()


func decay_step(dt: float) -> void:
	heat_score = maxf(0.0, heat_score - dt * 0.1)
	_refresh_tier()


func _refresh_tier() -> void:
	var next_tier: int = clampi(int(floor(heat_score / 20.0)), 0, 5)
	if next_tier != current_tier:
		var prev: int = current_tier
		current_tier = next_tier
		EventBus.heat_tier_changed.emit(prev, next_tier)
		if current_tier == 5:
			LedgerService.freeze_hot_ledger(true)


func to_save_dict() -> Dictionary:
	return {
		"heat_score": heat_score,
		"trace_exposure": trace_exposure,
		"paranoia": paranoia,
		"active_raid_location": String(active_raid_location),
		"raid_time_remaining": raid_time_remaining,
	}


func from_save_dict(data: Dictionary) -> void:
	heat_score = float(data.get("heat_score", 0.0))
	trace_exposure = float(data.get("trace_exposure", 0.0))
	paranoia = float(data.get("paranoia", 0.0))
	active_raid_location = StringName(str(data.get("active_raid_location", "")))
	raid_time_remaining = float(data.get("raid_time_remaining", 0.0))
	_refresh_tier()
