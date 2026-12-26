class_name VehicleRig3D
extends RigidBody3D
## Custom 4-raycast RigidBody3D vehicle (ADR-002) porting fuji-drift math at 120 Hz substep.
## Sidesteps Godot Jolt VehicleBody3D freeze-NaN bugs by swapping to StaticBody3D proxy when parked.

signal driver_state_changed(occupied: bool)

@export var ride_height: float = 0.58
@export var spring_stiffness: float = 34.0
@export var spring_damping: float = 5.4
@export var surface_type: StringName = &"asphalt"
@export var wet_asphalt_factor: float = 0.22

var math: VehiclePhysicsMath = VehiclePhysicsMath.new()
var driver_active: bool = false
var is_parked: bool = false
var _spawn_transform: Transform3D
var _wheel_rays: Array[RayCast3D] = []
var _wheel_meshes: Array[MeshInstance3D] = []
var _parked_proxy: StaticBody3D = null
var _chase_pivot: Node3D = null
var _chase_cam: Camera3D = null
var _wheel_spin: float = 0.0
var _park_cycle_count: int = 0

const WHEEL_OFFSETS: Array[Vector3] = [
	Vector3(-0.88, 0.28, -1.33), # FL (-Z forward)
	Vector3(0.88, 0.28, -1.33),  # FR
	Vector3(-0.88, 0.28, 1.33),  # RL
	Vector3(0.88, 0.28, 1.33),   # RR
]


func _ready() -> void:
	mass = 1380.0
	center_of_mass_mode = RigidBody3D.CENTER_OF_MASS_MODE_CUSTOM
	center_of_mass = Vector3(0.0, -0.22, 0.0)
	linear_damp = 0.08
	angular_damp = 1.6
	can_sleep = false
	_spawn_transform = global_transform
	_build_chassis_and_wheels()
	_build_chase_camera()
	_build_parked_proxy()
	set_parked(true)


func _build_parked_proxy() -> void:
	_parked_proxy = StaticBody3D.new()
	_parked_proxy.name = "ParkedProxy"
	_parked_proxy.top_level = true
	_parked_proxy.collision_layer = 0
	_parked_proxy.collision_mask = 0
	var col: CollisionShape3D = CollisionShape3D.new()
	var box: BoxShape3D = BoxShape3D.new()
	box.size = Vector3(1.86, 1.25, 4.45)
	col.shape = box
	col.position = Vector3(0.0, 0.62, 0.0)
	_parked_proxy.add_child(col)
	add_child(_parked_proxy)
	for ray: RayCast3D in _wheel_rays:
		ray.add_exception(_parked_proxy)


