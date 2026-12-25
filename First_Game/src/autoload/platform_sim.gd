extends Node
## Loop 1 fixed-interval simulation (5 real sec = 5 in-game min on canonical 1s=1m scale).
## Abstract fictional darknet infrastructure simulation; no real networking or crypto.

enum PolicyTier {
	CONSERVATIVE,
	PERMISSIVE,
	SYNDICATE_COERCED,
	WHISTLEBLOWER_SABOTAGE,
}

const PLATFORM_TICK_SEC: float = 5.0
const POLICY_MULTIPLIERS: Dictionary = {
	PolicyTier.CONSERVATIVE: {"revenue": 1.0, "heat_per_hr": 0.2, "paranoia": 0.05},
	PolicyTier.PERMISSIVE: {"revenue": 1.8, "heat_per_hr": 1.4, "paranoia": 0.20},
	PolicyTier.SYNDICATE_COERCED: {"revenue": 3.0, "heat_per_hr": 3.2, "paranoia": 0.65},
	PolicyTier.WHISTLEBLOWER_SABOTAGE: {"revenue": 0.4, "heat_per_hr": -2.0, "paranoia": 0.45},
}

var nodes: Dictionary = {}
var channel_policies: Dictionary = {"default_salon": PolicyTier.CONSERVATIVE}
var uptime_pct: float = 1.0
var active_disruption: StringName = &""
var _accumulator: float = 0.0


func _ready() -> void:
	_init_starter_nodes()


func _process(delta: float) -> void:
	if GameState.paused_time:
		return
	_accumulator += delta
	if _accumulator >= PLATFORM_TICK_SEC:
		_accumulator -= PLATFORM_TICK_SEC
		tick(PLATFORM_TICK_SEC * GameState.IN_GAME_MINUTES_PER_REAL_SEC)


func _init_starter_nodes() -> void:
	nodes = {
		"safehouse_mini": {"capacity": 20.0, "load": 6.0, "thermal": 0.25, "integrity": 1.0, "powered": true},
		"bunker_rack_01": {"capacity": 60.0, "load": 18.0, "thermal": 0.30, "integrity": 1.0, "powered": true},
		"garage_proxy": {"capacity": 15.0, "load": 5.0, "thermal": 0.15, "integrity": 1.0, "powered": true},
	}


func tick(delta_in_game_minutes: float) -> void:
	var hours: float = delta_in_game_minutes / 60.0
	var total_cap: float = 0.0
	var total_load: float = 0.0
	for node_data: Dictionary in nodes.values():
		if bool(node_data.get("powered", false)) and float(node_data.get("integrity", 0.0)) > 0.0:
			total_cap += float(node_data.get("capacity", 0.0))
			total_load += float(node_data.get("load", 0.0))
	uptime_pct = clampf(total_cap / maxf(total_load, 1.0), 0.0, 1.0)
	var policy: PolicyTier = int(channel_policies.get("default_salon", PolicyTier.CONSERVATIVE)) as PolicyTier
	var mod: Dictionary = POLICY_MULTIPLIERS[policy]
	var gross_income: float = uptime_pct * 25.0 * float(mod["revenue"]) * hours
	if gross_income > 0.0:
		LedgerService.deposit_hot(gross_income, &"platform_subscription")
	HeatManager.add_heat(float(mod["heat_per_hr"]) * hours, HeatManager.HeatVector.PLATFORM_POLICY)
	HeatManager.add_paranoia(float(mod["paranoia"]) * hours, &"platform_pressure")


func set_policy(channel: StringName, tier: PolicyTier) -> void:
	channel_policies[String(channel)] = tier


func set_node_power(node_id: StringName, powered: bool) -> void:
	var key: String = String(node_id)
	if nodes.has(key):
		nodes[key]["powered"] = powered
		if not powered:
			EventBus.platform_alert.emit(node_id, &"power_lost")


func get_dashboard_snapshot() -> Dictionary:
	return {
		"uptime_pct": uptime_pct,
		"node_count": nodes.size(),
		"nodes": nodes.duplicate(true),
		"active_disruption": String(active_disruption),
		"policies": channel_policies.duplicate(true),
	}


func to_save_dict() -> Dictionary:
	return {
		"nodes": nodes.duplicate(true),
		"channel_policies": channel_policies.duplicate(true),
		"uptime_pct": uptime_pct,
		"active_disruption": String(active_disruption),
	}


func from_save_dict(data: Dictionary) -> void:
	var loaded_nodes: Variant = data.get("nodes", {})
	if loaded_nodes is Dictionary and not loaded_nodes.is_empty():
		nodes = loaded_nodes.duplicate(true)
	var loaded_policies: Variant = data.get("channel_policies", {})
	if loaded_policies is Dictionary:
		channel_policies = loaded_policies.duplicate(true)
	uptime_pct = float(data.get("uptime_pct", 1.0))
	active_disruption = StringName(str(data.get("active_disruption", "")))
