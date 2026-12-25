class_name OSTerminalUI
extends Control
## Diegetic 1024x640 Nightjar OS UI — styled dark noir tactical console (StyleBoxFlat).
## Clickable 6-node graph, all 9 fictional CLI verbs, PlatformSim dashboard, and CCTV bezel.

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
var _uptime_bar: ProgressBar = null
var _trace_bar: ProgressBar = null
var _metrics_label: Label = null
var _graph_canvas: _GraphCanvas = null
var _cctv_rect: TextureRect = null
var _cctv_badge: Label = null
var _node_buttons: Dictionary = {}
var _policy_btn: OptionButton = null


func _ready() -> void:
	custom_minimum_size = Vector2(1024, 640)
	set_anchors_preset(Control.PRESET_FULL_RECT)
	_build_layout()
	graph.graph_changed.connect(_refresh_graph_visuals)
	EventBus.ledger_updated.connect(func(_f: float, _h: float, _fr: bool) -> void: _refresh_status())
	EventBus.heat_tier_changed.connect(func(_o: int, _n: int) -> void: _refresh_status())
	_append_log("[color=#38e8d6]NIGHTJAR // NODE-OPS v0.1[/color]  [color=#7892a2]Ready. Click a node or enter a verb.[/color]")
	_append_log("[color=#7892a2]VERBS:[/color] " + ", ".join(commands.get_command_names()))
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
	_append_log("[color=#38e8d6]> %s[/color]" % raw_line)
	if bool(res.get("ok", false)):
		_append_log("  [color=#d8f3ec]%s[/color]" % str(res.get("log", "")))
	else:
		_append_log("  [color=#f24b58]! %s[/color]" % str(res.get("log", "")))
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
	var frame: PanelContainer = PanelContainer.new()
	frame.set_anchors_preset(Control.PRESET_FULL_RECT)
	frame.add_theme_stylebox_override("panel", NoirTheme.make_panel(NoirTheme.BG_OBSIDIAN, NoirTheme.ACCENT_CYAN * Color(1, 1, 1, 0.55), 8, 2, 12, 10))
	add_child(frame)

	var root_vbox: VBoxContainer = VBoxContainer.new()
	root_vbox.add_theme_constant_override("separation", 8)
	frame.add_child(root_vbox)

	# Sleek top OS bar
	var header: PanelContainer = PanelContainer.new()
	header.add_theme_stylebox_override("panel", NoirTheme.make_panel(Color(0.04, 0.06, 0.09, 0.96), NoirTheme.BORDER_DIM, 4, 1, 12, 6))
	root_vbox.add_child(header)

	var hrow: HBoxContainer = HBoxContainer.new()
	hrow.add_theme_constant_override("separation", 14)
	header.add_child(hrow)

	var brand: Label = Label.new()
	brand.text = "●  NIGHTJAR // NODE-OPS"
	brand.add_theme_color_override("font_color", NoirTheme.ACCENT_CYAN)
	brand.add_theme_font_size_override("font_size", 15)
	hrow.add_child(brand)

	var spacer: Control = Control.new()
	spacer.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	hrow.add_child(spacer)

	_metrics_label = Label.new()
	_metrics_label.add_theme_color_override("font_color", NoirTheme.TEXT_PRIMARY)
	_metrics_label.add_theme_font_size_override("font_size", 13)
	hrow.add_child(_metrics_label)

	# Middle split: graph + platform/CCTV sidecar
	var mid_hbox: HBoxContainer = HBoxContainer.new()
	mid_hbox.size_flags_vertical = Control.SIZE_EXPAND_FILL
	mid_hbox.add_theme_constant_override("separation", 10)
	root_vbox.add_child(mid_hbox)

	var graph_panel: PanelContainer = PanelContainer.new()
	graph_panel.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	graph_panel.add_theme_stylebox_override("panel", NoirTheme.make_panel(Color(0.03, 0.045, 0.068, 0.98), NoirTheme.BORDER_DIM, 6, 1, 6, 6))
	mid_hbox.add_child(graph_panel)

	_graph_canvas = _GraphCanvas.new(graph, self)
	_graph_canvas.custom_minimum_size = Vector2(650, 340)
	_graph_canvas.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_graph_canvas.size_flags_vertical = Control.SIZE_EXPAND_FILL
	graph_panel.add_child(_graph_canvas)

	for node_id: String in graph.nodes.keys():
		var nd: Dictionary = graph.nodes[node_id]
		var btn: Button = Button.new()
		btn.position = Vector2(nd["pos"]) - Vector2(58, 25)
		btn.size = Vector2(116, 50)
		btn.add_theme_font_size_override("font_size", 12)
		NoirTheme.style_button(btn, NoirTheme.ACCENT_CYAN)
		btn.pressed.connect(_on_node_clicked.bind(node_id))
		_graph_canvas.add_child(btn)
		_node_buttons[node_id] = btn

	# Right sidecar panel
	var side_panel: PanelContainer = PanelContainer.new()
	side_panel.custom_minimum_size = Vector2(316, 0)
	side_panel.add_theme_stylebox_override("panel", NoirTheme.make_panel(NoirTheme.BG_PANEL, NoirTheme.BORDER_DIM, 6, 1, 10, 10))
	mid_hbox.add_child(side_panel)

	var side_vbox: VBoxContainer = VBoxContainer.new()
	side_vbox.add_theme_constant_override("separation", 7)
	side_panel.add_child(side_vbox)

	# Uptime & Trace bars
	var up_lbl: Label = Label.new()
	up_lbl.text = "CLUSTER UPTIME"
	up_lbl.add_theme_font_size_override("font_size", 11)
	up_lbl.add_theme_color_override("font_color", NoirTheme.TEXT_MUTED)
	side_vbox.add_child(up_lbl)

	_uptime_bar = ProgressBar.new()
	_uptime_bar.custom_minimum_size = Vector2(0, 10)
	NoirTheme.style_progress_bar(_uptime_bar, NoirTheme.ACCENT_GREEN)
	side_vbox.add_child(_uptime_bar)

	var tr_lbl: Label = Label.new()
	tr_lbl.text = "LOCAL TRACE EXPOSURE"
	tr_lbl.add_theme_font_size_override("font_size", 11)
	tr_lbl.add_theme_color_override("font_color", NoirTheme.TEXT_MUTED)
	side_vbox.add_child(tr_lbl)

	_trace_bar = ProgressBar.new()
	_trace_bar.custom_minimum_size = Vector2(0, 10)
	NoirTheme.style_progress_bar(_trace_bar, NoirTheme.ACCENT_RED)
	side_vbox.add_child(_trace_bar)

	var pol_lbl: Label = Label.new()
	pol_lbl.text = "CHANNEL POLICY"
	pol_lbl.add_theme_font_size_override("font_size", 11)
	pol_lbl.add_theme_color_override("font_color", NoirTheme.TEXT_MUTED)
	side_vbox.add_child(pol_lbl)

	_policy_btn = OptionButton.new()
	_policy_btn.add_item("Conservative  (1.0x | Low Heat)", PlatformSim.PolicyTier.CONSERVATIVE)
	_policy_btn.add_item("Permissive    (1.8x | Med Heat)", PlatformSim.PolicyTier.PERMISSIVE)
	_policy_btn.add_item("Syndicate     (3.0x | Severe)", PlatformSim.PolicyTier.SYNDICATE_COERCED)
	_policy_btn.add_item("Whistleblower (0.4x | -Heat)", PlatformSim.PolicyTier.WHISTLEBLOWER_SABOTAGE)
	NoirTheme.style_button(_policy_btn, NoirTheme.ACCENT_AMBER)
	_policy_btn.item_selected.connect(func(idx: int) -> void:
		PlatformSim.set_policy(&"default_salon", idx as PlatformSim.PolicyTier)
		_append_log("[color=#f8b83d]Policy switched -> %s[/color]" % _policy_btn.get_item_text(idx))
		_refresh_status()
	)
	side_vbox.add_child(_policy_btn)

	var route_btn: Button = Button.new()
	route_btn.text = "ROUTE 200 HOT  ->  FIAT  (-10%)"
	NoirTheme.style_button(route_btn, NoirTheme.ACCENT_GREEN)
	route_btn.pressed.connect(func() -> void:
		var err: Error = LedgerService.queue_shell_route(200.0, &"dockside_import", 0.10, 60.0)
		if err == OK:
			_append_log("[color=#42eb8f]Shell-route queued: 200 Hot -> Dockside Import.[/color]")
		else:
			_append_log("[color=#f24b58]! Shell-route denied (frozen or low Hot balance).[/color]")
		_refresh_status()
	)
	side_vbox.add_child(route_btn)

	var cctv_row: HBoxContainer = HBoxContainer.new()
	side_vbox.add_child(cctv_row)
	var cctv_lbl: Label = Label.new()
	cctv_lbl.text = "CAM-01 // SALTLINE"
	cctv_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	cctv_lbl.add_theme_font_size_override("font_size", 11)
	cctv_lbl.add_theme_color_override("font_color", NoirTheme.TEXT_MUTED)
	cctv_row.add_child(cctv_lbl)

	_cctv_badge = Label.new()
	_cctv_badge.text = "LOCKED"
	_cctv_badge.add_theme_font_size_override("font_size", 11)
	_cctv_badge.add_theme_color_override("font_color", NoirTheme.ACCENT_AMBER)
	cctv_row.add_child(_cctv_badge)

	var cctv_frame: PanelContainer = PanelContainer.new()
	cctv_frame.add_theme_stylebox_override("panel", NoirTheme.make_panel(Color.BLACK, NoirTheme.BORDER_DIM, 4, 1, 2, 2))
	side_vbox.add_child(cctv_frame)

	_cctv_rect = TextureRect.new()
	_cctv_rect.custom_minimum_size = Vector2(288, 152)
	_cctv_rect.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	_cctv_rect.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	if cctv_texture != null:
		_cctv_rect.texture = cctv_texture
	cctv_frame.add_child(_cctv_rect)

	# Quick-verb action strip
	var quick_grid: GridContainer = GridContainer.new()
	quick_grid.columns = 5
	quick_grid.add_theme_constant_override("h_separation", 6)
	quick_grid.add_theme_constant_override("v_separation", 5)
	root_vbox.add_child(quick_grid)

	var presets: Array[Array] = [
		["SCAN", "scan", NoirTheme.ACCENT_CYAN],
		["PING", "ping", NoirTheme.ACCENT_CYAN],
		["ROUTE", "route", NoirTheme.ACCENT_GREEN],
		["MASK", "mask", NoirTheme.ACCENT_AMBER],
		["HIJACK", "hijack cam_hub", NoirTheme.ACCENT_AMBER],
		["TRIP DOOR", "trip door_lock", NoirTheme.ACCENT_RED],
		["TRIP PWR", "trip power_bus", NoirTheme.ACCENT_RED],
		["PULL", "pull data_vault", NoirTheme.ACCENT_GREEN],
		["SCRUB", "scrub", NoirTheme.ACCENT_CYAN],
		["EXIT [TAB]", "abort", NoirTheme.ACCENT_RED],
	]
	for p: Array in presets:
		var qb: Button = Button.new()
		qb.text = str(p[0])
		qb.add_theme_font_size_override("font_size", 11)
		NoirTheme.style_button(qb, p[2] as Color)
		qb.pressed.connect(_on_quick_verb.bind(str(p[1])))
		quick_grid.add_child(qb)

	# Styled console log + CLI input
	var log_frame: PanelContainer = PanelContainer.new()
	log_frame.add_theme_stylebox_override("panel", NoirTheme.make_panel(NoirTheme.BG_INPUT, NoirTheme.BORDER_DIM, 4, 1, 10, 6))
	root_vbox.add_child(log_frame)

	_log_box = RichTextLabel.new()
	_log_box.bbcode_enabled = true
	_log_box.custom_minimum_size = Vector2(0, 102)
	_log_box.scroll_following = true
	_log_box.add_theme_font_size_override("normal_font_size", 12)
	log_frame.add_child(_log_box)

	var cli_row: HBoxContainer = HBoxContainer.new()
	cli_row.add_theme_constant_override("separation", 6)
	root_vbox.add_child(cli_row)

	var prompt_lbl: Label = Label.new()
	prompt_lbl.text = "nightjar>"
	prompt_lbl.add_theme_color_override("font_color", NoirTheme.ACCENT_CYAN)
	cli_row.add_child(prompt_lbl)

	_cli_input = LineEdit.new()
	_cli_input.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_cli_input.placeholder_text = "scan | ping <node> | route <src> <dst> | mask | hijack | trip | pull | scrub | abort"
	NoirTheme.style_input(_cli_input)
	_cli_input.text_submitted.connect(_on_cli_submitted)
	_cli_input.gui_input.connect(_on_cli_key)
	cli_row.add_child(_cli_input)


