extends Node3D
## Phase 1 playable greybox entry point wiring all 3 loops:
## 3rd-person cover/gunplay, VehicleRig3D drift, SubViewport OS (9 verbs) + CCTV, T1/T2 AI & Capture arc.

var _player: PlayerController = null
var _vehicle: VehicleRig3D = null
var _os_viewport: SubViewport = null
var _os_ui: OSTerminalUI = null
var _os_overlay: Control = null
var _os_overlay_rect: TextureRect = null
var _cctv_viewport: SubViewport = null
var _capture_ui: CaptureArcController = null
var _world_refs: Dictionary = {}

var _hud_label: Label = null
var _prompt_label: Label = null
var _toast_label: Label = null
var _in_vehicle: bool = false
var _jammer_active: bool = false
var _toast_timer: float = 0.0
var _responders: Array[HeatResponderAI] = []


func _ready() -> void:
	_setup_subviewports()
	_world_refs = Phase1GreyboxBuilder.build_world(self, _on_world_prop_triggered, _os_viewport.get_texture())
	_spawn_player_and_vehicle()
	_spawn_ai_responders()
	_build_hud_and_overlays()
	_connect_events()
	_print_boot_banner()
	if DisplayServer.get_name() != "headless":
		Input.mouse_mode = Input.MOUSE_MODE_CAPTURED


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
	# Single active focus diegetic OS SubViewport (1024x640, throttled when not focused)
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

	# Single recycled CCTV SubViewport (512x288)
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
		if _prompt_label != null:
			_prompt_label.text = txt
	)
	_player.player_downed.connect(func() -> void:
		EventBus.arrest_triggered.emit({"reason": "incapacitated_in_firefight"})
	)
	_player.enter_vehicle_requested.connect(_toggle_vehicle_entry)
	_player.os_toggle_requested.connect(_toggle_os_focus)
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

	_hud_label = Label.new()
	_hud_label.position = Vector2(16, 12)
	_hud_label.add_theme_color_override("font_color", Color(0.88, 0.94, 0.98))
	canvas.add_child(_hud_label)

	var controls_lbl: Label = Label.new()
	controls_lbl.position = Vector2(16, 40)
	controls_lbl.text = "WASD Move/Drive | Shift Sprint | C Crouch | Q Cover | RMB Aim | LMB Shoot | E Interact | F Car | Space Handbrake | Tab OS | Esc Mouse"
	controls_lbl.add_theme_color_override("font_color", Color(0.65, 0.76, 0.84))
	canvas.add_child(controls_lbl)

	_prompt_label = Label.new()
	_prompt_label.set_anchors_preset(Control.PRESET_CENTER_BOTTOM)
	_prompt_label.position = Vector2(-180, -84)
	_prompt_label.custom_minimum_size = Vector2(360, 32)
	_prompt_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_prompt_label.add_theme_color_override("font_color", Color(0.35, 1.0, 0.78))
	canvas.add_child(_prompt_label)

	_toast_label = Label.new()
	_toast_label.position = Vector2(16, 72)
	_toast_label.add_theme_color_override("font_color", Color(0.98, 0.82, 0.35))
	canvas.add_child(_toast_label)

	# Full-screen OS focus mirror forwarding input into _os_viewport
	_os_overlay = Control.new()
	_os_overlay.visible = false
	_os_overlay.set_anchors_preset(Control.PRESET_FULL_RECT)
	canvas.add_child(_os_overlay)

	var dim: ColorRect = ColorRect.new()
	dim.color = Color(0.01, 0.015, 0.025, 0.78)
	dim.set_anchors_preset(Control.PRESET_FULL_RECT)
	_os_overlay.add_child(dim)

	_os_overlay_rect = TextureRect.new()
	_os_overlay_rect.size = Vector2(1024, 640)
	_os_overlay_rect.set_anchors_preset(Control.PRESET_CENTER)
	_os_overlay_rect.position = Vector2(-512, -320)
	_os_overlay_rect.texture = _os_viewport.get_texture()
	_os_overlay_rect.gui_input.connect(func(ev: InputEvent) -> void:
		_os_viewport.push_input(ev)
	)
	_os_overlay.add_child(_os_overlay_rect)

	_capture_ui = CaptureArcController.new()
	_capture_ui.resolution_complete.connect(func(outcome: StringName) -> void:
		_player.restore_health()
		_player.global_position = Vector3(0.0, 0.25, -14.5)
		_show_toast("Capture resolved -> %s (World state updated, no reload)" % String(outcome))
		if DisplayServer.get_name() != "headless":
			Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
	)
	canvas.add_child(_capture_ui)


