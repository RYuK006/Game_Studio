class_name TrafficManager
extends Node3D
## Lightweight kinematic road traffic loop (6 noir vehicles with headlights/taillights).
## Brakes cleanly near the player or coupe to avoid physics jitter on RTX 3050 6 GB.

var cars: Array[Dictionary] = []
var _player: PlayerController = null
var _hero_car: VehicleRig3D = null


func setup(player_ref: PlayerController, hero_car_ref: VehicleRig3D) -> void:
	_player = player_ref
	_hero_car = hero_car_ref
	_spawn_traffic()


func _spawn_traffic() -> void:
	var paints: Array[Color] = [
		Color(0.08, 0.09, 0.12),
		Color(0.24, 0.08, 0.10),
		Color(0.16, 0.18, 0.22),
		Color(0.10, 0.16, 0.18),
		Color(0.32, 0.26, 0.16),
		Color(0.22, 0.22, 0.25),
	]
	var hl_mat: StandardMaterial3D = StandardMaterial3D.new()
	hl_mat.albedo_color = Color(0.95, 0.96, 1.0)
	hl_mat.emission_enabled = true
	hl_mat.emission = Color(0.92, 0.95, 1.0)
	hl_mat.emission_energy_multiplier = 2.6

	var tl_mat: StandardMaterial3D = StandardMaterial3D.new()
	tl_mat.albedo_color = Color(0.95, 0.14, 0.20)
	tl_mat.emission_enabled = true
	tl_mat.emission = Color(0.95, 0.12, 0.18)
	tl_mat.emission_energy_multiplier = 2.2

	# 3 cars running E/W along z=2.5 and z=9.5, 3 running N/S along x=-3.5 and x=3.5
	var lanes: Array[Dictionary] = [
		{"axis": "x", "fixed": 2.5, "dir": 1.0, "pos": -70.0, "speed": 9.5},
		{"axis": "x", "fixed": 9.5, "dir": -1.0, "pos": 60.0, "speed": 8.8},
		{"axis": "x", "fixed": 9.5, "dir": -1.0, "pos": -10.0, "speed": 10.2},
		{"axis": "z", "fixed": -4.0, "dir": 1.0, "pos": -68.0, "speed": 9.0},
		{"axis": "z", "fixed": 4.0, "dir": -1.0, "pos": 72.0, "speed": 9.6},
		{"axis": "z", "fixed": -4.0, "dir": 1.0, "pos": 35.0, "speed": 8.4},
	]
	for i: int in range(lanes.size()):
		var cfg: Dictionary = lanes[i]
		var body: StaticBody3D = StaticBody3D.new()
		body.name = "TrafficCar_%02d" % i
		var col: CollisionShape3D = CollisionShape3D.new()
		var bs: BoxShape3D = BoxShape3D.new()
		bs.size = Vector3(1.85, 1.35, 4.35)
		col.shape = bs
		col.position = Vector3(0.0, 0.68, 0.0)
		body.add_child(col)

		var hull: MeshInstance3D = MeshInstance3D.new()
		var hm: BoxMesh = BoxMesh.new()
		hm.size = Vector3(1.85, 0.72, 4.35)
		var pmat: StandardMaterial3D = StandardMaterial3D.new()
		pmat.albedo_color = paints[i % paints.size()]
		pmat.metallic = 0.72
		pmat.roughness = 0.28
		hm.material = pmat
		hull.mesh = hm
		hull.position = Vector3(0.0, 0.56, 0.0)
		body.add_child(hull)

		var cab: MeshInstance3D = MeshInstance3D.new()
		var cm: BoxMesh = BoxMesh.new()
		cm.size = Vector3(1.52, 0.54, 2.0)
		var cmat: StandardMaterial3D = StandardMaterial3D.new()
		cmat.albedo_color = Color(0.04, 0.05, 0.08)
		cmat.roughness = 0.14
		cm.material = cmat
		cab.mesh = cm
		cab.position = Vector3(0.0, 1.16, 0.15)
		body.add_child(cab)

		for sx: float in [-0.62, 0.62]:
			var hl: MeshInstance3D = MeshInstance3D.new()
			var hb: BoxMesh = BoxMesh.new()
			hb.size = Vector3(0.32, 0.12, 0.08)
			hb.material = hl_mat
			hl.mesh = hb
			hl.position = Vector3(sx, 0.58, -2.18)
			body.add_child(hl)

			var tl: MeshInstance3D = MeshInstance3D.new()
			var tb: BoxMesh = BoxMesh.new()
			tb.size = Vector3(0.36, 0.12, 0.08)
			tb.material = tl_mat
			tl.mesh = tb
			tl.position = Vector3(sx, 0.60, 2.18)
			body.add_child(tl)

		if cfg["axis"] == "x":
			body.position = Vector3(float(cfg["pos"]), 0.0, float(cfg["fixed"]))
			body.rotation.y = -PI * 0.5 if float(cfg["dir"]) > 0.0 else PI * 0.5
		else:
			body.position = Vector3(float(cfg["fixed"]), 0.0, float(cfg["pos"]))
			body.rotation.y = PI if float(cfg["dir"]) > 0.0 else 0.0

		add_child(body)
		cars.append({
			"node": body,
			"axis": cfg["axis"],
			"dir": float(cfg["dir"]),
			"speed": float(cfg["speed"]),
		})


func _physics_process(delta: float) -> void:
	for c: Dictionary in cars:
		var node: Node3D = c["node"]
		var fwd: Vector3 = -node.global_basis.z
		var blocked: bool = false
		if _hero_car != null and _is_ahead(node.global_position, fwd, _hero_car.global_position, 8.5):
			blocked = true
		elif _player != null and _player.active_control and _is_ahead(node.global_position, fwd, _player.global_position, 7.0):
			blocked = true
		if blocked:
			continue
		var step: float = float(c["speed"]) * float(c["dir"]) * delta
		if c["axis"] == "x":
			node.position.x += step
			if node.position.x > 88.0:
				node.position.x = -88.0
			elif node.position.x < -88.0:
				node.position.x = 88.0
		else:
			node.position.z += step
			if node.position.z > 88.0:
				node.position.z = -88.0
			elif node.position.z < -88.0:
				node.position.z = 88.0


func _is_ahead(origin: Vector3, fwd: Vector3, target: Vector3, max_dist: float) -> bool:
	var to_t: Vector3 = target - origin
	to_t.y = 0.0
	var d: float = to_t.length()
	if d > max_dist or d < 0.1:
		return false
	return fwd.dot(to_t / d) > 0.72