func _on_node_clicked(node_id: String) -> void:
	selected_node_id = node_id
	_append_log("[color=#7892a2]Focused node:[/color] [color=#38e8d6]%s[/color]" % node_id)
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
		var state: String = str(nd["state"]).to_upper()
		var sel: bool = node_id == selected_node_id
		btn.text = "%s%s\n%s" % ["▸ " if sel else "", node_id.to_upper() if disc else "UNKNOWN", state]
		var accent: Color = NoirTheme.ACCENT_GREEN if bool(nd["unlocked"]) else (NoirTheme.ACCENT_AMBER if disc else NoirTheme.BORDER_DIM)
		if sel:
			accent = NoirTheme.ACCENT_CYAN
		NoirTheme.style_button(btn, accent, Color(0.06, 0.09, 0.13, 0.96))


func _refresh_status() -> void:
	if _metrics_label == null:
		return
	var snap: Dictionary = PlatformSim.get_dashboard_snapshot()
	var up_pct: float = float(snap["uptime_pct"]) * 100.0
	if _uptime_bar != null:
		_uptime_bar.value = up_pct
	if _trace_bar != null:
		_trace_bar.value = graph.local_trace
	if _cctv_badge != null:
		_cctv_badge.text = "HIJACKED ●" if cctv_active else "LOCKED"
		_cctv_badge.add_theme_color_override("font_color", NoirTheme.ACCENT_CYAN if cctv_active else NoirTheme.ACCENT_AMBER)
	var glitch: String = "  [SIGNAL NOISE]" if HeatManager.get_paranoia_band() == &"spiraling" else ""
	_metrics_label.text = "FIAT %.0f  |  HOT %.0f%s  |  HEAT T%d  |  MASK %.0fs%s" % [
		LedgerService.fiat_balance,
		LedgerService.hot_balance,
		" [FRZ]" if LedgerService.hot_frozen else "",
		HeatManager.current_tier,
		graph.mask_time_left,
		glitch,
	]


