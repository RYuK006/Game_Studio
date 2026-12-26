extends Node3D
## Phase 1 playable greybox with styled noir HUD, reliable vehicle entry prompt,
## diegetic SubViewport Nightjar OS (9 verbs) + CCTV, T1/T2 AI, and Capture arc.

var _player: PlayerController = null
var _vehicle: VehicleRig3D = null
var _os_viewport: SubViewport = null
var _os_ui: OSTerminalUI = null
var _os_overlay: Control = null
var _os_overlay_rect: TextureRect = null
var _cctv_viewport: SubViewport = null
var _capture_ui: CaptureArcController = null
var _world_refs: Dictionary = {}

var _hp_bar: ProgressBar = null
var _paranoia_bar: ProgressBar = null
var _mode_badge: Label = null
var _ledger_label: Label = null
var _heat_pips: Array[ColorRect] = []
var _reticle: ColorRect = null
var _prompt_panel: PanelContainer = null
var _prompt_label: Label = null
var _toast_panel: PanelContainer = null
var _toast_label: Label = null
var _objective_label: Label = null
var _crowd: AmbientCrowdManager = null
var _traffic: TrafficManager = null
var _campaign: CampaignTracker = CampaignTracker.new()
var _beacon: ObjectiveBeacon = null
var _day_night: DayNightCycle = null
var _factions: FactionTracker = FactionTracker.new()
var _dialogue_ui: DialoguePanelUI = null
var _prison_escape: PrisonEscapeController = null
var _dossier_ui: FactionDossierOverlay = null
var _ambience: ProceduralNoirAudio = null
var _berth14_node: Node3D = null
var _spawned_tiers: Dictionary = {}
var _minimap: NoirMinimap = null
var _title_ui: AgeGateTitleUI = null
var _pause_ui: PauseSettingsUI = null

var _in_vehicle: bool = false
var _near_vehicle: bool = false
var _jammer_active: bool = false
var _toast_timer: float = 0.0
var _prop_prompt: String = ""
var _responders: Array[HeatResponderAI] = []

const VEHICLE_ENTER_RADIUS: float = 5.5


func _ready() -> void:
	_setup_subviewports()
	_world_refs = Phase1GreyboxBuilder.build_world(self, _on_world_prop_triggered, _os_viewport.get_texture())
	_spawn_player_and_vehicle()
	_spawn_ai_responders()
	_crowd = AmbientCrowdManager.new()
	_crowd.name = "AmbientCrowd"
	add_child(_crowd)
	_crowd.setup(_player)
	_traffic = TrafficManager.new()
	_traffic.name = "TrafficLoop"
	add_child(_traffic)
	_traffic.setup(_player, _vehicle)
	_prison_escape = PrisonEscapeController.new()
	_prison_escape.name = "HoldingCell"
	add_child(_prison_escape)
	_prison_escape.build(_on_world_prop_triggered)
	_prison_escape.escaped_to_street.connect(func() -> void:
		_show_toast("ESCAPED HOLDING WING  ->  Heat Tier 4 active!")
	)
	_ambience = ProceduralNoirAudio.new()
	_ambience.name = "ProceduralNoirAudio"
	add_child(_ambience)
	_berth14_node = Berth14WardBuilder.build_ward(self, _on_world_prop_triggered)
	GlassBasinAndUndergridBuilder.build_wards(self, _on_world_prop_triggered)
	CivicAndBreakwaterBuilder.build_wards(self, _on_world_prop_triggered)
	_beacon = ObjectiveBeacon.new()
	_beacon.name = "ObjectiveBeacon"
	add_child(_beacon)
	_beacon.set_target(_campaign.get_target_position(), true)
	_day_night = DayNightCycle.new()
	_day_night.name = "DayNightCycle"
	add_child(_day_night)
	if _world_refs.has("sun") and _world_refs.has("env"):
		_day_night.bind(_world_refs["sun"], _world_refs["env"])
	_build_hud_and_overlays()
	_connect_events()
	_print_boot_banner()
	if DisplayServer.get_name() != "headless":
		Input.mouse_mode = Input.MOUSE_MODE_VISIBLE


func _print_boot_banner() -> void:
	var ver: Dictionary = Engine.get_version_info()
	var physics_engine: String = str(ProjectSettings.get_setting("physics/3d/physics_engine", "unknown"))
	var renderer: String = str(ProjectSettings.get_setting("rendering/renderer/rendering_method", "unknown"))
	var vram_mb: float = StreamingManager.get_vram_estimate_mb()
	print("[Vespera Port] Boot OK | Godot %s | Physics: %s | Renderer: %s | VRAM: %.1f MB" % [
		str(ver.get("string", "?")),
		physics_engine,
		renderer,
		vram_mb,
	])


func _setup_subviewports() -> void:
	_os_viewport = SubViewport.new()
	_os_viewport.name = "OSViewport"
	_os_viewport.size = Vector2i(1024, 640)
	_os_viewport.render_target_update_mode = SubViewport.UPDATE_WHEN_VISIBLE
	add_child(_os_viewport)

	_os_ui = OSTerminalUI.new()
	_os_ui.abort_requested.connect(_close_os_focus)
	_os_ui.cctv_hijack_changed.connect(_on_cctv_hijack_changed)
	_os_ui.node_tripped.connect(_on_node_tripped)
	_os_viewport.add_child(_os_ui)

	_cctv_viewport = SubViewport.new()
	_cctv_viewport.name = "CCTVViewport"
	_cctv_viewport.size = Vector2i(512, 288)
	_cctv_viewport.render_target_update_mode = SubViewport.UPDATE_WHEN_VISIBLE
	add_child(_cctv_viewport)

	var cctv_cam: Camera3D = Camera3D.new()
	cctv_cam.name = "CCTVCam"
	cctv_cam.position = Vector3(-11.0, 6.2, -9.0)
	cctv_cam.look_at_from_position(cctv_cam.position, Vector3(2.0, 1.0, 6.0), Vector3.UP)
	cctv_cam.fov = 60.0
	_cctv_viewport.add_child(cctv_cam)
	_os_ui.set_cctv_texture(_cctv_viewport.get_texture())


