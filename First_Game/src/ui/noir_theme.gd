class_name NoirTheme
extends RefCounted
## Shared pure-GDScript StyleBoxFlat theme factory for Vespera Port's noir-tactical UI.
## Zero external image assets required.

const BG_OBSIDIAN: Color = Color(0.032, 0.044, 0.062, 0.94)
const BG_PANEL: Color = Color(0.055, 0.075, 0.105, 0.92)
const BG_INPUT: Color = Color(0.025, 0.035, 0.052, 0.98)
const BORDER_DIM: Color = Color(0.18, 0.30, 0.38, 0.72)
const ACCENT_CYAN: Color = Color(0.22, 0.92, 0.84, 1.0)
const ACCENT_AMBER: Color = Color(0.98, 0.72, 0.24, 1.0)
const ACCENT_RED: Color = Color(0.95, 0.26, 0.32, 1.0)
const ACCENT_GREEN: Color = Color(0.26, 0.92, 0.56, 1.0)
const TEXT_PRIMARY: Color = Color(0.88, 0.95, 0.98, 1.0)
const TEXT_MUTED: Color = Color(0.54, 0.66, 0.74, 1.0)


static func make_panel(bg: Color = BG_PANEL, border: Color = BORDER_DIM, radius: int = 6, border_w: int = 1, pad_x: int = 12, pad_y: int = 8) -> StyleBoxFlat:
	var sb: StyleBoxFlat = StyleBoxFlat.new()
	sb.bg_color = bg
	sb.border_color = border
	sb.set_border_width_all(border_w)
	sb.set_corner_radius_all(radius)
	sb.content_margin_left = pad_x
	sb.content_margin_right = pad_x
	sb.content_margin_top = pad_y
	sb.content_margin_bottom = pad_y
	return sb


static func style_button(btn: Button, accent: Color = ACCENT_CYAN, bg: Color = Color(0.07, 0.10, 0.14, 0.95)) -> void:
	var normal: StyleBoxFlat = make_panel(bg, Color(accent.r, accent.g, accent.b, 0.35), 4, 1, 10, 6)
	var hover: StyleBoxFlat = make_panel(Color(accent.r * 0.18, accent.g * 0.18, accent.b * 0.20, 0.98), accent, 4, 1, 10, 6)
	var pressed: StyleBoxFlat = make_panel(Color(accent.r * 0.28, accent.g * 0.28, accent.b * 0.30, 1.0), accent, 4, 2, 10, 6)
	var disabled_sb: StyleBoxFlat = make_panel(Color(0.05, 0.06, 0.08, 0.55), Color(0.18, 0.20, 0.24, 0.4), 4, 1, 10, 6)
	btn.add_theme_stylebox_override("normal", normal)
	btn.add_theme_stylebox_override("hover", hover)
	btn.add_theme_stylebox_override("pressed", pressed)
	btn.add_theme_stylebox_override("focus", hover)
	btn.add_theme_stylebox_override("disabled", disabled_sb)
	btn.add_theme_color_override("font_color", TEXT_PRIMARY)
	btn.add_theme_color_override("font_hover_color", Color.WHITE)
	btn.add_theme_color_override("font_pressed_color", accent)


static func style_input(input: LineEdit, accent: Color = ACCENT_CYAN) -> void:
	var normal: StyleBoxFlat = make_panel(BG_INPUT, BORDER_DIM, 4, 1, 10, 6)
	var focus: StyleBoxFlat = make_panel(BG_INPUT, accent, 4, 1, 10, 6)
	input.add_theme_stylebox_override("normal", normal)
	input.add_theme_stylebox_override("focus", focus)
	input.add_theme_color_override("font_color", ACCENT_CYAN)
	input.add_theme_color_override("font_placeholder_color", Color(0.36, 0.48, 0.56, 0.9))
	input.add_theme_color_override("caret_color", ACCENT_CYAN)


static func style_progress_bar(bar: ProgressBar, fill_color: Color, bg_color: Color = Color(0.04, 0.06, 0.08, 0.95)) -> void:
	var bg: StyleBoxFlat = make_panel(bg_color, BORDER_DIM, 2, 1, 0, 0)
	var fg: StyleBoxFlat = StyleBoxFlat.new()
	fg.bg_color = fill_color
	fg.set_corner_radius_all(2)
	bar.add_theme_stylebox_override("background", bg)
	bar.add_theme_stylebox_override("fill", fg)
	bar.show_percentage = false
