class_name OSTerminalUI
extends Control
## Diegetic 1024x640 Nightjar OS UI rendered inside SubViewport + interactive focus view.
## Clickable 6-node graph, all 9 fictional CLI verbs, PlatformSim dashboard, and CCTV preview.

signal abort_requested()
signal cctv_hijack_changed(active: bool)
signal node_tripped(node_id: String)

var graph: SubnetGraph = SubnetGraph.new()
var commands: TerminalCommands = TerminalCommands.new()
var selected_node_id: String = "gateway"
var cctv_texture: Texture2D = null
var cctv_active: bool = false
var _history: Array[String] = []
var _history_idx: int = -1

var _log_box: RichTextLabel = null
var _cli_input: LineEdit = null
var _status_label: Label = null
var _graph_canvas: Control = null
var _cctv_rect: TextureRect = null
var _node_buttons: Dictionary = {}
var _policy_btn: OptionButton = null


func _ready() -> void:
	custom_minimum_size = Vector2(1024, 640)
	set_anchors_preset(Control.PRESET_FULL_RECT)
	_build_layout()
	graph.graph_changed.connect(_refresh_graph_visuals)
	EventBus.ledger_updated.connect(func(_f: float, _h: float, _fr: bool) -> void: _refresh_status())
	EventBus.heat_tier_changed.connect(func(_o: int, _n: int) -> void: _refresh_status())
	_append_log("[NIGHTJAR OS v0.1] Fictional sandbox terminal ready. Type or click nodes.")
	_append_log("Verbs: " + ", ".join(commands.get_command_names()))
	_refresh_graph_visuals()
	_refresh_status()


func _process(delta: float) -> void:
	graph.tick(delta)
	_refresh_status()


func set_cctv_texture(tex: Texture2D) -> void:
	cctv_texture = tex
	if _cctv_rect != null:
		_cctv_rect.texture = tex


func execute_cli(raw_line: String) -> Dictionary:
	var ctx: Dictionary = {
		"graph": graph,
		"cctv_hijacked": cctv_active,
		"tripped_node": "",
		"abort_requested": false,
	}
	var res: Dictionary = commands.run_line(raw_line, ctx)
	_append_log("> %s" % raw_line)
	_append_log(("  " if bool(res.get("ok", false)) else "  [!] ") + str(res.get("log", "")))
	if bool(ctx.get("cctv_hijacked", false)) != cctv_active:
		cctv_active = bool(ctx["cctv_hijacked"])
		cctv_hijack_changed.emit(cctv_active)
	var tripped: String = str(ctx.get("tripped_node", ""))
	if tripped != "":
		node_tripped.emit(tripped)
	if bool(ctx.get("abort_requested", false)):
		abort_requested.emit()
	_refresh_graph_visuals()
	_refresh_status()
	return res