func _spawn_player_and_vehicle() -> void:
	_player = PlayerController.new()
	_player.name = "Player"
	_player.position = Vector3(0.0, 0.2, -14.5)
	_player.prompt_changed.connect(func(txt: String) -> void:
		_prop_prompt = txt
	)
	_player.player_downed.connect(func() -> void:
		EventBus.arrest_triggered.emit({"reason": "incapacitated_in_firefight"})
	)
	_player.enter_vehicle_requested.connect(_toggle_vehicle_entry)
	_player.os_toggle_requested.connect(_toggle_os_focus)
	_player.shot_fired.connect(_spawn_tracer_fx)
	add_child(_player)

	_vehicle = VehicleRig3D.new()
	_vehicle.name = "HeroCoupe"
	_vehicle.position = Vector3(0.0, 0.72, 10.5)
	add_child(_vehicle)


func _spawn_ai_responders() -> void:
	var pd: HeatResponderAI = HeatResponderAI.new()
	pd.name = "LocalPD_01"
	pd.tier = 1
	pd.position = Vector3(-10.0, 0.2, 16.0)
	pd.target_player = _player
	pd.patrol_points = PackedVector3Array([Vector3(-12.0, 0.2, 16.0), Vector3(12.0, 0.2, 16.0)])
	add_child(pd)
	_responders.append(pd)

	var cyber: HeatResponderAI = HeatResponderAI.new()
	cyber.name = "CyberTF_01"
	cyber.tier = 2
	cyber.position = Vector3(19.0, 0.2, -2.0)
	cyber.target_player = _player
	cyber.patrol_points = PackedVector3Array([Vector3(19.0, 0.2, -2.0), Vector3(19.0, 0.2, 12.0)])
	add_child(cyber)
	_responders.append(cyber)


