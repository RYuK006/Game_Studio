class_name NoirMinimap
extends Control
## Live 172x172 tactical radar HUD showing all 6 wards, player/coupe heading, and heat blips.

const MAP_WORLD_HALF_X: float = 280.0
const MAP_WORLD_HALF_Z: float = 240.0

var player_pos: Vector3 = Vector3.ZERO
var player_yaw: float = 0.0
var car_pos: Vector3 = Vector3.ZERO
var in_vehicle: bool = false
var responder_blips: Array[Dictionary] = []
var objective_pos: Vector3 = Vector3.ZERO
var show_objective: bool = false


static func world_to_radar(world_pos: Vector3, canvas_size: Vector2) -> Vector2:
	var nx: float = clampf((world_pos.x + MAP_WORLD_HALF_X) / (MAP_WORLD_HALF_X * 2.0), 0.0, 1.0)
	var nz: float = clampf((world_pos.z + MAP_WORLD_HALF_Z) / (MAP_WORLD_HALF_Z * 2.0), 0.0, 1.0)
	return Vector2(nx * canvas_size.x, nz * canvas_size.y)


func _ready() -> void:
	custom_minimum_size = Vector2(172, 172)
	size = Vector2(172, 172)
	mouse_filter = Control.MOUSE_FILTER_IGNORE


func update_radar(p_pos: Vector3, p_yaw: float, c_pos: Vector3, driving: bool, blips: Array[Dictionary], obj_pos: Vector3 = Vector3.ZERO, has_obj: bool = false) -> void:
	player_pos = p_pos
	player_yaw = p_yaw
	car_pos = c_pos
	in_vehicle = driving
	responder_blips = blips
	objective_pos = obj_pos
	show_objective = has_obj
	queue_redraw()


func _draw() -> void:
	draw_rect(Rect2(Vector2.ZERO, size), Color(0.025, 0.038, 0.056, 0.90), true)
	draw_rect(Rect2(Vector2.ZERO, size), Color(0.22, 0.92, 0.84, 0.45), false, 1.5)

	# 6 Ward footprints
	var wards: Array[Dictionary] = [
		{"r": Rect2(-100, -100, 200, 200), "c": Color(0.18, 0.34, 0.42, 0.38)}, # SV
		{"r": Rect2(-80, 100, 160, 100), "c": Color(0.55, 0.22, 0.16, 0.38)},   # B14
		{"r": Rect2(100, -55, 160, 110), "c": Color(0.28, 0.48, 0.65, 0.38)},   # GB
		{"r": Rect2(-260, -55, 160, 110), "c": Color(0.45, 0.20, 0.62, 0.38)},  # UG
		{"r": Rect2(-75, -220, 150, 110), "c": Color(0.18, 0.32, 0.62, 0.38)},  # CS
		{"r": Rect2(110, 100, 140, 100), "c": Color(0.62, 0.48, 0.18, 0.38)},   # BT
	]
	for w: Dictionary in wards:
		var wr: Rect2 = w["r"]
		var p0: Vector2 = world_to_radar(Vector3(wr.position.x, 0.0, wr.position.y), size)
		var p1: Vector2 = world_to_radar(Vector3(wr.end.x, 0.0, wr.end.y), size)
		draw_rect(Rect2(p0, p1 - p0), w["c"], true)
		draw_rect(Rect2(p0, p1 - p0), Color(0.55, 0.72, 0.84, 0.25), false, 1.0)

	# Coupe blip (amber)
	if not in_vehicle:
		var cp: Vector2 = world_to_radar(car_pos, size)
		draw_rect(Rect2(cp - Vector2(3, 3), Vector2(6, 6)), NoirTheme.ACCENT_AMBER, true)

	# Responder blips
	for b: Dictionary in responder_blips:
		var bp: Vector2 = world_to_radar(b["pos"], size)
		var col: Color = NoirTheme.ACCENT_CYAN if bool(b.get("tagged", false)) else (NoirTheme.ACCENT_RED if int(b.get("tier", 1)) >= 3 else Color(0.32, 0.62, 1.0))
		draw_circle(bp, 3.2, col)

	# Objective beacon diamond (white/cyan)
	if show_objective:
		var op: Vector2 = world_to_radar(objective_pos, size)
		var d_pts: PackedVector2Array = PackedVector2Array([
			op + Vector2(0, -5.5),
			op + Vector2(5.5, 0),
			op + Vector2(0, 5.5),
			op + Vector2(-5.5, 0),
		])
		draw_colored_polygon(d_pts, Color(0.95, 1.0, 0.98, 0.95))

	# Player position & heading arrow
	var pp: Vector2 = world_to_radar(player_pos, size)
	var fwd: Vector2 = Vector2(-sin(player_yaw), -cos(player_yaw))
	var right: Vector2 = Vector2(-fwd.y, fwd.x)
	var pts: PackedVector2Array = PackedVector2Array([
		pp + fwd * 6.5,
		pp - fwd * 4.0 + right * 4.0,
		pp - fwd * 4.0 - right * 4.0,
	])
	draw_colored_polygon(pts, NoirTheme.ACCENT_CYAN)