func _build_layout() -> void:
	var bg: ColorRect = ColorRect.new()
	bg.color = Color(0.035, 0.05, 0.075, 0.98)
	bg.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(bg)

	var root_vbox: VBoxContainer = VBoxContainer.new()
	root_vbox.set_anchors_preset(Control.PRESET_FULL_RECT)
	root_vbox.add_theme_constant_override("separation", 6)
	add_child(root_vbox)

	# Header / live PlatformSim status bar
	_status_label = Label.new()
	_status_label.custom_minimum_size = Vector2(0, 32)
	_status_label.add_theme_color_override("font_color", Color(0.45, 0.92, 0.85))
	root_vbox.add_child(_status_label)

	var mid_hbox: HBoxContainer = HBoxContainer.new()
	mid_hbox.size_flags_vertical = Control.SIZE_EXPAND_FILL
	mid_hbox.add_theme_constant_override("separation", 8)
	root_vbox.add_child(mid_hbox)

	# Left: Clickable 6-node subnet graph
	_graph_canvas = _GraphCanvas.new(graph)
	_graph_canvas.custom_minimum_size = Vector2(680, 360)
	_graph_canvas.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	mid_hbox.add_child(_graph_canvas)
	for node_id: String in graph.nodes.keys():
		var nd: Dictionary = graph.nodes[node_id]
		var btn: Button = Button.new()
		btn.text = "%s\n[%s]" % [node_id, nd["kind"]]
		btn.position = Vector2(nd["pos"]) - Vector2(54, 24)
		btn.size = Vector2(108, 48)
		btn.pressed.connect(_on_node_clicked.bind(node_id))
		_graph_canvas.add_child(btn)
		_node_buttons[node_id] = btn

	# Right: PlatformSim controls + recycled CCTV viewport preview
	var side_vbox: VBoxContainer = VBoxContainer.new()
	side_vbox.custom_minimum_size = Vector2(310, 0)
	side_vbox.add_theme_constant_override("separation", 6)
	mid_hbox.add_child(side_vbox)

	var pol_lbl: Label = Label.new()
	pol_lbl.text = "CHANNEL POLICY"
	side_vbox.add_child(pol_lbl)

	_policy_btn = OptionButton.new()
	_policy_btn.add_item("Conservative (1.0x | Low Heat)", PlatformSim.PolicyTier.CONSERVATIVE)
	_policy_btn.add_item("Permissive (1.8x | Med Heat)", PlatformSim.PolicyTier.PERMISSIVE)
	_policy_btn.add_item("Syndicate-Coerced (3.0x | High)", PlatformSim.PolicyTier.SYNDICATE_COERCED)
	_policy_btn.add_item("Whistleblower (0.4x | -Heat)", PlatformSim.PolicyTier.WHISTLEBLOWER_SABOTAGE)
	_policy_btn.item_selected.connect(func(idx: int) -> void:
		PlatformSim.set_policy(&"default_salon", idx as PlatformSim.PolicyTier)
		_append_log("Policy switched -> %s" % _policy_btn.get_item_text(idx))
		_refresh_status()
	)
	side_vbox.add_child(_policy_btn)

	var route_btn: Button = Button.new()
	route_btn.text = "Shell-Route 200 Hot -> Fiat (10% fee)"
	route_btn.pressed.connect(func() -> void:
		var err: Error = LedgerService.queue_shell_route(200.0, &"dockside_import", 0.10, 60.0)
		_append_log("Shell-route queued (200 Hot)." if err == OK else "[!] Shell-route failed (frozen or insufficient Hot).")
		_refresh_status()
	)
	side_vbox.add_child(route_btn)

	var cctv_lbl: Label = Label.new()
	cctv_lbl.text = "CCTV FEED (512x288 RECYCLED)"
	side_vbox.add_child(cctv_lbl)

	_cctv_rect = TextureRect.new()
	_cctv_rect.custom_minimum_size = Vector2(300, 168)
	_cctv_rect.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	_cctv_rect.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	if cctv_texture != null:
		_cctv_rect.texture = cctv_texture
	side_vbox.add_child(_cctv_rect)

	# Quick-action buttons (controller-friendly access to all 9 verbs)
	var quick_grid: GridContainer = GridContainer.new()
	quick_grid.columns = 5
	quick_grid.add_theme_constant_override("h_separation", 4)
	quick_grid.add_theme_constant_override("v_separation", 4)
	root_vbox.add_child(quick_grid)
	var presets: Array[Array] = [
		["scan", "scan"],
		["ping", "ping"],
		["route", "route"],
		["mask", "mask"],
		["hijack", "hijack cam_hub"],
		["trip door", "trip door_lock"],
		["trip pwr", "trip power_bus"],
		["pull", "pull data_vault"],
		["scrub", "scrub"],
		["abort [Tab]", "abort"],
	]
	for p: Array in presets:
		var qb: Button = Button.new()
		qb.text = str(p[0])
		qb.pressed.connect(_on_quick_verb.bind(str(p[1])))
		quick_grid.add_child(qb)

	# Console output log + CLI input
	_log_box = RichTextLabel.new()
	_log_box.custom_minimum_size = Vector2(0, 130)
	_log_box.scroll_following = true
	_log_box.add_theme_color_override("default_color", Color(0.75, 0.96, 0.88))
	root_vbox.add_child(_log_box)

	_cli_input = LineEdit.new()
	_cli_input.placeholder_text = "nightjar> scan | ping <node> | route <src> <dst> | mask | hijack | trip | pull | scrub | abort"
	_cli_input.text_submitted.connect(_on_cli_submitted)
	_cli_input.gui_input.connect(_on_cli_key)
	root_vbox.add_child(_cli_input)


