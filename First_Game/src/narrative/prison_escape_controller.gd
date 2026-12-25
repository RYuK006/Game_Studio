class_name PrisonEscapeController
extends Node3D
## Playable compact Civic Spire Holding Cell enclosure (Hold Out arc).
## Built north of Saltline Vice at (0, 0, -56) with cell breaker + exit back to street at Heat T4.

signal escaped_to_street()

var cell_spawn: Vector3 = Vector3(0.0, 0.25, -56.0)
var _door_body: StaticBody3D = null
var _door_open: bool = false


func build(on_prop: Callable) -> void:
	var wall_mat: StandardMaterial3D = Phase1GreyboxBuilder.make_mat(Color(0.16, 0.17, 0.19), 0.80, 0.05)
	var steel_mat: StandardMaterial3D = Phase1GreyboxBuilder.make_mat(Color(0.24, 0.27, 0.30), 0.42, 0.72)

	# Concrete holding bay box (12x4x10 m) centered at (0, 0, -56)
	Phase1GreyboxBuilder.add_box(self, "CellBack", Vector3(0.0, 2.0, -61.0), Vector3(12.0, 4.0, 0.5), wall_mat)
	Phase1GreyboxBuilder.add_box(self, "CellLeft", Vector3(-6.0, 2.0, -56.0), Vector3(0.5, 4.0, 10.0), wall_mat)
	Phase1GreyboxBuilder.add_box(self, "CellRight", Vector3(6.0, 2.0, -56.0), Vector3(0.5, 4.0, 10.0), wall_mat)
	Phase1GreyboxBuilder.add_box(self, "CellRoof", Vector3(0.0, 4.1, -56.0), Vector3(12.4, 0.3, 10.4), wall_mat)
	Phase1GreyboxBuilder.add_box(self, "CellFrontL", Vector3(-3.8, 2.0, -51.0), Vector3(4.4, 4.0, 0.5), wall_mat)
	Phase1GreyboxBuilder.add_box(self, "CellFrontR", Vector3(3.8, 2.0, -51.0), Vector3(4.4, 4.0, 0.5), wall_mat)

	_door_body = Phase1GreyboxBuilder.add_box(self, "CellDoor", Vector3(0.0, 1.8, -51.0), Vector3(3.2, 3.6, 0.25), steel_mat) as StaticBody3D

	var cell_light: OmniLight3D = OmniLight3D.new()
	cell_light.position = Vector3(0.0, 3.4, -56.0)
	cell_light.light_color = Color(0.85, 0.90, 0.98)
	cell_light.light_energy = 1.9
	cell_light.omni_range = 12.0
	add_child(cell_light)

	Phase1GreyboxBuilder.add_interactable_prop(
		self,
		&"cell_breaker",
		"Short Cell Door Breaker (Unlock Exit)",
		Vector3(-4.2, 0.0, -53.2),
		Color(0.95, 0.72, 0.18),
		on_prop
	)
	Phase1GreyboxBuilder.add_interactable_prop(
		self,
		&"cell_exit",
		"Slip Out to Saltline Alley (Heat T4)",
		Vector3(0.0, 0.0, -52.5),
		Color(0.28, 0.95, 0.72),
		on_prop
	)
	Phase1GreyboxBuilder.add_interactable_prop(
		self,
		&"evidence_lockup_crate",
		"Reclaim Seized Cold Wallet (Evidence Lockup)",
		Vector3(4.0, 0.0, -56.0),
		Color(0.26, 0.92, 0.56),
		on_prop
	)


func begin_escape(player: PlayerController) -> void:
	_door_open = false
	if _door_body != null:
		_door_body.position = Vector3(0.0, 1.8, -51.0)
		_door_body.collision_layer = 1
	player.restore_health()
	player.global_position = cell_spawn
	GameState.transition_mode(GameState.GameMode.ESCAPE_ARC)


func unlock_door() -> void:
	if _door_open:
		return
	_door_open = true
	if _door_body != null:
		_door_body.position = Vector3(3.0, 1.8, -51.0)
		_door_body.collision_layer = 0


func try_exit(player: PlayerController) -> bool:
	if not _door_open:
		return false
	player.global_position = Vector3(0.0, 0.25, -14.5)
	HeatManager.heat_score = 80.0 # Tier 4 escape heat
	HeatManager.decay_step(0.0)
	GameState.transition_mode(GameState.GameMode.FREE_ROAM)
	escaped_to_street.emit()
	return true
