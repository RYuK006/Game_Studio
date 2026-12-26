class_name AgeGateTitleUI
extends Control
## 18+ AO Age-Gate & Title Screen (skipped automatically in headless test/CI mode).

signal game_started(load_save: bool)

var accepted_age_gate: bool = false
var _gate_card: PanelContainer = null
var _title_card: PanelContainer = null
var _continue_btn: Button = null


func _ready() -> void:
	set_anchors_preset(Control.PRESET_FULL_RECT)
	_build_ui()
	if DisplayServer.get_name() == "headless":
		accepted_age_gate = true
		visible = false
	else:
		visible = true
		Input.mouse_mode = Input.MOUSE_MODE_VISIBLE


func _build_ui() -> void:
	var bg: ColorRect = ColorRect.new()
	bg.color = Color(0.015, 0.022, 0.036, 0.96)
	bg.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(bg)

	var center: CenterContainer = CenterContainer.new()
	center.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(center)

	# 18+ Age Gate card
	_gate_card = PanelContainer.new()
	_gate_card.custom_minimum_size = Vector2(560, 0)
	_gate_card.add_theme_stylebox_override("panel", NoirTheme.make_panel(NoirTheme.BG_OBSIDIAN, NoirTheme.ACCENT_RED, 8, 2, 28, 24))
	center.add_child(_gate_card)

	var gv: VBoxContainer = VBoxContainer.new()
	gv.add_theme_constant_override("separation", 12)
	_gate_card.add_child(gv)

	var tag: Label = Label.new()
	tag.text = "ADULTS ONLY (18+)  ·  CONTENT ADVISORY"
	tag.add_theme_color_override("font_color", NoirTheme.ACCENT_RED)
	tag.add_theme_font_size_override("font_size", 12)
	gv.add_child(tag)

	var gtitle: Label = Label.new()
	gtitle.text = "AGE VERIFICATION"
	gtitle.add_theme_color_override("font_color", NoirTheme.TEXT_PRIMARY)
	gtitle.add_theme_font_size_override("font_size", 24)
	gv.add_child(gtitle)

	var gbody: Label = Label.new()
	gbody.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	gbody.add_theme_color_override("font_color", NoirTheme.TEXT_MUTED)
	gbody.text = "Vespera Port is a fictional AO-rated crime thriller intended strictly for consenting adults (18+). It contains mature noir crime themes, violence, and adult nightlife settings. Confirm you are 18 or older to proceed."
	gv.add_child(gbody)

	var g_row: HBoxContainer = HBoxContainer.new()
	g_row.add_theme_constant_override("separation", 10)
	gv.add_child(g_row)

	var confirm_btn: Button = Button.new()
	confirm_btn.text = "I AM 18+  —  ENTER"
	confirm_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	confirm_btn.custom_minimum_size = Vector2(0, 42)
	NoirTheme.style_button(confirm_btn, NoirTheme.ACCENT_CYAN)
	confirm_btn.pressed.connect(func() -> void:
		accepted_age_gate = true
		_gate_card.visible = false
		_title_card.visible = true
		if _continue_btn != null:
			_continue_btn.disabled = not FileAccess.file_exists(SaveSystem.SAVE_DIR + "slot_01.sav")
	)
	g_row.add_child(confirm_btn)

	var exit_btn: Button = Button.new()
	exit_btn.text = "EXIT"
	exit_btn.custom_minimum_size = Vector2(120, 42)
	NoirTheme.style_button(exit_btn, NoirTheme.ACCENT_RED)
	exit_btn.pressed.connect(func() -> void:
		get_tree().quit()
	)
	g_row.add_child(exit_btn)

	# Title Screen card
	_title_card = PanelContainer.new()
	_title_card.visible = false
	_title_card.custom_minimum_size = Vector2(520, 0)
	_title_card.add_theme_stylebox_override("panel", NoirTheme.make_panel(NoirTheme.BG_OBSIDIAN, NoirTheme.ACCENT_CYAN, 8, 2, 32, 28))
	center.add_child(_title_card)

	var tv: VBoxContainer = VBoxContainer.new()
	tv.add_theme_constant_override("separation", 12)
	_title_card.add_child(tv)

	var title_lbl: Label = Label.new()
	title_lbl.text = "VESPERA PORT"
	title_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title_lbl.add_theme_color_override("font_color", NoirTheme.ACCENT_CYAN)
	title_lbl.add_theme_font_size_override("font_size", 36)
	tv.add_child(title_lbl)

	var sub: Label = Label.new()
	sub.text = "SALTLINE VICE  ·  NIGHTJAR SYSTEMS  ·  GREYBOX BUILD"
	sub.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	sub.add_theme_color_override("font_color", NoirTheme.TEXT_MUTED)
	sub.add_theme_font_size_override("font_size", 11)
	tv.add_child(sub)

	var play_btn: Button = Button.new()
	play_btn.text = "NEW RUN"
	play_btn.custom_minimum_size = Vector2(0, 44)
	NoirTheme.style_button(play_btn, NoirTheme.ACCENT_CYAN)
	play_btn.pressed.connect(func() -> void:
		visible = false
		game_started.emit(false)
	)
	tv.add_child(play_btn)

	_continue_btn = Button.new()
	_continue_btn.text = "CONTINUE (SLOT 1)"
	_continue_btn.custom_minimum_size = Vector2(0, 42)
	NoirTheme.style_button(_continue_btn, NoirTheme.ACCENT_AMBER)
	_continue_btn.pressed.connect(func() -> void:
		visible = false
		game_started.emit(true)
	)
	tv.add_child(_continue_btn)

	var quit_btn: Button = Button.new()
	quit_btn.text = "QUIT"
	quit_btn.custom_minimum_size = Vector2(0, 38)
	NoirTheme.style_button(quit_btn, NoirTheme.ACCENT_RED)
	quit_btn.pressed.connect(func() -> void:
		get_tree().quit()
	)
	tv.add_child(quit_btn)