func _build_chassis_and_wheels() -> void:
	if get_node_or_null("ChassisShape") == null:
		var shape_node: CollisionShape3D = CollisionShape3D.new()
		shape_node.name = "ChassisShape"
		var box: BoxShape3D = BoxShape3D.new()
		box.size = Vector3(1.86, 0.92, 4.45)
		shape_node.shape = box
		shape_node.position = Vector3(0.0, 0.35, 0.0)
		add_child(shape_node)

	var has_custom_model: bool = false
	var glb_path: String = "res://assets/art/vehicles/coupe_mk4.glb"
	if get_node_or_null("BodyMesh") == null and ResourceLoader.exists(glb_path):
		var packed: PackedScene = load(glb_path) as PackedScene
		if packed != null:
			var model: Node3D = packed.instantiate() as Node3D
			model.name = "BodyMesh"
			model.position = Vector3(0.0, -0.30, 0.0)
			add_child(model)
			has_custom_model = true
	elif get_node_or_null("BodyMesh") == null:
		var body: MeshInstance3D = MeshInstance3D.new()
		body.name = "BodyMesh"
		var bm: BoxMesh = BoxMesh.new()
		bm.size = Vector3(1.86, 0.72, 4.45)
		var mat: StandardMaterial3D = StandardMaterial3D.new()
		mat.albedo_color = Color(0.11, 0.13, 0.17)
		mat.metallic = 0.78
		mat.roughness = 0.24
		bm.material = mat
		body.mesh = bm
		body.position = Vector3(0.0, 0.30, 0.0)
		add_child(body)

		var cabin: MeshInstance3D = MeshInstance3D.new()
		cabin.name = "CabinMesh"
		var cm: BoxMesh = BoxMesh.new()
		cm.size = Vector3(1.56, 0.56, 2.05)
		var cmat: StandardMaterial3D = StandardMaterial3D.new()
		cmat.albedo_color = Color(0.05, 0.07, 0.10)
		cmat.roughness = 0.12
		cm.material = cmat
		cabin.mesh = cm
		cabin.position = Vector3(0.0, 0.90, 0.28)
		add_child(cabin)

		# Clear front/rear cues: warm headlights at -Z (front), crimson taillights at +Z (rear)
		var hl_mat: StandardMaterial3D = StandardMaterial3D.new()
		hl_mat.albedo_color = Color(0.95, 0.96, 1.0)
		hl_mat.emission_enabled = true
		hl_mat.emission = Color(0.90, 0.94, 1.0)
		hl_mat.emission_energy_multiplier = 3.0
		for sx: float in [-0.62, 0.62]:
			var hl: MeshInstance3D = MeshInstance3D.new()
			var hbm: BoxMesh = BoxMesh.new()
			hbm.size = Vector3(0.36, 0.14, 0.08)
			hbm.material = hl_mat
			hl.mesh = hbm
			hl.position = Vector3(sx, 0.36, -2.24)
			add_child(hl)

		var tl_mat: StandardMaterial3D = StandardMaterial3D.new()
		tl_mat.albedo_color = Color(0.98, 0.14, 0.20)
		tl_mat.emission_enabled = true
		tl_mat.emission = Color(0.98, 0.12, 0.18)
		tl_mat.emission_energy_multiplier = 2.6
		for sx: float in [-0.64, 0.64]:
			var tl: MeshInstance3D = MeshInstance3D.new()
			var tbm: BoxMesh = BoxMesh.new()
			tbm.size = Vector3(0.40, 0.14, 0.08)
			tbm.material = tl_mat
			tl.mesh = tbm
			tl.position = Vector3(sx, 0.40, 2.24)
			add_child(tl)

	_wheel_rays.clear()
	_wheel_meshes.clear()
	for i: int in range(WHEEL_OFFSETS.size()):
		var ray: RayCast3D = RayCast3D.new()
		ray.name = "WheelRay_%d" % i
		ray.position = WHEEL_OFFSETS[i]
		ray.target_position = Vector3(0.0, -(ride_height + 0.45), 0.0)
		ray.enabled = true
		ray.add_exception(self)
		add_child(ray)
		_wheel_rays.append(ray)

		var wheel: MeshInstance3D = MeshInstance3D.new()
		wheel.name = "WheelMesh_%d" % i
		var wm: CylinderMesh = CylinderMesh.new()
		wm.top_radius = 0.33
		wm.bottom_radius = 0.33
		wm.height = 0.26
		var wmat: StandardMaterial3D = StandardMaterial3D.new()
		wmat.albedo_color = Color(0.07, 0.07, 0.08)
		wmat.roughness = 0.72
		wm.material = wmat
		wheel.mesh = wm
		wheel.visible = not has_custom_model
		wheel.rotation.z = PI * 0.5
		wheel.position = WHEEL_OFFSETS[i] + Vector3(0.0, -0.30, 0.0)
		add_child(wheel)
		_wheel_meshes.append(wheel)


func _build_chase_camera() -> void:
	_chase_pivot = Node3D.new()
	_chase_pivot.name = "ChasePivot"
	_chase_pivot.top_level = true
	add_child(_chase_pivot)
	_chase_pivot.global_position = global_position
	_chase_pivot.rotation.y = rotation.y

	_chase_cam = Camera3D.new()
	_chase_cam.name = "ChaseCamera"
	_chase_cam.position = Vector3(0.0, 2.65, 6.4)
	_chase_cam.rotation_degrees = Vector3(-12.0, 0.0, 0.0)
	_chase_cam.fov = 66.0
	_chase_cam.current = false
	_chase_pivot.add_child(_chase_cam)


func get_chase_camera() -> Camera3D:
	return _chase_cam


func set_driver_active(active: bool) -> void:
	driver_active = active
	if _chase_pivot != null:
		_chase_pivot.global_position = global_position
		_chase_pivot.rotation.y = rotation.y
	if _chase_cam != null:
		_chase_cam.current = active
	if active and is_parked:
		set_parked(false)
	driver_state_changed.emit(active)


## Safe parked proxy swap (never freezes Jolt suspension mid-compression).
func set_parked(parked: bool) -> void:
	if is_parked == parked and _park_cycle_count > 0:
		return
	_park_cycle_count += 1
	is_parked = parked
	if parked:
		math.reset_motion()
		linear_velocity = Vector3.ZERO
		angular_velocity = Vector3.ZERO
		visible = true
		process_mode = Node.PROCESS_MODE_PAUSABLE
		set_physics_process(false)
		collision_layer = 0
		collision_mask = 0
		gravity_scale = 0.0
		if _parked_proxy != null:
			_parked_proxy.global_transform = global_transform
			_parked_proxy.collision_layer = 1
	else:
		if _parked_proxy != null:
			_parked_proxy.collision_layer = 0
		# Guarantee finite transform on unpark.
		if not global_transform.origin.is_finite():
			global_transform = _spawn_transform
		collision_layer = 1
		collision_mask = 1
		gravity_scale = 1.0
		linear_velocity = Vector3.ZERO
		angular_velocity = Vector3.ZERO
		set_physics_process(true)