func _build_hud_and_overlays() -> void:
	var canvas: CanvasLayer = CanvasLayer.new()
	canvas.name = "HUD"
	add_child(canvas)

	# Minimal center reticle
	_reticle = ColorRect.new()
	_reticle.size = Vector2(4, 4)
	_reticle.color = Color(0.92, 0.98, 1.0, 0.85)
	_reticle.set_anchors_preset(Control.PRESET_CENTER)
	_reticle.position = Vector2(-2, -2)
	_reticle.mouse_filter = Control.MOUSE_FILTER_IGNORE
	canvas.add_child(_reticle)

	# TOP-RIGHT: Heat pips + compact Ledger card
	var tr_panel: PanelContainer = PanelContainer.new()
	tr_panel.set_anchors_preset(Control.PRESET_TOP_RIGHT)
	tr_panel.position = Vector2(-290, 18)
	tr_panel.custom_minimum_size = Vector2(270, 0)
	tr_panel.add_theme_stylebox_override("panel", NoirTheme.make_panel(NoirTheme.BG_OBSIDIAN, NoirTheme.BORDER_DIM, 6, 1, 14, 10))
	tr_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	canvas.add_child(tr_panel)

	var tr_vbox: VBoxContainer = VBoxContainer.new()
	tr_vbox.add_theme_constant_override("separation", 6)
	tr_panel.add_child(tr_vbox)

	var heat_row: HBoxContainer = HBoxContainer.new()
	heat_row.add_theme_constant_override("separation", 6)
	tr_vbox.add_child(heat_row)

	var heat_lbl: Label = Label.new()
	heat_lbl.text = "HEAT"
	heat_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	heat_lbl.add_theme_font_size_override("font_size", 11)
	heat_lbl.add_theme_color_override("font_color", NoirTheme.TEXT_MUTED)
	heat_row.add_child(heat_lbl)

	_heat_pips.clear()
	for _i: int in range(5):
		var pip: ColorRect = ColorRect.new()
		pip.custom_minimum_size = Vector2(22, 8)
		pip.color = Color(0.14, 0.18, 0.24, 0.9)
		heat_row.add_child(pip)
		_heat_pips.append(pip)

	_ledger_label = Label.new()
	_ledger_label.add_theme_font_size_override("font_size", 13)
	_ledger_label.add_theme_color_override("font_color", NoirTheme.TEXT_PRIMARY)
	tr_vbox.add_child(_ledger_label)

	# BOTTOM-LEFT: Vitals / Paranoia / Mode badge
	var bl_panel: PanelContainer = PanelContainer.new()
	bl_panel.set_anchors_preset(Control.PRESET_BOTTOM_LEFT)
	bl_panel.position = Vector2(20, -104)
	bl_panel.custom_minimum_size = Vector2(256, 0)
	bl_panel.add_theme_stylebox_override("panel", NoirTheme.make_panel(NoirTheme.BG_OBSIDIAN, NoirTheme.BORDER_DIM, 6, 1, 14, 10))
	bl_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	canvas.add_child(bl_panel)

	var bl_vbox: VBoxContainer = VBoxContainer.new()
	bl_vbox.add_theme_constant_override("separation", 6)
	bl_panel.add_child(bl_vbox)

	var mode_row: HBoxContainer = HBoxContainer.new()
	bl_vbox.add_child(mode_row)
	var vit_lbl: Label = Label.new()
	vit_lbl.text = "VITALS"
	vit_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	vit_lbl.add_theme_font_size_override("font_size", 11)
	vit_lbl.add_theme_color_override("font_color", NoirTheme.TEXT_MUTED)
	mode_row.add_child(vit_lbl)

	_mode_badge = Label.new()
	_mode_badge.text = "FOOT · STAND"
	_mode_badge.add_theme_font_size_override("font_size", 11)
	_mode_badge.add_theme_color_override("font_color", NoirTheme.ACCENT_CYAN)
	mode_row.add_child(_mode_badge)

	_hp_bar = ProgressBar.new()
	_hp_bar.custom_minimum_size = Vector2(0, 10)
	NoirTheme.style_progress_bar(_hp_bar, NoirTheme.ACCENT_GREEN)
	bl_vbox.add_child(_hp_bar)

	var p_lbl: Label = Label.new()
	p_lbl.text = "PARANOIA"
	p_lbl.add_theme_font_size_override("font_size", 10)
	p_lbl.add_theme_color_override("font_color", NoirTheme.TEXT_MUTED)
	bl_vbox.add_child(p_lbl)

	_paranoia_bar = ProgressBar.new()
	_paranoia_bar.custom_minimum_size = Vector2(0, 6)
	NoirTheme.style_progress_bar(_paranoia_bar, NoirTheme.ACCENT_AMBER)
	bl_vbox.add_child(_paranoia_bar)

	# BOTTOM-RIGHT: Compact keycap strip
	var br_panel: PanelContainer = PanelContainer.new()
	br_panel.set_anchors_preset(Control.PRESET_BOTTOM_RIGHT)
	br_panel.position = Vector2(-430, -50)
	br_panel.add_theme_stylebox_override("panel", NoirTheme.make_panel(Color(0.025, 0.035, 0.052, 0.78), NoirTheme.BORDER_DIM, 4, 1, 10, 6))
	br_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	canvas.add_child(br_panel)

	var keys_lbl: Label = Label.new()
	keys_lbl.text = "WASD Move · Q Cover · E Use · F Car · TAB OS · M Dossier · ESC Cursor"
	keys_lbl.add_theme_font_size_override("font_size", 11)
	keys_lbl.add_theme_color_override("font_color", NoirTheme.TEXT_MUTED)
	br_panel.add_child(keys_lbl)

	# BOTTOM-CENTER: Context interact pill ([E] prop or [F] Enter Coupe)
	_prompt_panel = PanelContainer.new()
	_prompt_panel.visible = false
	_prompt_panel.set_anchors_preset(Control.PRESET_CENTER_BOTTOM)
	_prompt_panel.position = Vector2(-150, -96)
	_prompt_panel.custom_minimum_size = Vector2(300, 0)
	_prompt_panel.add_theme_stylebox_override("panel", NoirTheme.make_panel(NoirTheme.BG_OBSIDIAN, NoirTheme.ACCENT_CYAN, 20, 1, 16, 7))
	_prompt_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	canvas.add_child(_prompt_panel)

	_prompt_label = Label.new()
	_prompt_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_prompt_label.add_theme_font_size_override("font_size", 13)
	_prompt_label.add_theme_color_override("font_color", NoirTheme.ACCENT_CYAN)
	_prompt_panel.add_child(_prompt_label)

	# TOP-LEFT: Prologue objective pill + Event toast pill underneath
	var obj_panel: PanelContainer = PanelContainer.new()
	obj_panel.position = Vector2(20, 18)
	obj_panel.add_theme_stylebox_override("panel", NoirTheme.make_panel(NoirTheme.BG_OBSIDIAN, NoirTheme.ACCENT_CYAN * Color(1, 1, 1, 0.7), 5, 1, 14, 8))
	obj_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	canvas.add_child(obj_panel)

	_objective_label = Label.new()
	_objective_label.text = _campaign.get_current_title()
	_objective_label.add_theme_font_size_override("font_size", 12)
	_objective_label.add_theme_color_override("font_color", NoirTheme.ACCENT_CYAN)
	obj_panel.add_child(_objective_label)

	_toast_panel = PanelContainer.new()
	_toast_panel.visible = false
	_toast_panel.position = Vector2(20, 62)
	_toast_panel.add_theme_stylebox_override("panel", NoirTheme.make_panel(NoirTheme.BG_OBSIDIAN, NoirTheme.ACCENT_AMBER, 5, 1, 14, 8))
	_toast_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	canvas.add_child(_toast_panel)

	# 2D 6-ward radar minimap (bottom-left above vitals)
	_minimap = NoirMinimap.new()
	_minimap.set_anchors_preset(Control.PRESET_BOTTOM_LEFT)
	_minimap.position = Vector2(20, -288)
	canvas.add_child(_minimap)

	_toast_label = Label.new()
	_toast_label.add_theme_font_size_override("font_size", 12)
	_toast_label.add_theme_color_override("font_color", NoirTheme.ACCENT_AMBER)
	_toast_panel.add_child(_toast_label)

	# Centered Nightjar OS focus overlay
	_os_overlay = Control.new()
	_os_overlay.visible = false
	_os_overlay.set_anchors_preset(Control.PRESET_FULL_RECT)
	canvas.add_child(_os_overlay)

	var dim: ColorRect = ColorRect.new()
	dim.color = Color(0.01, 0.016, 0.026, 0.80)
	dim.set_anchors_preset(Control.PRESET_FULL_RECT)
	_os_overlay.add_child(dim)

	var os_center: CenterContainer = CenterContainer.new()
	os_center.set_anchors_preset(Control.PRESET_FULL_RECT)
	_os_overlay.add_child(os_center)

	_os_overlay_rect = TextureRect.new()
	_os_overlay_rect.custom_minimum_size = Vector2(1024, 640)
	_os_overlay_rect.texture = _os_viewport.get_texture()
	_os_overlay_rect.gui_input.connect(func(ev: InputEvent) -> void:
		_os_viewport.push_input(ev)
	)
	os_center.add_child(_os_overlay_rect)

	_capture_ui = CaptureArcController.new()
	_capture_ui.resolution_complete.connect(func(outcome: StringName) -> void:
		if outcome == &"hold_out" and _prison_escape != null:
			_prison_escape.begin_escape(_player)
			_show_toast("HOLDING CELL  ->  Short the breaker [E], then exit")
		else:
			_player.restore_health()
			_player.global_position = Vector3(0.0, 0.25, -14.5)
			_show_toast("Capture resolved -> %s" % String(outcome))
		if DisplayServer.get_name() != "headless":
			Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
	)
	canvas.add_child(_capture_ui)

	_dialogue_ui = DialoguePanelUI.new()
	_dialogue_ui.choice_selected.connect(_on_dialogue_choice)
	_dialogue_ui.dialogue_closed.connect(func() -> void:
		if GameState.mode == GameState.GameMode.DIALOGUE:
			GameState.transition_mode(GameState.GameMode.FREE_ROAM)
		if DisplayServer.get_name() != "headless":
			Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
	)
	canvas.add_child(_dialogue_ui)

	_dossier_ui = FactionDossierOverlay.new()
	_dossier_ui.setup(_factions)
	_dossier_ui.close_requested.connect(func() -> void:
		if DisplayServer.get_name() != "headless":
			Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
	)
	_dossier_ui.toast_requested.connect(_show_toast)
	_dossier_ui.finale_requested.connect(_open_finale_ending)
	_dossier_ui.fast_travel_requested.connect(_fast_travel_to_ward)
	canvas.add_child(_dossier_ui)

	_pause_ui = PauseSettingsUI.new()
	_pause_ui.resume_requested.connect(func() -> void:
		if DisplayServer.get_name() != "headless":
			Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
	)
	_pause_ui.rain_toggled.connect(func(enabled: bool) -> void:
		var rain: Node = get_node_or_null("CoastalRain")
		if rain is GPUParticles3D:
			(rain as GPUParticles3D).emitting = enabled
	)
	_pause_ui.toast_requested.connect(_show_toast)
	canvas.add_child(_pause_ui)

	_title_ui = AgeGateTitleUI.new()
	_title_ui.game_started.connect(func(load_save: bool) -> void:
		if load_save:
			var err: Error = SaveSystem.load_slot(1)
			_show_toast("Loaded Slot 1" if err == OK else "No save found — started fresh")
		if DisplayServer.get_name() != "headless":
			Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
	)
	canvas.add_child(_title_ui)