func _append_log(line: String) -> void:
	if _log_box != null:
		_log_box.append_text(line + "\n")


class _GraphCanvas extends Control:
	var _g: SubnetGraph
	var _ui: OSTerminalUI

	func _init(subnet: SubnetGraph, owner_ui: OSTerminalUI) -> void:
		_g = subnet
		_ui = owner_ui

	func _draw() -> void:
		# Subtle tactical grid
		var step: float = 36.0
		var grid_col: Color = Color(0.14, 0.24, 0.30, 0.18)
		var x: float = 0.0
		while x < size.x:
			draw_line(Vector2(x, 0.0), Vector2(x, size.y), grid_col, 1.0)
			x += step
		var y: float = 0.0
		while y < size.y:
			draw_line(Vector2(0.0, y), Vector2(size.x, y), grid_col, 1.0)
			y += step

		for edge: Array in _g.links:
			var a: String = str(edge[0])
			var b: String = str(edge[1])
			var pa: Vector2 = Vector2(_g.nodes[a]["pos"])
			var pb: Vector2 = Vector2(_g.nodes[b]["pos"])
			var active: bool = _g.active_route.has(a) and _g.active_route.has(b)
			if active:
				draw_line(pa, pb, Color(0.22, 0.92, 0.84, 0.25), 8.0)
				draw_line(pa, pb, NoirTheme.ACCENT_CYAN, 2.5)
			else:
				draw_line(pa, pb, Color(0.24, 0.36, 0.46, 0.65), 1.5)

		if _ui.selected_node_id != "" and _g.nodes.has(_ui.selected_node_id):
			var sp: Vector2 = Vector2(_g.nodes[_ui.selected_node_id]["pos"])
			draw_arc(sp, 66.0, 0.0, TAU, 32, Color(0.22, 0.92, 0.84, 0.28), 1.5)
