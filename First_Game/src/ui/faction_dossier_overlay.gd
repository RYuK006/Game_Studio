class_name FactionDossierOverlay
extends Control
## Styled NoirTheme dossier overlay ([M]) displaying 5 factions, Evidence Lockup, and Save/Load.

signal close_requested()
signal toast_requested(msg: String)
signal finale_requested()
signal fast_travel_requested(ward_id: StringName)

var _factions: FactionTracker = null
var _rows_box: VBoxContainer = null
var _vault_label: Label = null


func _ready() -> void:
	visible = false
	set_anchors_preset(Control.PRESET_FULL_RECT)
	_build_ui()


func setup(tracker: FactionTracker) -> void:
	_factions = tracker


func toggle_dossier() -> void:
	if visible:
		visible = false
		close_requested.emit()
	else:
		refresh()
		visible = true
		Input.mouse_mode = Input.MOUSE_MODE_VISIBLE


func _build_ui() -> void:
	var dim: ColorRect = ColorRect.new()
	dim.color = Color(0.01, 0.015, 0.025, 0.78)
	dim.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(dim)

	var center: CenterContainer = CenterContainer.new()
	center.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(center)

	var card: PanelContainer = PanelContainer.new()
	card.custom_minimum_size = Vector2(640, 0)
	card.add_theme_stylebox_override("panel", NoirTheme.make_panel(NoirTheme.BG_OBSIDIAN, NoirTheme.ACCENT_CYAN, 8, 2, 24, 18))
	center.add_child(card)

	var vbox: VBoxContainer = VBoxContainer.new()
	vbox.add_theme_constant_override("separation", 10)
	card.add_child(vbox)

	var title: Label = Label.new()
	title.text = "VESPERA PORT // SYNDICATE DOSSIER  [M]"
	title.add_theme_font_size_override("font_size", 18)
	title.add_theme_color_override("font_color", NoirTheme.ACCENT_CYAN)
	vbox.add_child(title)

	_rows_box = VBoxContainer.new()
	_rows_box.add_theme_constant_override("separation", 6)
	vbox.add_child(_rows_box)

	_vault_label = Label.new()
	_vault_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_vault_label.add_theme_color_override("font_color", NoirTheme.ACCENT_AMBER)
	vbox.add_child(_vault_label)

	var ft_row: HBoxContainer = HBoxContainer.new()
	ft_row.add_theme_constant_override("separation", 6)
	vbox.add_child(ft_row)
	var ft_wards: Array[Array] = [
		["SV", &"saltline_vice"],
		["B14", &"berth_14"],
		["GB", &"glass_basin"],
		["UG", &"undergrid"],
		["CS", &"civic_spire"],
		["BT", &"breakwater_terrace"],
	]
	for fw: Array in ft_wards:
		var fb: Button = Button.new()
		fb.text = str(fw[0])
		fb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		NoirTheme.style_button(fb, NoirTheme.ACCENT_AMBER)
		var wid: StringName = fw[1]
		fb.pressed.connect(func() -> void:
			visible = false
			fast_travel_requested.emit(wid)
		)
		ft_row.add_child(fb)

	var btn_row: HBoxContainer = HBoxContainer.new()
	btn_row.add_theme_constant_override("separation", 8)
	vbox.add_child(btn_row)

	var save_btn: Button = Button.new()
	save_btn.text = "QUICK SAVE (SLOT 1)"
	save_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	NoirTheme.style_button(save_btn, NoirTheme.ACCENT_GREEN)
	save_btn.pressed.connect(func() -> void:
		var err: Error = SaveSystem.save_slot(1)
		toast_requested.emit("Saved slot 1" if err == OK else "Save failed")
	)
	btn_row.add_child(save_btn)

	var load_btn: Button = Button.new()
	load_btn.text = "QUICK LOAD (SLOT 1)"
	load_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	NoirTheme.style_button(load_btn, NoirTheme.ACCENT_AMBER)
	load_btn.pressed.connect(func() -> void:
		var err: Error = SaveSystem.load_slot(1)
		refresh()
		toast_requested.emit("Loaded slot 1" if err == OK else "No save in slot 1")
	)
	btn_row.add_child(load_btn)

	var finale_btn: Button = Button.new()
	finale_btn.text = "FINALE"
	NoirTheme.style_button(finale_btn, NoirTheme.ACCENT_CYAN)
	finale_btn.pressed.connect(func() -> void:
		visible = false
		finale_requested.emit()
	)
	btn_row.add_child(finale_btn)

	var close_btn: Button = Button.new()
	close_btn.text = "CLOSE [M]"
	NoirTheme.style_button(close_btn, NoirTheme.ACCENT_RED)
	close_btn.pressed.connect(func() -> void:
		visible = false
		close_requested.emit()
	)
	btn_row.add_child(close_btn)


func refresh() -> void:
	if _rows_box == null or _factions == null:
		return
	for ch: Node in _rows_box.get_children():
		ch.queue_free()
	var labels: Dictionary = {
		"pelagic_cartel": "PELAGIC CARTEL",
		"aurelia_offshore": "AURELIA OFFSHORE",
		"jctf": "JCTF TASK FORCE",
		"null_meridian": "NULL-MERIDIAN",
		"nightlife_brokers": "NIGHTLIFE BROKERS",
	}
	for fid: StringName in FactionTracker.FACTION_IDS:
		var key: String = String(fid)
		var tr_val: int = _factions.get_trust(fid)
		var lv_val: int = _factions.get_leverage(fid)
		var row: HBoxContainer = HBoxContainer.new()
		row.add_theme_constant_override("separation", 10)
		var nm: Label = Label.new()
		nm.text = str(labels.get(key, key))
		nm.custom_minimum_size = Vector2(180, 0)
		nm.add_theme_color_override("font_color", NoirTheme.TEXT_PRIMARY)
		row.add_child(nm)

		var tl: Label = Label.new()
		tl.text = "TRUST %+d" % tr_val
		tl.custom_minimum_size = Vector2(100, 0)
		tl.add_theme_color_override("font_color", NoirTheme.ACCENT_GREEN if tr_val >= 0 else NoirTheme.ACCENT_RED)
		row.add_child(tl)

		var bar: ProgressBar = ProgressBar.new()
		bar.custom_minimum_size = Vector2(190, 10)
		bar.value = lv_val
		NoirTheme.style_progress_bar(bar, NoirTheme.ACCENT_AMBER)
		row.add_child(bar)

		var lv: Label = Label.new()
		lv.text = "LEV %d" % lv_val
		lv.add_theme_color_override("font_color", NoirTheme.ACCENT_AMBER)
		row.add_child(lv)
		_rows_box.add_child(row)

	var lockup_total: float = float(LedgerService.evidence_lockup.get("safehouse_drive", 0.0))
	_vault_label.text = "COLD WALLET: %.0f  |  EVIDENCE LOCKUP (SEIZED): %.0f" % [
		float(LedgerService.cold_wallets.get("safehouse_drive", 0.0)),
		lockup_total,
	]