func _connect_events() -> void:
	EventBus.heat_tier_changed.connect(func(old_t: int, new_t: int) -> void:
		_show_toast("HEAT ESCALATED  T%d -> T%d" % [old_t, new_t])
		if new_t >= 3 and not _spawned_tiers.has(new_t):
			_spawned_tiers[new_t] = true
			var sq: HeatResponderAI = HeatResponderAI.new()
			sq.name = "Tier%d_Responder" % new_t
			sq.tier = new_t
			sq.max_hp = 80.0 + float(new_t - 1) * 20.0
			sq.position = _player.global_position + Vector3(18.0, 0.2, 12.0)
			sq.target_player = _player
			sq.assign_squad_order({"mode": "chase", "target": _player, "alert": true})
			add_child(sq)
			_responders.append(sq)
	)
	EventBus.platform_alert.connect(func(node_id: StringName, kind: StringName) -> void:
		_show_toast("ALERT  %s (%s)" % [String(node_id), String(kind)])
		_refresh_rack_lights()
	)
	_campaign.beat_changed.connect(func(_idx: int, title: String, t_pos: Vector3, done: bool) -> void:
		if _objective_label != null:
			_objective_label.text = title
		if _beacon != null:
			_beacon.set_target(t_pos, not done)
	)
	_campaign.campaign_completed.connect(func() -> void:
		_show_toast("CAMPAIGN COMPLETE (+2500 Fiat) — Free Roam & Ending Replay Unlocked!")
	)
	_os_ui.graph.graph_changed.connect(func() -> void:
		if bool(_os_ui.graph.nodes["relay_01"]["unlocked"]):
			_campaign.notify_event(&"os_route")
	)


