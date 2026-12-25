class_name CaptureArcController
extends Control
## Non-reload Capture / Asset Seizure / Interrogation / Plea-Deal stub UI (Phase 1).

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
	bg.color = Color(0.02, 0.025, 0.04, 0.92)
	bg.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(bg)

	var vbox: VBoxContainer = VBoxContainer.new()
	vbox.set_anchors_preset(Control.PRESET_CENTER)
	vbox.custom_minimum_size = Vector2(560, 260)
	vbox.position = Vector2(-280, -130)
	vbox.add_theme_constant_override("separation", 12)
	add_child(vbox)

	var title: Label = Label.new()
	title.text = "CIVIC SPIRE — INTERROGATION WING (CAPTURE ARC)"
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.add_theme_color_override("font_color", Color(0.95, 0.35, 0.35))
	vbox.add_child(title)

	_summary_label = Label.new()
	_summary_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	vbox.add_child(_summary_label)

	var b_hold: Button = Button.new()
	b_hold.text = "1. Hold Out (Stay Silent -> Holding Lockup / Escape Arc Flag)"
	b_hold.pressed.connect(func() -> void: resolve(&"hold_out"))
	vbox.add_child(b_hold)

	var b_plea: Button = Button.new()
	b_plea.text = "2. Take Plea Deal (Heat -> T0, Informant Flag Active)"
	b_plea.pressed.connect(func() -> void: resolve(&"plea_deal"))
	vbox.add_child(b_plea)

	var b_bribe: Button = Button.new()
	b_bribe.text = "3. Bribe Out (Cost: 500 VSP-Fiat, Heat -> T1)"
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
	_summary_label.text = "Detained (%s). Hot Ledger FROZEN. Onsite assets audited: %s. Choose your response — no instant reload:" % [
		reason,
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
