class_name AmbientCrowdManager
extends Node3D
## Pooled ambient pedestrian & Velvet Circuit club-queue crowd (24 rigs, budget-safe).
## States: COMMUTE, CLUB_QUEUE, FLEE_GUNFIRE.

const CROWD_COUNT: int = 24
const FLEE_RADIUS: float = 34.0

var agents: Array[Dictionary] = []
var _player: PlayerController = null


func setup(player_ref: PlayerController) -> void:
	_player = player_ref
	if _player != null:
		_player.shot_fired.connect(_on_gunfire)
	_spawn_pool()


func _spawn_pool() -> void:
	var coat_colors: Array[Color] = [
		Color(0.14, 0.16, 0.22),
		Color(0.26, 0.18, 0.18),
		Color(0.16, 0.24, 0.22),
		Color(0.28, 0.26, 0.22),
		Color(0.32, 0.14, 0.26),
	]
	for i: int in range(CROWD_COUNT):
		var body: Node3D = Node3D.new()
		body.name = "Ped_%02d" % i

		var mesh: MeshInstance3D = MeshInstance3D.new()
		var cm: CapsuleMesh = CapsuleMesh.new()
		cm.radius = 0.26
		cm.height = 1.62
		var mat: StandardMaterial3D = StandardMaterial3D.new()
		mat.albedo_color = coat_colors[i % coat_colors.size()]
		mat.roughness = 0.62
		cm.material = mat
		mesh.mesh = cm
		mesh.position = Vector3(0.0, 0.81, 0.0)
		body.add_child(mesh)

		var is_club: bool = i < 6
		var start_pos: Vector3
		var wp_a: Vector3
		var wp_b: Vector3
		if is_club:
			start_pos = Vector3(31.0 + (i % 3) * 1.4, 0.16, -6.0 + int(i / 3) * 1.3)
			wp_a = start_pos
			wp_b = start_pos + Vector3(0.0, 0.0, 0.8)
		else:
			var lane_z: float = -7.0 if (i % 2 == 0) else 20.0
			var start_x: float = -70.0 + float(i) * 6.0
			start_pos = Vector3(start_x, 0.0, lane_z)
			wp_a = Vector3(-78.0, 0.0, lane_z)
			wp_b = Vector3(78.0, 0.0, lane_z)

		body.position = start_pos
		add_child(body)
		agents.append({
			"node": body,
			"state": &"club_queue" if is_club else &"commute",
			"target": wp_b,
			"wp_a": wp_a,
			"wp_b": wp_b,
			"speed": 1.35 + float(i % 4) * 0.22,
			"flee_timer": 0.0,
			"flee_dir": Vector3.ZERO,
		})


func _on_gunfire(hit_pos: Vector3, _hit_enemy: bool) -> void:
	var witnessed: int = 0
	for a: Dictionary in agents:
		var node: Node3D = a["node"]
		var d: float = node.position.distance_to(hit_pos)
		if d <= FLEE_RADIUS:
			var away: Vector3 = (node.position - hit_pos)
			away.y = 0.0
			a["flee_dir"] = away.normalized() if away.length_squared() > 0.01 else Vector3.RIGHT
			a["flee_timer"] = 8.0
			a["state"] = &"flee"
			witnessed += 1
	if witnessed > 0:
		HeatManager.add_heat(minf(8.0, witnessed * 1.2), HeatManager.HeatVector.WITNESS_REPORT)


func _physics_process(delta: float) -> void:
	for a: Dictionary in agents:
		var node: Node3D = a["node"]
		var st: StringName = a["state"]
		if st == &"flee":
			a["flee_timer"] = maxf(0.0, float(a["flee_timer"]) - delta)
			var fdir: Vector3 = a["flee_dir"]
			node.position += fdir * 5.2 * delta
			node.position.x = clampf(node.position.x, -92.0, 92.0)
			node.position.z = clampf(node.position.z, -92.0, 92.0)
			if float(a["flee_timer"]) <= 0.0:
				a["state"] = &"commute"
		elif st == &"commute":
			var target: Vector3 = a["target"]
			var diff: Vector3 = target - node.position
			diff.y = 0.0
			if diff.length() < 1.2:
				a["target"] = a["wp_a"] if target.distance_to(a["wp_b"]) < 0.5 else a["wp_b"]
			else:
				var dir: Vector3 = diff.normalized()
				node.position += dir * float(a["speed"]) * delta
				node.rotation.y = atan2(-dir.x, -dir.z)
