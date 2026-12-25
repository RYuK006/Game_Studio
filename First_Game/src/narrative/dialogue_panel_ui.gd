class_name DialoguePanelUI
extends Control
## Styled NoirTheme branching dialogue card supporting [LEVERAGE: ...] intel unlocks.

signal choice_selected(choice_id: StringName)
signal dialogue_closed()

var _speaker_label: Label = null
var _meta_label: Label = null
var _body_label: Label = null
var _choices_box: VBoxContainer = null


func _ready() -> void:
	visible = false
	set_anchors_preset(Control.PRESET_FULL_RECT)
	_build_ui()


func _build_ui() -> void:
	var dim: ColorRect = ColorRect.new()
	dim.color = Color(0.01, 0.015, 0.025, 0.45)
	dim.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(dim)

	var margin: MarginContainer = MarginContainer.new()
	margin.set_anchors_preset(Control.PRESET_BOTTOM_WIDE)
	margin.position = Vector2(0, -290)
	margin.custom_minimum_size = Vector2(0, 270)
	margin.add_theme_constant_override("margin_left", 140)
	margin.add_theme_constant_override("margin_right", 140)
	margin.add_theme_constant_override("margin_bottom", 24)
	add_child(margin)

	var card: PanelContainer = PanelContainer.new()
	card.add_theme_stylebox_override("panel", NoirTheme.make_panel(NoirTheme.BG_OBSIDIAN, NoirTheme.ACCENT_CYAN, 8, 2, 22, 16))
	margin.add_child(card)

	var vbox: VBoxContainer = VBoxContainer.new()
	vbox.add_theme_constant_override("separation", 8)
	card.add_child(vbox)

	var head: HBoxContainer = HBoxContainer.new()
	head.add_theme_constant_override("separation", 12)
	vbox.add_child(head)

	_speaker_label = Label.new()
	_speaker_label.add_theme_font_size_override("font_size", 18)
	_speaker_label.add_theme_color_override("font_color", NoirTheme.ACCENT_CYAN)
	head.add_child(_speaker_label)

	_meta_label = Label.new()
	_meta_label.add_theme_font_size_override("font_size", 12)
	_meta_label.add_theme_color_override("font_color", NoirTheme.TEXT_MUTED)
	head.add_child(_meta_label)

	_body_label = Label.new()
	_body_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_body_label.add_theme_color_override("font_color", NoirTheme.TEXT_PRIMARY)
	vbox.add_child(_body_label)

	_choices_box = VBoxContainer.new()
	_choices_box.add_theme_constant_override("separation", 5)
	vbox.add_child(_choices_box)


## Opens a dialogue card. Each choice dict: {id, text, required_flag (optional), accent (optional)}.
func open_dialogue(speaker: String, meta: String, line: String, choices: Array[Dictionary]) -> void:
	_speaker_label.text = speaker
	_meta_label.text = meta
	_body_label.text = line
	for child: Node in _choices_box.get_children():
		child.queue_free()
	for c: Dictionary in choices:
		var req: String = str(c.get("required_flag", ""))
		var unlocked: bool = req == "" or bool(GameState.get_flag(StringName(req), false))
		var btn: Button = Button.new()
		var txt: String = str(c.get("text", "Continue"))
		btn.text = txt if unlocked else "[LOCKED — requires %s]  %s" % [req, txt]
		btn.disabled = not unlocked
		btn.alignment = HORIZONTAL_ALIGNMENT_LEFT
		btn.custom_minimum_size = Vector2(0, 36)
		var accent: Color = c.get("accent", NoirTheme.ACCENT_AMBER if req != "" else NoirTheme.ACCENT_CYAN)
		NoirTheme.style_button(btn, accent)
		var cid: StringName = StringName(str(c.get("id", "close")))
		btn.pressed.connect(func() -> void:
			visible = false
			choice_selected.emit(cid)
			dialogue_closed.emit()
		)
		_choices_box.add_child(btn)
	visible = true
	GameState.transition_mode(GameState.GameMode.DIALOGUE)
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