func _process(delta: float) -> void:
	if _toast_timer > 0.0:
		_toast_timer = maxf(0.0, _toast_timer - delta)
		if _toast_timer <= 0.0 and _toast_panel != null:
			_toast_panel.visible = false

	if _player == null or _vehicle == null:
		return

	_near_vehicle = (not _in_vehicle) and (_player.global_position.distance_to(_vehicle.global_position) <= VEHICLE_ENTER_RADIUS)

	# Context prompt priority: vehicle prompt if near car, else world prop prompt
	var prompt_txt: String = "[F] Enter Coupe" if _near_vehicle else _prop_prompt
	if _in_vehicle:
		prompt_txt = "[F] Exit Coupe  ·  SPACE Handbrake  ·  R Reset"
	if _prompt_panel != null:
		_prompt_panel.visible = (prompt_txt != "") and (not _os_overlay.visible) and (not _capture_ui.visible)
		if _prompt_label != null:
			_prompt_label.text = prompt_txt

	var active_pos: Vector3 = _vehicle.global_position if _in_vehicle else _player.global_position
	if _reticle != null:
		_reticle.visible = (not _in_vehicle) and (not _os_overlay.visible) and (not _capture_ui.visible) and (not _title_ui.visible) and (not _pause_ui.visible)
	if _minimap != null:
		_minimap.visible = (not _os_overlay.visible) and (not _capture_ui.visible) and (not _title_ui.visible) and (not _pause_ui.visible)
		var blips: Array[Dictionary] = []
		for r: HeatResponderAI in _responders:
			if is_instance_valid(r):
				blips.append({"pos": r.global_position, "tier": r.tier, "tagged": r.is_tagged_by_cctv})
		var active_yaw: float = _vehicle.rotation.y if _in_vehicle else _player.rotation.y
		_minimap.update_radar(active_pos, active_yaw, _vehicle.global_position, _in_vehicle, blips, _campaign.get_target_position(), not _campaign.finished)

	var resolved_ward: StringName = WardStreamer.resolve_ward_id(active_pos)
	if resolved_ward != GameState.active_ward_id:
		GameState.active_ward_id = resolved_ward
		var ward_names: Dictionary = {
			"saltline_vice": "SALTLINE VICE",
			"berth_14": "BERTH 14 (DOCKS)",
			"glass_basin": "GLASS BASIN (FINANCIAL)",
			"undergrid": "UNDERGRID (ARCADE)",
			"civic_spire": "CIVIC SPIRE (FEDERAL)",
			"breakwater_terrace": "BREAKWATER TERRACE (MARINA)",
		}
		_show_toast("ENTERED WARD  ->  %s" % str(ward_names.get(String(resolved_ward), "SALTLINE VICE")))

	if _hp_bar != null:
		_hp_bar.value = _player.hp
	if _paranoia_bar != null:
		_paranoia_bar.value = HeatManager.paranoia
	if _mode_badge != null:
		var ward_tags: Dictionary = {
			"saltline_vice": "SV",
			"berth_14": "B14",
			"glass_basin": "GB",
			"undergrid": "UG",
			"civic_spire": "CS",
			"breakwater_terrace": "BT",
		}
		var ward_tag: String = str(ward_tags.get(String(resolved_ward), "SV"))
		var mode_str: String = "%s · CAR %.0f KM/H" % [ward_tag, absf(_vehicle.math.forward) * 3.6] if _in_vehicle else ("%s · OS FOCUS" % ward_tag if _os_overlay.visible else ("%s · COVER" % ward_tag if _player.is_in_cover else ("%s · CROUCH" % ward_tag if _player.is_crouching else "%s · FOOT" % ward_tag)))
		_mode_badge.text = mode_str
	if _ledger_label != null:
		_ledger_label.text = "FIAT %.0f   HOT %.0f   COLD %.0f" % [
			LedgerService.fiat_balance,
			LedgerService.hot_balance,
			float(LedgerService.cold_wallets.get("safehouse_drive", 0.0)),
		]
	for i: int in range(_heat_pips.size()):
		if i < HeatManager.current_tier:
			_heat_pips[i].color = NoirTheme.ACCENT_RED if i >= 2 else (NoirTheme.ACCENT_AMBER if i == 1 else Color(0.28, 0.58, 1.0))
		else:
			_heat_pips[i].color = Color(0.14, 0.18, 0.24, 0.85)


func _unhandled_input(event: InputEvent) -> void:
	if _capture_ui != null and _capture_ui.visible:
		return
	if _title_ui != null and _title_ui.visible:
		return
	if event.is_action_pressed("pause_abort"):
		if _os_overlay.visible:
			_close_os_focus()
		elif _dossier_ui != null and _dossier_ui.visible:
			_dossier_ui.toggle_dossier()
		elif _pause_ui != null:
			_pause_ui.toggle_pause()
		get_viewport().set_input_as_handled()
		return
	if _pause_ui != null and _pause_ui.visible:
		return
	if event is InputEventKey and event.pressed and not event.echo and (event as InputEventKey).keycode == KEY_M:
		if _dossier_ui != null and not _os_overlay.visible:
			_dossier_ui.toggle_dossier()
			get_viewport().set_input_as_handled()
			return
	if event.is_action_pressed("os_focus"):
		_toggle_os_focus()
		get_viewport().set_input_as_handled()
		return
	if event.is_action_pressed("enter_vehicle") and not _os_overlay.visible:
		_toggle_vehicle_entry()
		get_viewport().set_input_as_handled()
		return


func _toggle_vehicle_entry() -> void:
	if _capture_ui != null and _capture_ui.visible:
		return
	if not _in_vehicle:
		var dist: float = _player.global_position.distance_to(_vehicle.global_position)
		if dist <= VEHICLE_ENTER_RADIUS:
			_in_vehicle = true
			_player.is_in_cover = false
			GameState.transition_mode(GameState.GameMode.FREE_ROAM)
			_player.set_active_control(false)
			_vehicle.set_driver_active(true)
			if DisplayServer.get_name() != "headless":
				Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
			_show_toast("Entered coupe — WASD drive · Space handbrake · R reset · F exit")
		else:
			_show_toast("Move closer to the coupe (%.1fm away)" % dist)
	else:
		_in_vehicle = false
		_vehicle.set_driver_active(false)
		_vehicle.set_parked(true)
		_player.global_position = _vehicle.get_exit_position()
		_player.set_active_control(true)
		_show_toast("Exited coupe")


func _toggle_os_focus() -> void:
	if _os_overlay.visible:
		_close_os_focus()
	else:
		_os_overlay.visible = true
		GameState.transition_mode(GameState.GameMode.OS_FOCUS)
		Input.mouse_mode = Input.MOUSE_MODE_VISIBLE


func _close_os_focus() -> void:
	_os_overlay.visible = false
	GameState.transition_mode(GameState.GameMode.FREE_ROAM)
	if DisplayServer.get_name() != "headless":
		Input.mouse_mode = Input.MOUSE_MODE_CAPTURED