func _connect_events() -> void:
	EventBus.heat_tier_changed.connect(func(old_t: int, new_t: int) -> void:
		_show_toast("Heat Escalated: T%d -> T%d" % [old_t, new_t])
	)
	EventBus.platform_alert.connect(func(node_id: StringName, kind: StringName) -> void:
		_show_toast("Platform Alert: %s (%s)" % [String(node_id), String(kind)])
		_refresh_rack_lights()
	)


func _process(delta: float) -> void:
	if _toast_timer > 0.0:
		_toast_timer = maxf(0.0, _toast_timer - delta)
		if _toast_timer <= 0.0 and _toast_label != null:
			_toast_label.text = ""
	if _hud_label != null and _player != null:
		_hud_label.text = "HP: %.0f | MODE: %s | %s | FIAT: %.0f | HOT: %.0f | COLD: %.0f | HEAT: T%d (%.0f) | PARANOIA: %.0f (%s) | JAMMER: %s" % [
			_player.hp,
			"CAR" if _in_vehicle else ("OS" if _os_overlay.visible else "FOOT"),
			"COVER" if _player.is_in_cover else ("CROUCH" if _player.is_crouching else "STAND"),
			LedgerService.fiat_balance,
			LedgerService.hot_balance,
			float(LedgerService.cold_wallets.get("safehouse_drive", 0.0)),
			HeatManager.current_tier,
			HeatManager.heat_score,
			HeatManager.paranoia,
			String(HeatManager.get_paranoia_band()),
			"ON" if _jammer_active else "OFF",
		]


func _unhandled_input(event: InputEvent) -> void:
	if _os_overlay.visible and event.is_action_pressed("os_focus"):
		_close_os_focus()
		return
	if _in_vehicle and event.is_action_pressed("enter_vehicle"):
		_toggle_vehicle_entry()
		return
	if event.is_action_pressed("pause_abort"):
		if _os_overlay.visible:
			_close_os_focus()
		elif DisplayServer.get_name() != "headless":
			Input.mouse_mode = Input.MOUSE_MODE_VISIBLE if Input.mouse_mode == Input.MOUSE_MODE_CAPTURED else Input.MOUSE_MODE_CAPTURED


func _toggle_vehicle_entry() -> void:
	if not _in_vehicle:
		if _player.global_position.distance_to(_vehicle.global_position) <= 4.5:
			_in_vehicle = true
			_player.set_active_control(false)
			_vehicle.set_driver_active(true)
			_show_toast("Entered coupe — WASD drive, Space handbrake, R reset, F exit")
	else:
		_in_vehicle = false
		_vehicle.set_driver_active(false)
		_vehicle.set_parked(true)
		_player.global_position = _vehicle.get_exit_position()
		_player.set_active_control(true)
		_show_toast("Exited coupe (StaticBody3D proxy swapped cleanly)")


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
			_show_toast("Fuse Box -> Server Bunker power=%s" % str(next_on))
		&"wifi_drop":
			_os_ui.graph.nodes["relay_01"]["discovered"] = true
			_os_ui.graph.nodes["cam_hub"]["discovered"] = true
			_os_ui.graph.graph_changed.emit()
			_show_toast("Wi-Fi Proximity Drop: relay_01 & cam_hub revealed in Nightjar OS")
		&"signal_jammer":
			_jammer_active = true
			_os_ui.graph.mask_time_left = 30.0
			_show_toast("Signal Jammer deployed: wireless trace masked 30s")
		&"cold_stash":
			if LedgerService.spend_fiat(200.0):
				LedgerService.cold_wallets["safehouse_drive"] = float(LedgerService.cold_wallets.get("safehouse_drive", 0.0)) + 200.0
			SaveSystem.save_slot(1)
			_show_toast("Cold Wallet updated & slot 1 saved atomically")
		&"burn_switch":
			HeatManager.execute_burn_protocol(&"safehouse_saltline")
			_show_toast("BURN PROTOCOL executed: Heat -35, Trace -50, Safehouse flagged")


func _on_cctv_hijack_changed(active: bool) -> void:
	for r: HeatResponderAI in _responders:
		if is_instance_valid(r):
			r.set_cctv_tagged(active)
	_show_toast("CCTV Hijack active: patrols tagged in cyan")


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
	_toast_timer = 4.0
	if _toast_label != null:
		_toast_label.text = msg