func _on_node_clicked(node_id: String) -> void:
	selected_node_id = node_id
	_append_log("Selected node: %s" % node_id)
	_refresh_graph_visuals()


func _on_quick_verb(cmd_template: String) -> void:
	if cmd_template == "scan":
		execute_cli("scan " + selected_node_id)
	elif cmd_template == "ping":
		execute_cli("ping " + selected_node_id)
	elif cmd_template == "route":
		var src: String = graph.active_route[graph.active_route.size() - 1] if not graph.active_route.is_empty() else "gateway"
		execute_cli("route %s %s" % [src, selected_node_id])
	else:
		execute_cli(cmd_template)


func _on_cli_submitted(text: String) -> void:
	var trimmed: String = text.strip_edges()
	if trimmed == "":
		return
	_history.append(trimmed)
	_history_idx = _history.size()
	_cli_input.clear()
	execute_cli(trimmed)


func _on_cli_key(event: InputEvent) -> void:
	if not (event is InputEventKey) or not event.pressed:
		return
	var k: InputEventKey = event
	if k.keycode == KEY_UP and not _history.is_empty():
		_history_idx = maxi(0, _history_idx - 1)
		_cli_input.text = _history[_history_idx]
		_cli_input.caret_column = _cli_input.text.length()
	elif k.keycode == KEY_DOWN and not _history.is_empty():
		_history_idx = mini(_history.size(), _history_idx + 1)
		_cli_input.text = _history[_history_idx] if _history_idx < _history.size() else ""
		_cli_input.caret_column = _cli_input.text.length()


func _refresh_graph_visuals() -> void:
	if _graph_canvas != null:
		_graph_canvas.queue_redraw()
	for node_id: String in _node_buttons.keys():
		var btn: Button = _node_buttons[node_id]
		var nd: Dictionary = graph.nodes[node_id]
		var disc: bool = bool(nd["discovered"])
		var state: String = str(nd["state"])
		btn.text = "%s%s\n[%s]" % ["> " if node_id == selected_node_id else "", node_id if disc else "???", state]
		btn.modulate = Color(0.35, 1.0, 0.72) if bool(nd["unlocked"]) else (Color(0.95, 0.72, 0.30) if disc else Color(0.45, 0.48, 0.55))


func _refresh_status() -> void:
	if _status_label == null:
		return
	var snap: Dictionary = PlatformSim.get_dashboard_snapshot()
	var glitch: String = " [NOISE]" if HeatManager.get_paranoia_band() == &"spiraling" else ""
	_status_label.text = "UPTIME: %d%% | TRACE: %.0f | MASK: %.0fs | FIAT: %.0f | HOT: %.0f%s | HEAT: T%d (%.0f) | PARANOIA: %.0f%s" % [
		int(float(snap["uptime_pct"]) * 100.0),
		graph.local_trace,
		graph.mask_time_left,
		LedgerService.fiat_balance,
		LedgerService.hot_balance,
		" [FRZ]" if LedgerService.hot_frozen else "",
		HeatManager.current_tier,
		HeatManager.heat_score,
		HeatManager.paranoia,
		glitch,
	]


func _append_log(line: String) -> void:
	if _log_box != null:
		_log_box.append_text(line + "\n")


class _GraphCanvas extends Control:
	var _g: SubnetGraph

	func _init(subnet: SubnetGraph) -> void:
		_g = subnet

	func _draw() -> void:
		draw_rect(Rect2(Vector2.ZERO, size), Color(0.05, 0.08, 0.11, 0.95), true)
		for edge: Array in _g.links:
			var a: String = str(edge[0])
			var b: String = str(edge[1])
			var pa: Vector2 = Vector2(_g.nodes[a]["pos"])
			var pb: Vector2 = Vector2(_g.nodes[b]["pos"])
			var active: bool = _g.active_route.has(a) and _g.active_route.has(b)
			var col: Color = Color(0.25, 0.95, 0.72, 0.95) if active else Color(0.28, 0.40, 0.50, 0.65)
			draw_line(pa, pb, col, 3.0 if active else 2.0)
