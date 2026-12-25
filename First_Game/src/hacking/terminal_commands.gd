class_name TerminalCommands
extends RefCounted
## Registers and executes all 9 fictional Loop 2 OS commands via TerminalCommandBase.
## Strictly fictional game verbs: scan, ping, route, mask, hijack, trip, pull, scrub, abort.

class ScanCmd extends TerminalCommandBase:
	func command_name() -> String:
		return "scan"

	func execute(args: PackedStringArray, ctx: Dictionary) -> Dictionary:
		var graph: SubnetGraph = ctx["graph"]
		var origin: String = args[0] if args.size() > 0 else (graph.active_route[graph.active_route.size() - 1] if not graph.active_route.is_empty() else "gateway")
		if not graph.nodes.has(origin):
			return {"ok": false, "log": "Unknown node: %s" % origin}
		var found: PackedStringArray = PackedStringArray()
		for n_id: String in graph.get_neighbors(origin):
			graph.nodes[n_id]["discovered"] = true
			found.append(n_id)
		graph.add_local_trace(3.0)
		return {"ok": true, "log": "Scanned %s -> visible: [%s]" % [origin, ", ".join(found)]}


class PingCmd extends TerminalCommandBase:
	func command_name() -> String:
		return "ping"

	func execute(args: PackedStringArray, ctx: Dictionary) -> Dictionary:
		var graph: SubnetGraph = ctx["graph"]
		if args.is_empty():
			return {"ok": false, "log": "Usage: ping <node>"}
		var target: String = args[0]
		if not graph.nodes.has(target):
			return {"ok": false, "log": "Unknown node: %s" % target}
		var n: Dictionary = graph.nodes[target]
		var status: String = "ONLINE" if bool(n["powered"]) and not bool(n["jammed"]) else ("JAMMED" if bool(n["jammed"]) else "UNPOWERED")
		return {"ok": true, "log": "PING %s (%s): %s | trace_cost=%.0f" % [target, n["kind"], status, float(n["trace_cost"])]}


class RouteCmd extends TerminalCommandBase:
	func command_name() -> String:
		return "route"

	func execute(args: PackedStringArray, ctx: Dictionary) -> Dictionary:
		var graph: SubnetGraph = ctx["graph"]
		if args.size() < 2:
			return {"ok": false, "log": "Usage: route <src> <dst>"}
		var src: String = args[0]
		var dst: String = args[1]
		if not graph.nodes.has(src) or not graph.nodes.has(dst):
			return {"ok": false, "log": "Invalid node in route."}
		if not graph.are_linked(src, dst):
			return {"ok": false, "log": "No direct hop between %s and %s." % [src, dst]}
		if not bool(graph.nodes[dst]["discovered"]):
			return {"ok": false, "log": "Target %s not scanned yet. Run: scan %s" % [dst, src]}
		graph.nodes[dst]["unlocked"] = true
		graph.nodes[dst]["state"] = "routed"
		if not graph.active_route.has(dst):
			# Godot 4.7 packed-array rule: reassign full array rather than relying on element setter.
			var next_route: PackedStringArray = graph.active_route.duplicate()
			next_route.append(dst)
			graph.active_route = next_route
		graph.add_local_trace(float(graph.nodes[dst]["trace_cost"]) * 0.5)
		return {"ok": true, "log": "Routed %s -> %s (hops=%d)" % [src, dst, graph.active_route.size()]}


class MaskCmd extends TerminalCommandBase:
	func command_name() -> String:
		return "mask"

	func execute(_args: PackedStringArray, ctx: Dictionary) -> Dictionary:
		var graph: SubnetGraph = ctx["graph"]
		graph.mask_time_left = 15.0
		graph.graph_changed.emit()
		return {"ok": true, "log": "Trace mask active (50% buildup for 15s)."}


class HijackCmd extends TerminalCommandBase:
	func command_name() -> String:
		return "hijack"

	func execute(args: PackedStringArray, ctx: Dictionary) -> Dictionary:
		var graph: SubnetGraph = ctx["graph"]
		var target: String = args[0] if args.size() > 0 else "cam_hub"
		if not graph.nodes.has(target) or graph.nodes[target]["kind"] != "CameraHub":
			return {"ok": false, "log": "Target must be a CameraHub node."}
		graph.nodes[target]["state"] = "hijacked"
		graph.nodes[target]["discovered"] = true
		graph.nodes[target]["unlocked"] = true
		graph.add_local_trace(9.0)
		HeatManager.add_heat(4.0, HeatManager.HeatVector.CCTV_HACK)
		ctx["cctv_hijacked"] = true
		EventBus.intel_acquired.emit(&"cctv_loop_active")
		return {"ok": true, "log": "CCTV %s hijacked: feed looped (20-45s), patrol tags enabled." % target}