func _on_world_prop_triggered(prop_id: StringName, _actor: Node3D) -> void:
	match prop_id:
		&"laptop_os":
			_toggle_os_focus()
		&"fuse_box":
			var rack: Dictionary = PlatformSim.nodes.get("bunker_rack_01", {})
			var next_on: bool = not bool(rack.get("powered", true))
			PlatformSim.set_node_power(&"bunker_rack_01", next_on)
			_refresh_rack_lights()
			_campaign.notify_event(&"sabotage")
			_show_toast("FUSE BOX  ->  Bunker Power: %s" % ("ON" if next_on else "OFF"))
		&"wifi_drop":
			_os_ui.graph.nodes["relay_01"]["discovered"] = true
			_os_ui.graph.nodes["cam_hub"]["discovered"] = true
			_os_ui.graph.graph_changed.emit()
			_campaign.notify_event(&"sabotage")
			_show_toast("WI-FI DROP  ->  relay_01 & cam_hub unlocked in OS")
		&"signal_jammer":
			_jammer_active = true
			_os_ui.graph.mask_time_left = 30.0
			_show_toast("SIGNAL JAMMER ACTIVE  ->  Trace masked 30s")
		&"cold_stash":
			if LedgerService.spend_fiat(200.0):
				LedgerService.cold_wallets["safehouse_drive"] = float(LedgerService.cold_wallets.get("safehouse_drive", 0.0)) + 200.0
			SaveSystem.save_slot(1)
			_show_toast("COLD WALLET UPDATED  ->  Saved slot 1")
		&"burn_switch":
			HeatManager.execute_burn_protocol(&"safehouse_saltline")
			_show_toast("BURN PROTOCOL  ->  Heat -35 · Trace -50")
		&"garage_plate_swap":
			if LedgerService.spend_fiat(150.0):
				HeatManager.heat_score = maxf(0.0, HeatManager.heat_score - 20.0)
				HeatManager.trace_exposure = maxf(0.0, HeatManager.trace_exposure - 15.0)
				HeatManager.decay_step(0.0)
				_campaign.notify_event(&"garage_swap")
				_show_toast("GARAGE  ->  Plates swapped, Heat -20, Trace -15")
			else:
				_show_toast("GARAGE  ->  Need 150 VSP-Fiat for plate swap")
		&"club_broker":
			_open_nadia_dialogue()
		&"cell_breaker":
			if _prison_escape != null:
				_prison_escape.unlock_door()
				_show_toast("CELL BREAKER SHORTED  ->  Door unlocked!")
		&"cell_exit":
			if _prison_escape != null and not _prison_escape.try_exit(_player):
				_show_toast("Cell door locked — short the breaker first [E]")
		&"evidence_lockup_crate":
			var seized_amt: float = float(LedgerService.evidence_lockup.get("safehouse_drive", 0.0))
			if seized_amt > 0.0:
				LedgerService.cold_wallets["safehouse_drive"] = float(LedgerService.cold_wallets.get("safehouse_drive", 0.0)) + seized_amt
				LedgerService.evidence_lockup["safehouse_drive"] = 0.0
				_show_toast("EVIDENCE RECLAIMED  ->  +%.0f restored to Cold Wallet" % seized_amt)
			else:
				_show_toast("Evidence Lockup empty — nothing seized")
		&"berth14_colocation":
			_campaign.notify_event(&"berth_coloc")
			if PlatformSim.nodes.has("berth14_colocation"):
				_show_toast("Berth 14 colocation cage already online (+120 cap)")
			elif LedgerService.spend_fiat(600.0):
				PlatformSim.nodes["berth14_colocation"] = {
					"capacity": 120.0, "load": 25.0, "thermal": 0.22, "integrity": 1.0, "powered": true,
				}
				_show_toast("WAREHOUSE 07  ->  Colocation cage online (+120 cap)")
			else:
				_show_toast("Need 600 VSP-Fiat to rent colocation cage")
		&"halvorsen_contact":
			_open_halvorsen_dialogue()
		&"aurelia_contact":
			_open_bellamy_dialogue()
		&"sora_contact":
			_open_sora_dialogue()
		&"cruz_contact":
			_open_cruz_dialogue()
		&"koi_contact":
			_open_koi_dialogue()


func _open_nadia_dialogue() -> void:
	if _dialogue_ui == null:
		return
	var choices: Array[Dictionary] = [
		{"id": &"nadia_ground", "text": "[1]  Keep performers off the auction tier (Trust +15, Paranoia -18)", "accent": NoirTheme.ACCENT_GREEN},
		{"id": &"nadia_cctv", "text": "[LEVERAGE: CCTV Loop]  Show looped alley feed for Halvorsen tip (+300 Fiat)", "required_flag": "cctv_loop_active", "accent": NoirTheme.ACCENT_CYAN},
		{"id": &"nadia_ledger", "text": "[LEVERAGE: Saltline Ledger]  Trade corporate dirt for broker favor (+600 Fiat)", "required_flag": "intel_saltline_ledger", "accent": NoirTheme.ACCENT_AMBER},
	]
	_dialogue_ui.open_dialogue(
		"NADIA OKAFOR (32)",
		"VELVET CIRCUIT  ·  NIGHTLIFE BROKERS  ·  TRUST %d" % _factions.get_trust(&"nightlife_brokers"),
		"\"The day you sell people instead of shows, nobody walks out clean. Tell me what you brought into my club tonight.\"",
		choices
	)


func _open_halvorsen_dialogue() -> void:
	if _dialogue_ui == null:
		return
	var choices: Array[Dictionary] = [
		{"id": &"vex_accept", "text": "[1]  Open Syndicate Auction Tier (Pelagic +20, +900 Hot, Heat +18)", "accent": NoirTheme.ACCENT_RED},
		{"id": &"vex_refuse", "text": "[2]  Refuse Halvorsen (Pelagic -20, Paranoia +10, Hit risk)", "accent": NoirTheme.ACCENT_CYAN},
	]
	_dialogue_ui.open_dialogue(
		"VIKTOR 'VEX' HALVORSEN (47)",
		"BERTH 14  ·  PELAGIC CARTEL  ·  TRUST %d" % _factions.get_trust(&"pelagic_cartel"),
		"\"Your racks keep humming because my landlord says so. Put a private settlement room live tonight — or bring your own generators.\"",
		choices
	)


func _open_bellamy_dialogue() -> void:
	if _dialogue_ui == null:
		return
	var choices: Array[Dictionary] = [
		{"id": &"bellamy_accept", "text": "[1]  Accept Buyout & Kill-Switch (Aurelia +35, +1500 Fiat, Heat -> 0)", "accent": NoirTheme.ACCENT_CYAN},
		{"id": &"bellamy_refuse", "text": "[2]  Refuse Buyout (Aurelia -25, Null-Meridian +15)", "accent": NoirTheme.ACCENT_RED},
	]
	_dialogue_ui.open_dialogue(
		"MARCUS BELLAMY (51)",
		"GLASS BASIN  ·  AURELIA OFFSHORE  ·  TRUST %d" % _factions.get_trust(&"aurelia_offshore"),
		"\"Hand us the kill-switch and bury the shipping dossier. You walk out with immunity and a Breakwater keycard.\"",
		choices
	)


