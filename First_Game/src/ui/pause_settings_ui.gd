class_name PauseSettingsUI
extends Control
## [Esc] Pause & RTX 3050 6 GB scaling settings overlay (3D resolution scale, Rain FX, Save/Load).

signal resume_requested()
signal rain_toggled(enabled: bool)
signal toast_requested(msg: String)

var _rain_enabled: bool = true
var _scale_btn: OptionButton = null


static func clamp_render_scale(scale_val: float) -> float:
	return clampf(scale_val, 0.5, 1.0)


func _ready() -> void:
	visible = false
	set_anchors_preset(Control.PRESET_FULL_RECT)
	_build_ui()


func toggle_pause() -> void:
	if visible:
		visible = false
		GameState.paused_time = false
		resume_requested.emit()
	else:
		visible = true
		GameState.paused_time = true
		Input.mouse_mode = Input.MOUSE_MODE_VISIBLE


func _build_ui() -> void:
	var dim: ColorRect = ColorRect.new()
	dim.color = Color(0.01, 0.015, 0.025, 0.72)
	dim.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(dim)

	var center: CenterContainer = CenterContainer.new()
	center.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(center)

	var card: PanelContainer = PanelContainer.new()
	card.custom_minimum_size = Vector2(460, 0)
	card.add_theme_stylebox_override("panel", NoirTheme.make_panel(NoirTheme.BG_OBSIDIAN, NoirTheme.ACCENT_CYAN, 8, 2, 24, 20))
	center.add_child(card)

	var vbox: VBoxContainer = VBoxContainer.new()
	vbox.add_theme_constant_override("separation", 10)
	card.add_child(vbox)

	var title: Label = Label.new()
	title.text = "PAUSED  //  SETTINGS"
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.add_theme_font_size_override("font_size", 20)
	title.add_theme_color_override("font_color", NoirTheme.ACCENT_CYAN)
	vbox.add_child(title)

	var scale_lbl: Label = Label.new()
	scale_lbl.text = "3D RESOLUTION SCALE (RTX 3050 6 GB TUNING)"
	scale_lbl.add_theme_font_size_override("font_size", 11)
	scale_lbl.add_theme_color_override("font_color", NoirTheme.TEXT_MUTED)
	vbox.add_child(scale_lbl)

	_scale_btn = OptionButton.new()
	_scale_btn.add_item("100%  Native 1080p", 0)
	_scale_btn.add_item("85%   Quality", 1)
	_scale_btn.add_item("77%   Balanced (45+ FPS)", 2)
	NoirTheme.style_button(_scale_btn, NoirTheme.ACCENT_AMBER)
	_scale_btn.item_selected.connect(func(idx: int) -> void:
		var scales: Array[float] = [1.0, 0.85, 0.77]
		get_viewport().scaling_3d_scale = clamp_render_scale(scales[clampi(idx, 0, 2)])
		toast_requested.emit("3D Scale -> %d%%" % int(get_viewport().scaling_3d_scale * 100.0))
	)
	vbox.add_child(_scale_btn)

	var rain_btn: Button = Button.new()
	rain_btn.text = "COASTAL RAIN FX: ON"
	NoirTheme.style_button(rain_btn, NoirTheme.ACCENT_CYAN)
	rain_btn.pressed.connect(func() -> void:
		_rain_enabled = not _rain_enabled
		rain_btn.text = "COASTAL RAIN FX: " + ("ON" if _rain_enabled else "OFF")
		rain_toggled.emit(_rain_enabled)
	)
	vbox.add_child(rain_btn)

	var save_row: HBoxContainer = HBoxContainer.new()
	save_row.add_theme_constant_override("separation", 8)
	vbox.add_child(save_row)

	var sb: Button = Button.new()
	sb.text = "QUICK SAVE"
	sb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	NoirTheme.style_button(sb, NoirTheme.ACCENT_GREEN)
	sb.pressed.connect(func() -> void:
		var err: Error = SaveSystem.save_slot(1)
		toast_requested.emit("Saved slot 1" if err == OK else "Save failed")
	)
	save_row.add_child(sb)

	var lb: Button = Button.new()
	lb.text = "QUICK LOAD"
	lb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	NoirTheme.style_button(lb, NoirTheme.ACCENT_AMBER)
	lb.pressed.connect(func() -> void:
		var err: Error = SaveSystem.load_slot(1)
		toast_requested.emit("Loaded slot 1" if err == OK else "No save in slot 1")
	)
	save_row.add_child(lb)

	var resume_btn: Button = Button.new()
	resume_btn.text = "RESUME  [ESC]"
	resume_btn.custom_minimum_size = Vector2(0, 40)
	NoirTheme.style_button(resume_btn, NoirTheme.ACCENT_CYAN)
	resume_btn.pressed.connect(toggle_pause)
	vbox.add_child(resume_btn)

	var quit_btn: Button = Button.new()
	quit_btn.text = "QUIT GAME"
	NoirTheme.style_button(quit_btn, NoirTheme.ACCENT_RED)
	quit_btn.pressed.connect(func() -> void:
		get_tree().quit()
	)
	vbox.add_child(quit_btn)
