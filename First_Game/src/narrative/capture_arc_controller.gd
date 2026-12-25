class_name CaptureArcController
extends Control
## Styled Civic Spire Interrogation dossier UI (non-reload Capture Arc).

signal resolution_complete(outcome: StringName)

var _summary_label: Label = null
var _seized_snapshot: Dictionary = {}


func _ready() -> void:
	visible = false
	set_anchors_preset(Control.PRESET_FULL_RECT)
	_build_ui()
	EventBus.arrest_triggered.connect(open_capture_arc)


func _build_ui() -> void:
	var bg: ColorRect = ColorRect.new()
	bg.color = Color(0.015, 0.018, 0.028, 0.90)
	bg.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(bg)

	var center: CenterContainer = CenterContainer.new()
	center.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(center)

	var card: PanelContainer = PanelContainer.new()
	card.custom_minimum_size = Vector2(620, 0)
	card.add_theme_stylebox_override("panel", NoirTheme.make_panel(NoirTheme.BG_OBSIDIAN, NoirTheme.ACCENT_RED, 8, 2, 26, 22))
	center.add_child(card)

	var vbox: VBoxContainer = VBoxContainer.new()
	vbox.add_theme_constant_override("separation", 12)
	card.add_child(vbox)

	var badge: Label = Label.new()
	badge.text = "CASE FILE // VP-4418  ·  DETAINED"
	badge.add_theme_font_size_override("font_size", 11)
	badge.add_theme_color_override("font_color", NoirTheme.ACCENT_RED)
	vbox.add_child(badge)

	var title: Label = Label.new()
	title.text = "CIVIC SPIRE — INTERROGATION WING"
	title.add_theme_font_size_override("font_size", 22)
	title.add_theme_color_override("font_color", NoirTheme.TEXT_PRIMARY)
	vbox.add_child(title)

	var rule: ColorRect = ColorRect.new()
	rule.custom_minimum_size = Vector2(0, 2)
	rule.color = NoirTheme.ACCENT_RED * Color(1, 1, 1, 0.55)
	vbox.add_child(rule)

	_summary_label = Label.new()
	_summary_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_summary_label.add_theme_color_override("font_color", NoirTheme.TEXT_MUTED)
	vbox.add_child(_summary_label)

	var b_hold: Button = Button.new()
	b_hold.text = "  [1]  HOLD OUT  —  Stay silent (Queues Holding / Escape Arc)"
	b_hold.alignment = HORIZONTAL_ALIGNMENT_LEFT
	b_hold.custom_minimum_size = Vector2(0, 44)
	NoirTheme.style_button(b_hold, NoirTheme.ACCENT_RED)
	b_hold.pressed.connect(func() -> void: resolve(&"hold_out"))
	vbox.add_child(b_hold)

	var b_plea: Button = Button.new()
	b_plea.text = "  [2]  PLEA DEAL  —  Reset Heat to T0 (Activates Informant Flag)"
	b_plea.alignment = HORIZONTAL_ALIGNMENT_LEFT
	b_plea.custom_minimum_size = Vector2(0, 44)
	NoirTheme.style_button(b_plea, NoirTheme.ACCENT_AMBER)
	b_plea.pressed.connect(func() -> void: resolve(&"plea_deal"))
	vbox.add_child(b_plea)

	var b_bribe: Button = Button.new()
	b_bribe.text = "  [3]  BRIBE OUT  —  Pay 500 VSP-Fiat (Drops Heat to T1)"
	b_bribe.alignment = HORIZONTAL_ALIGNMENT_LEFT
	b_bribe.custom_minimum_size = Vector2(0, 44)
	NoirTheme.style_button(b_bribe, NoirTheme.ACCENT_CYAN)
	b_bribe.pressed.connect(func() -> void: resolve(&"bribe_out"))
	vbox.add_child(b_bribe)


func open_capture_arc(context: Dictionary) -> void:
	if GameState.mode == GameState.GameMode.INTERROGATION:
		return
	GameState.transition_mode(GameState.GameMode.INTERROGATION)
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	LedgerService.freeze_hot_ledger(true)
	_seized_snapshot = LedgerService.seize_location_assets(&"safehouse_drive")
	visible = true
	var reason: String = str(context.get("reason", "detained"))
	var exhibits: PackedStringArray = FactionTracker.build_interrogation_exhibits()
	_summary_label.text = "Status: %s. Hot Ledger frozen pending audit.\n%s\nCold-storage seizure: %s" % [
		reason,
		"\n".join(exhibits),
		JSON.stringify(_seized_snapshot),
	]


func resolve(outcome: StringName) -> void:
	if outcome == &"plea_deal":
		GameState.set_flag(&"plea_informant_active", true)
		HeatManager.heat_score = 0.0
		HeatManager.trace_exposure = 10.0
		HeatManager.add_paranoia(12.0, &"plea_pressure")
		LedgerService.freeze_hot_ledger(false)
	elif outcome == &"bribe_out":
		if LedgerService.spend_fiat(500.0):
			HeatManager.heat_score = 22.0
			HeatManager.trace_exposure = 25.0
			LedgerService.freeze_hot_ledger(false)
		else:
			GameState.set_flag(&"holding_escape_queued", true)
			HeatManager.heat_score = 60.0
	else:
		GameState.set_flag(&"holding_escape_queued", true)
		HeatManager.heat_score = 60.0
		HeatManager.add_paranoia(8.0, &"interrogation_holdout")
	HeatManager.decay_step(0.0)
	visible = false
	GameState.transition_mode(GameState.GameMode.FREE_ROAM)
	resolution_complete.emit(outcome)