func _open_sora_dialogue() -> void:
	if _dialogue_ui == null:
		return
	var choices: Array[Dictionary] = [
		{"id": &"sora_publish", "text": "[1]  Publish Unredacted Leak (Null-Meridian +35, Aurelia -30, Heat +22)", "accent": NoirTheme.ACCENT_AMBER},
		{"id": &"sora_reject", "text": "[2]  Hold the Leak (Null-Meridian -20, Paranoia +8)", "accent": NoirTheme.ACCENT_CYAN},
	]
	_dialogue_ui.open_dialogue(
		"SORA MIN (29)",
		"UNDERGRID  ·  NULL-MERIDIAN  ·  TRUST %d" % _factions.get_trust(&"null_meridian"),
		"\"Corporate facades only crack when someone flips the breaker. Publish the Aurelia dossier with us — or we fork Nightjar without you.\"",
		choices
	)


func _fast_travel_to_ward(ward_id: StringName) -> void:
	var targets: Dictionary = {
		"saltline_vice": Vector3(0.0, 0.5, 10.0),
		"berth_14": Vector3(0.0, 0.5, 140.0),
		"glass_basin": Vector3(175.0, 0.5, 4.0),
		"undergrid": Vector3(-175.0, 0.5, 4.0),
		"civic_spire": Vector3(0.0, 0.5, -155.0),
		"breakwater_terrace": Vector3(175.0, 0.5, 155.0),
	}
	var dest: Vector3 = targets.get(String(ward_id), Vector3(0.0, 0.5, 10.0))
	if _in_vehicle and _vehicle != null:
		_vehicle.global_position = dest + Vector3.UP * 0.4
		_vehicle.reset_to_upright()
	elif _player != null:
		_player.global_position = dest
	if DisplayServer.get_name() != "headless":
		Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
	_show_toast("FAST TRAVEL  ->  %s" % String(ward_id).to_upper())


func _open_cruz_dialogue() -> void:
	if _dialogue_ui == null:
		return
	var choices: Array[Dictionary] = [
		{"id": &"cruz_deal", "text": "[1]  Cooperate as CI (Plea flag ON, JCTF +30, Heat -> 0)", "accent": NoirTheme.ACCENT_CYAN},
		{"id": &"cruz_walk", "text": "[2]  Walk Away (JCTF Leverage +15)", "accent": NoirTheme.ACCENT_AMBER},
	]
	_dialogue_ui.open_dialogue(
		"SPECIAL AGENT HANNAH CRUZ (41)",
		"CIVIC SPIRE  ·  JCTF  ·  TRUST %d" % _factions.get_trust(&"jctf"),
		"\"I have enough power logs to freeze your bunker before dawn. Give me Halvorsen and Bellamy — or wait for the warrant.\"",
		choices
	)


func _open_koi_dialogue() -> void:
	if _dialogue_ui == null:
		return
	var choices: Array[Dictionary] = [
		{"id": &"koi_protect", "text": "[1]  Fund Relocation & Scrub Records (-300 Fiat, Brokers +25, Paranoia -15)", "accent": NoirTheme.ACCENT_GREEN},
		{"id": &"koi_ignore", "text": "[2]  Leave Account Exposed (Paranoia +14, Brokers -20)", "accent": NoirTheme.ACCENT_RED},
	]
	_dialogue_ui.open_dialogue(
		"DEVON 'KOI' PARK (26)",
		"BREAKWATER TERRACE  ·  INDEPENDENT CREATOR",
		"\"A whale pulled my real building address straight out of your metadata. Tell me you actually built a way out.\"",
		choices
	)


func _open_finale_ending() -> void:
	_campaign.notify_event(&"finale_resolve")
	if _dialogue_ui == null:
		return
	var end: Dictionary = EndingResolver.resolve_ending(_factions)
	var ep: PackedStringArray = end["epilogues"]
	var body: String = "%s\n\n%s" % [str(end["summary"]), "\n".join(ep)]
	var choices: Array[Dictionary] = [
		{"id": &"ending_close", "text": "[CONTINUE FREE ROAM]", "accent": NoirTheme.ACCENT_CYAN},
	]
	_dialogue_ui.open_dialogue(str(end["title"]), "ACT III RESOLUTION  ·  VESPERA PORT", body, choices)