class TripCmd extends TerminalCommandBase:
	func command_name() -> String:
		return "trip"

	func execute(args: PackedStringArray, ctx: Dictionary) -> Dictionary:
		var graph: SubnetGraph = ctx["graph"]
		if args.is_empty():
			return {"ok": false, "log": "Usage: trip <door_lock|power_bus>"}
		var target: String = args[0]
		if not graph.nodes.has(target):
			return {"ok": false, "log": "Unknown node: %s" % target}
		var kind: String = str(graph.nodes[target]["kind"])
		if kind != "DoorLock" and kind != "PowerBus":
			return {"ok": false, "log": "Only DoorLock or PowerBus nodes can be tripped."}
		var was_powered: bool = bool(graph.nodes[target]["powered"])
		graph.nodes[target]["powered"] = not was_powered
		graph.nodes[target]["state"] = "tripped" if was_powered else "online"
		graph.add_local_trace(float(graph.nodes[target]["trace_cost"]))
		if kind == "PowerBus":
			PlatformSim.set_node_power(&"bunker_rack_01", not was_powered)
		ctx["tripped_node"] = target
		return {"ok": true, "log": "Tripped %s -> powered=%s" % [target, str(not was_powered)]}


class PullCmd extends TerminalCommandBase:
	func command_name() -> String:
		return "pull"

	func execute(args: PackedStringArray, ctx: Dictionary) -> Dictionary:
		var graph: SubnetGraph = ctx["graph"]
		var target: String = args[0] if args.size() > 0 else "data_vault"
		if not graph.nodes.has(target) or graph.nodes[target]["kind"] != "DataVault":
			return {"ok": false, "log": "Target must be a DataVault node."}
		if not bool(graph.nodes[target]["unlocked"]):
			return {"ok": false, "log": "Route into %s first (scan -> route)." % target}
		graph.nodes[target]["state"] = "pulled"
		graph.add_local_trace(18.0)
		LedgerService.deposit_hot(750.0, &"vault_extract")
		GameState.set_flag(&"intel_saltline_ledger", true)
		EventBus.intel_acquired.emit(&"intel_saltline_ledger")
		return {"ok": true, "log": "Extracted fictional ledger fragment (+750 Hot Ledger, intel flag set)."}


class ScrubCmd extends TerminalCommandBase:
	func command_name() -> String:
		return "scrub"

	func execute(_args: PackedStringArray, ctx: Dictionary) -> Dictionary:
		var graph: SubnetGraph = ctx["graph"]
		graph.local_trace = maxf(0.0, graph.local_trace - 35.0)
		graph.alert_triggered = false
		HeatManager.trace_exposure = maxf(0.0, HeatManager.trace_exposure - 18.0)
		graph.graph_changed.emit()
		return {"ok": true, "log": "Scrubbed local trace (-35) and global exposure (-18)."}


class AbortCmd extends TerminalCommandBase:
	func command_name() -> String:
		return "abort"

	func execute(_args: PackedStringArray, ctx: Dictionary) -> Dictionary:
		ctx["abort_requested"] = true
		return {"ok": true, "log": "Disconnected OS focus; returning to 3rd-person view."}


var _registry: Dictionary = {}


func _init() -> void:
	var cmds: Array[TerminalCommandBase] = [
		ScanCmd.new(),
		PingCmd.new(),
		RouteCmd.new(),
		MaskCmd.new(),
		HijackCmd.new(),
		TripCmd.new(),
		PullCmd.new(),
		ScrubCmd.new(),
		AbortCmd.new(),
	]
	for cmd: TerminalCommandBase in cmds:
		_registry[cmd.command_name()] = cmd


func get_command_names() -> PackedStringArray:
	var names: PackedStringArray = PackedStringArray()
	for k: String in _registry.keys():
		names.append(k)
	names.sort()
	return names


func run_line(raw_line: String, ctx: Dictionary) -> Dictionary:
	var tokens: PackedStringArray = raw_line.strip_edges().to_lower().split(" ", false)
	if tokens.is_empty():
		return {"ok": false, "log": "Enter a command: " + ", ".join(get_command_names())}
	var verb: String = tokens[0]
	if not _registry.has(verb):
		return {"ok": false, "log": "Unknown command '%s'. Valid: %s" % [verb, ", ".join(get_command_names())]}
	var args: PackedStringArray = tokens.slice(1)
	var cmd: TerminalCommandBase = _registry[verb]
	return cmd.execute(args, ctx)
