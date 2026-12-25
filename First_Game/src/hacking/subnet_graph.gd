class_name SubnetGraph
extends RefCounted
## Fictional 6-node subnet topology for Loop 2 diegetic OS hacking (zero real-world exploits).

signal graph_changed()

var nodes: Dictionary = {}
var links: Array[Array] = []
var active_route: PackedStringArray = PackedStringArray()
var local_trace: float = 0.0 # 0..100
var mask_time_left: float = 0.0
var alert_triggered: bool = false


func _init() -> void:
	reset_default_graph()


func reset_default_graph() -> void:
	local_trace = 0.0
	mask_time_left = 0.0
	alert_triggered = false
	active_route = PackedStringArray(["gateway"])
	nodes = {
		"gateway": {
			"kind": "Gateway", "discovered": true, "unlocked": true, "powered": true,
			"jammed": false, "trace_cost": 4.0, "pos": Vector2(100, 180), "state": "online",
		},
		"relay_01": {
			"kind": "Relay", "discovered": false, "unlocked": false, "powered": true,
			"jammed": false, "trace_cost": 6.0, "pos": Vector2(260, 110), "state": "locked",
		},
		"cam_hub": {
			"kind": "CameraHub", "discovered": false, "unlocked": false, "powered": true,
			"jammed": false, "trace_cost": 9.0, "pos": Vector2(260, 250), "state": "locked",
		},
		"door_lock": {
			"kind": "DoorLock", "discovered": false, "unlocked": false, "powered": true,
			"jammed": false, "trace_cost": 12.0, "pos": Vector2(430, 110), "state": "locked",
		},
		"power_bus": {
			"kind": "PowerBus", "discovered": false, "unlocked": false, "powered": true,
			"jammed": false, "trace_cost": 10.0, "pos": Vector2(430, 250), "state": "locked",
		},
		"data_vault": {
			"kind": "DataVault", "discovered": false, "unlocked": false, "powered": true,
			"jammed": false, "trace_cost": 18.0, "pos": Vector2(600, 180), "state": "locked",
		},
	}
	links = [
		["gateway", "relay_01"],
		["gateway", "cam_hub"],
		["relay_01", "door_lock"],
		["cam_hub", "power_bus"],
		["relay_01", "power_bus"],
		["door_lock", "data_vault"],
		["power_bus", "data_vault"],
	]
	graph_changed.emit()


func tick(delta: float) -> void:
	if mask_time_left > 0.0:
		mask_time_left = maxf(0.0, mask_time_left - delta)


func add_local_trace(raw_amount: float) -> void:
	var factor: float = 0.5 if mask_time_left > 0.0 else 1.0
	local_trace = clampf(local_trace + raw_amount * factor, 0.0, 100.0)
	if local_trace >= 100.0 and not alert_triggered:
		alert_triggered = true
		HeatManager.add_heat(18.0, HeatManager.HeatVector.CCTV_HACK)
	graph_changed.emit()


func are_linked(a: String, b: String) -> bool:
	for edge: Array in links:
		if (edge[0] == a and edge[1] == b) or (edge[0] == b and edge[1] == a):
			return true
	return false


func get_neighbors(node_id: String) -> PackedStringArray:
	var out: PackedStringArray = PackedStringArray()
	for edge: Array in links:
		if edge[0] == node_id:
			out.append(str(edge[1]))
		elif edge[1] == node_id:
			out.append(str(edge[0]))
	return out