func _on_dialogue_choice(choice_id: StringName) -> void:
	match choice_id:
		&"bellamy_accept":
			_factions.adjust(&"aurelia_offshore", 35, 25)
			GameState.set_flag(&"aurelia_buyout_accepted", true)
			LedgerService.fiat_balance += 1500.0
			HeatManager.heat_score = 0.0
			HeatManager.decay_step(0.0)
			_campaign.notify_event(&"bellamy_meet")
			_show_toast("BELLAMY  ->  Buyout accepted · +1500 Fiat · Heat cleared")
			return
		&"bellamy_refuse":
			_factions.adjust(&"aurelia_offshore", -25, 10)
			_factions.adjust(&"null_meridian", 15, 0)
			_campaign.notify_event(&"bellamy_meet")
			_show_toast("BELLAMY  ->  Refused · Aurelia -25 · Null-Meridian +15")
			return
		&"sora_publish":
			_factions.adjust(&"null_meridian", 35, 10)
			_factions.adjust(&"aurelia_offshore", -30, 0)
			GameState.set_flag(&"sora_leak_published", true)
			HeatManager.add_heat(22.0, HeatManager.HeatVector.PLATFORM_POLICY)
			_campaign.notify_event(&"sora_meet")
			_show_toast("SORA  ->  Leak published · Null-Meridian +35 · Heat +22")
			return
		&"sora_reject":
			_factions.adjust(&"null_meridian", -20, 15)
			HeatManager.add_paranoia(8.0, &"sora_fork_threat")
			_campaign.notify_event(&"sora_meet")
			_show_toast("SORA  ->  Rejected · Null-Meridian -20")
			return
		&"cruz_deal":
			_factions.adjust(&"jctf", 30, 20)
			GameState.set_flag(&"plea_informant_active", true)
			HeatManager.heat_score = 0.0
			HeatManager.decay_step(0.0)
			_campaign.notify_event(&"cruz_meet")
			_show_toast("CRUZ  ->  CI plea deal logged · Heat cleared")
			return
		&"cruz_walk":
			_factions.adjust(&"jctf", -10, 15)
			_campaign.notify_event(&"cruz_meet")
			_show_toast("CRUZ  ->  Walked away · JCTF Leverage +15")
			return
		&"koi_protect":
			if LedgerService.spend_fiat(300.0):
				_factions.adjust(&"nightlife_brokers", 25, 0)
				HeatManager.add_paranoia(-15.0, &"saved_koi")
				_campaign.notify_event(&"koi_meet")
				_show_toast("KOI  ->  Relocated safely · Brokers +25 · Paranoia -15")
			else:
				_show_toast("Need 300 VSP-Fiat to fund relocation")
			return
		&"koi_ignore":
			_factions.adjust(&"nightlife_brokers", -20, 10)
			HeatManager.add_paranoia(14.0, &"betrayed_koi")
			_campaign.notify_event(&"koi_meet")
			_show_toast("KOI  ->  Left exposed · Paranoia +14")
			return
		&"ending_close":
			_show_toast("Returned to Vespera Port free roam")
			return
		&"vex_accept":
			_factions.adjust(&"pelagic_cartel", 20, 15)
			PlatformSim.set_policy(&"default_salon", PlatformSim.PolicyTier.SYNDICATE_COERCED)
			LedgerService.deposit_hot(900.0, &"pelagic_advance")
			HeatManager.add_heat(18.0, HeatManager.HeatVector.PLATFORM_POLICY)
			_campaign.notify_event(&"halvorsen_meet")
			_show_toast("HALVORSEN  ->  Syndicate tier active · +900 Hot · Heat +18")
			return
		&"vex_refuse":
			_factions.adjust(&"pelagic_cartel", -20, 10)
			HeatManager.add_paranoia(10.0, &"vex_threat")
			_campaign.notify_event(&"halvorsen_meet")
			_show_toast("HALVORSEN  ->  Refused · Pelagic Trust -20")
			return
		&"nadia_ground":
			_factions.adjust(&"nightlife_brokers", 15, 0)
			HeatManager.add_paranoia(-18.0, &"nadia_grounding")
			_show_toast("NADIA  ->  Trust +15 · Paranoia -18")
		&"nadia_cctv":
			_factions.adjust(&"nightlife_brokers", 10, 5)
			LedgerService.fiat_balance += 300.0
			_show_toast("LEVERAGE USED  ->  +300 Fiat · Halvorsen tip logged")
		&"nadia_ledger":
			_factions.adjust(&"nightlife_brokers", -5, 20)
			_factions.adjust(&"aurelia_offshore", -15, 15)
			LedgerService.fiat_balance += 600.0
			HeatManager.add_heat(10.0, HeatManager.HeatVector.PLATFORM_POLICY)
			_show_toast("LEVERAGE USED  ->  +600 Fiat · Heat +10")
	GameState.set_flag(&"intel_nadia_tip", true)
	EventBus.intel_acquired.emit(&"intel_nadia_tip")
	_campaign.notify_event(&"nadia_meet")


func _spawn_tracer_fx(hit_pos: Vector3, hit_enemy: bool) -> void:
	var start: Vector3 = _player.global_position + Vector3.UP * 1.4
	var span: Vector3 = hit_pos - start
	var length: float = maxf(span.length(), 0.2)
	var tracer: MeshInstance3D = MeshInstance3D.new()
	var bm: BoxMesh = BoxMesh.new()
	bm.size = Vector3(0.04, 0.04, length)
	var mat: StandardMaterial3D = StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.albedo_color = Color(1.0, 0.28, 0.22) if hit_enemy else Color(1.0, 0.85, 0.45)
	bm.material = mat
	tracer.mesh = bm
	tracer.top_level = true
	add_child(tracer)
	tracer.look_at_from_position(start + span * 0.5, hit_pos, Vector3.UP)
	get_tree().create_timer(0.07).timeout.connect(func() -> void:
		if is_instance_valid(tracer):
			tracer.queue_free()
	)


func _on_cctv_hijack_changed(active: bool) -> void:
	for r: HeatResponderAI in _responders:
		if is_instance_valid(r):
			r.set_cctv_tagged(active)
	if active:
		_campaign.notify_event(&"cctv_hijack")
	_show_toast("CCTV HIJACKED  ->  Patrols tagged cyan")


func _on_node_tripped(node_id: String) -> void:
	if node_id == "power_bus":
		_refresh_rack_lights()


func _refresh_rack_lights() -> void:
	var on: bool = bool(PlatformSim.nodes.get("bunker_rack_01", {}).get("powered", true))
	var bunker_light: OmniLight3D = _world_refs.get("bunker_light")
	if bunker_light != null:
		bunker_light.light_energy = 2.6 if on else 0.35
	var led_mat: StandardMaterial3D = _world_refs.get("rack_led_mat")
	if led_mat != null:
		var c: Color = Color(0.15, 1.0, 0.55) if on else Color(0.95, 0.15, 0.15)
		led_mat.albedo_color = c
		led_mat.emission = c


func _show_toast(msg: String) -> void:
	_toast_timer = 3.8
	if _toast_panel != null and _toast_label != null:
		_toast_label.text = msg
		_toast_panel.visible = true
