class_name HeatResponderAI
extends HeatResponderBase
## Tier 1 (Local PD) & Tier 2 (Cyber Task Force) responder implementing HeatResponderBase.
## Simple cover/pursuit AI with LOS detection, tactical bursts, CCTV tagging, and close arrest.

signal responder_defeated(tier: int)

@export var tier: int = 1
@export var max_hp: float = 80.0
@export var sight_range: float = 28.0
@export var arrest_range: float = 2.6
@export var patrol_points: PackedVector3Array = PackedVector3Array()

var hp: float = 80.0
var is_tagged_by_cctv: bool = false
var target_player: PlayerController = null
var _patrol_idx: int = 0
var _fire_timer: float = 1.2
var _mesh: MeshInstance3D = null
var _alerted: bool = false
var _order_mode: StringName = &"patrol"


func _ready() -> void:
	hp = max_hp
	_build_visual()


func _build_visual() -> void:
	if get_node_or_null("Collision") == null:
		var col: CollisionShape3D = CollisionShape3D.new()
		col.name = "Collision"
		var cap: CapsuleShape3D = CapsuleShape3D.new()
		cap.radius = 0.36
		cap.height = 1.78
		col.shape = cap
		col.position = Vector3(0.0, 0.89, 0.0)
		add_child(col)
	if get_node_or_null("Visual") == null:
		_mesh = MeshInstance3D.new()
		_mesh.name = "Visual"
		var cm: CapsuleMesh = CapsuleMesh.new()
		cm.radius = 0.35
		cm.height = 1.76
		var mat: StandardMaterial3D = StandardMaterial3D.new()
		match tier:
			1: mat.albedo_color = Color(0.18, 0.36, 0.82) # Local PD
			2: mat.albedo_color = Color(0.85, 0.52, 0.14) # Cyber Task Force
			3: mat.albedo_color = Color(0.82, 0.14, 0.18) # Syndicate Hit Squad
			4: mat.albedo_color = Color(0.12, 0.13, 0.16) # Joint Task Force SWAT
			_: mat.albedo_color = Color(0.92, 0.92, 0.96) # Federal Raid
		cm.material = mat
		_mesh.mesh = cm
		_mesh.position = Vector3(0.0, 0.88, 0.0)
		add_child(_mesh)


func get_heat_tier() -> int:
	return tier


func assign_squad_order(order: Dictionary) -> void:
	_order_mode = StringName(str(order.get("mode", "patrol")))
	if order.has("target") and order["target"] is PlayerController:
		target_player = order["target"]
	if bool(order.get("alert", false)):
		_alerted = true
	return


func set_cctv_tagged(tagged: bool) -> void:
	is_tagged_by_cctv = tagged
	if _mesh != null and _mesh.mesh != null and _mesh.mesh.surface_get_material(0) is StandardMaterial3D:
		var mat: StandardMaterial3D = _mesh.mesh.surface_get_material(0)
		mat.emission_enabled = tagged
		mat.emission = Color(0.1, 0.95, 0.95)


func apply_damage(amount: float) -> void:
	hp = maxf(0.0, hp - amount)
	_alerted = true
	if hp <= 0.0:
		responder_defeated.emit(tier)
		HeatManager.add_heat(14.0, HeatManager.HeatVector.STREET_VIOLENCE)
		queue_free()


func _physics_process(delta: float) -> void:
	if GameState.mode == GameState.GameMode.INTERROGATION:
		return
	var active_chase: bool = _alerted or HeatManager.current_tier >= tier
	if active_chase and target_player != null and target_player.active_control:
		var dist: float = global_position.distance_to(target_player.global_position)
		if dist <= arrest_range and tier <= 2:
			EventBus.arrest_triggered.emit({"reason": "cornered_by_tier_%d" % tier, "tier": tier})
			return
		var to_player: Vector3 = (target_player.global_position - global_position)
		to_player.y = 0.0
		if dist > 6.5:
			var move_dir: Vector3 = to_player.normalized()
			velocity.x = move_dir.x * 3.4
			velocity.z = move_dir.z * 3.4
			look_at(Vector3(target_player.global_position.x, global_position.y, target_player.global_position.z), Vector3.UP)
		else:
			velocity.x = 0.0
			velocity.z = 0.0
		_fire_timer -= delta
		if _fire_timer <= 0.0 and dist <= sight_range and _has_los_to_player():
			_fire_timer = 1.15 if tier == 1 else 0.85
			target_player.apply_damage(24.0 if tier == 1 else 28.0, self)
	elif not patrol_points.is_empty():
		var goal: Vector3 = patrol_points[_patrol_idx]
		var diff: Vector3 = goal - global_position
		diff.y = 0.0
		if diff.length() < 0.8:
			_patrol_idx = (_patrol_idx + 1) % patrol_points.size()
		else:
			var dir: Vector3 = diff.normalized()
			velocity.x = dir.x * 1.9
			velocity.z = dir.z * 1.9
			look_at(Vector3(goal.x, global_position.y, goal.z), Vector3.UP)
	velocity.y = 0.0 if is_on_floor() else velocity.y - 18.0 * delta
	move_and_slide()


func _has_los_to_player() -> bool:
	if target_player == null:
		return false
	var space: PhysicsDirectSpaceState3D = get_world_3d().direct_space_state
	var q: PhysicsRayQueryParameters3D = PhysicsRayQueryParameters3D.create(
		global_position + Vector3.UP * 1.4,
		target_player.global_position + Vector3.UP * 1.2
	)
	q.exclude = [get_rid()]
	var hit: Dictionary = space.intersect_ray(q)
	return hit.is_empty() or hit.get("collider") == target_player