func reset_to_upright() -> void:
	var yaw: float = rotation.y
	global_transform = Transform3D(Basis(Vector3.UP, yaw), global_position + Vector3.UP * 1.1)
	linear_velocity = Vector3.ZERO
	angular_velocity = Vector3.ZERO
	math.reset_motion()


func _physics_process(delta: float) -> void:
	if is_parked:
		return
	var steer_in: float = 0.0
	var throttle_in: float = 0.0
	var brake_in: float = 0.0
	var handbrake_on: bool = false
	if driver_active and GameState.mode == GameState.GameMode.FREE_ROAM:
		# A = left (+1), D = right (-1) -> invert so right turn gives +steer_in matching driving.ts
		steer_in = Input.get_axis("move_left", "move_right")
		throttle_in = Input.get_action_strength("move_forward")
		brake_in = Input.get_action_strength("move_back")
		handbrake_on = Input.is_action_pressed("handbrake")
		if Input.is_action_just_pressed("vehicle_reset"):
			reset_to_upright()

	var grounded_count: int = 0
	for i: int in range(_wheel_rays.size()):
		var ray: RayCast3D = _wheel_rays[i]
		ray.force_raycast_update()
		if ray.is_colliding():
			grounded_count += 1
			var hit_pt: Vector3 = ray.get_collision_point()
			var dist: float = ray.global_position.distance_to(hit_pt)
			var compression: float = clampf((ride_height - dist) / ride_height, -0.25, 1.0)
			var rel_pos: Vector3 = ray.global_position - global_position
			var point_vel: Vector3 = linear_velocity + angular_velocity.cross(rel_pos)
			var up_vel: float = point_vel.dot(global_basis.y)
			var force_mag: float = maxf(0.0, (compression * spring_stiffness - up_vel * spring_damping) * mass * 0.25)
			apply_force(global_basis.y * force_mag, rel_pos)
			if i < _wheel_meshes.size():
				_wheel_meshes[i].position.y = WHEEL_OFFSETS[i].y - minf(dist, ride_height + 0.15) + 0.30
		elif i < _wheel_meshes.size():
			_wheel_meshes[i].position.y = WHEEL_OFFSETS[i].y - ride_height + 0.20

	# Sync chassis velocities into VehiclePhysicsMath (local -Z is forward, +X is right)
	var fwd_dir: Vector3 = -global_basis.z
	var right_dir: Vector3 = global_basis.x
	if grounded_count >= 2:
		math.forward = linear_velocity.dot(fwd_dir)
		math.sideways = linear_velocity.dot(right_dir)
		math.yaw_rate = -angular_velocity.y
		var sub_dt: float = delta * 0.5
		math.integrate_step(steer_in, throttle_in, brake_in, handbrake_on, surface_type, wet_asphalt_factor, sub_dt)
		math.integrate_step(steer_in, throttle_in, brake_in, handbrake_on, surface_type, wet_asphalt_factor, sub_dt)
		var new_horiz: Vector3 = fwd_dir * math.forward + right_dir * math.sideways
		linear_velocity.x = new_horiz.x
		linear_velocity.z = new_horiz.z
		angular_velocity.y = -math.yaw_rate

	_wheel_spin -= math.forward * delta / VehiclePhysicsMath.WHEEL_RADIUS
	for i: int in range(_wheel_meshes.size()):
		var wm: MeshInstance3D = _wheel_meshes[i]
		wm.rotation.x = _wheel_spin
		wm.rotation.y = (-math.wheel_angle if i < 2 else 0.0)

	# Keep upright gently against extreme curb flips
	var up_err: Vector3 = global_basis.y.cross(Vector3.UP)
	apply_torque(up_err * mass * 8.0)

	# Smooth velocity-aligned chase boom
	if _chase_pivot != null:
		_chase_pivot.global_position = _chase_pivot.global_position.lerp(global_position, clampf(delta * 10.0, 0.0, 1.0))
		var target_yaw: float = rotation.y - clampf(math.get_slip_angle() * 0.45, -0.55, 0.55)
		_chase_pivot.rotation.y = lerp_angle(_chase_pivot.rotation.y, target_yaw, clampf(delta * 5.0, 0.0, 1.0))
		if _chase_cam != null:
			_chase_cam.fov = lerpf(_chase_cam.fov, 66.0 + clampf(absf(math.forward) * 0.42, 0.0, 16.0), clampf(delta * 4.0, 0.0, 1.0))


func get_exit_position() -> Vector3:
	return global_position - global_basis.x * 2.1 + Vector3.UP * 0.25


func is_transform_clean() -> bool:
	return global_transform.origin.is_finite() and global_transform.basis.x.is_finite() and global_transform.basis.y.is_finite() and global_transform.basis.z.is_finite()
