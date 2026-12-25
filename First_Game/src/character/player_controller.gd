class_name PlayerController
extends CharacterBody3D
## Pure 3rd-person tactical noir controller (WASD, Sprint, Crouch, Cover, Aim/Shoot, Interact).
## Grounded high-lethality tuning: 100 HP (~3-4 enemy shots lethal), player pistol = 34 dmg.

signal health_changed(hp: float, max_hp: float)
signal prompt_changed(text: String)
signal player_downed()
signal shot_fired(hit_pos: Vector3, hit_enemy: bool)
signal enter_vehicle_requested()
signal os_toggle_requested()

const MAX_HP: float = 100.0
const WALK_SPEED: float = 4.6
const SPRINT_SPEED: float = 7.4
const CROUCH_SPEED: float = 2.6
const PISTOL_DAMAGE: float = 34.0
const FIRE_COOLDOWN_SEC: float = 0.22
const GRAVITY_ACCEL: float = 18.0

var hp: float = MAX_HP
var is_crouching: bool = false
var is_in_cover: bool = false
var is_aiming: bool = false
var active_control: bool = true
var nearby_interactables: Array[InteractableBase] = []

var _fire_cd: float = 0.0
var _yaw: float = 0.0
var _pitch: float = -0.22
var _cam_pivot: Node3D = null
var _spring_arm: SpringArm3D = null
var _camera: Camera3D = null
var _body_mesh: MeshInstance3D = null
var _col_shape: CollisionShape3D = null
var _gun_flash_timer: float = 0.0


func _ready() -> void:
	_build_body_and_camera()


func _build_body_and_camera() -> void:
	if get_node_or_null("Collision") == null:
		_col_shape = CollisionShape3D.new()
		_col_shape.name = "Collision"
		var cap: CapsuleShape3D = CapsuleShape3D.new()
		cap.radius = 0.36
		cap.height = 1.78
		_col_shape.shape = cap
		_col_shape.position = Vector3(0.0, 0.89, 0.0)
		add_child(_col_shape)
	else:
		_col_shape = get_node("Collision") as CollisionShape3D

	if get_node_or_null("Visual") == null:
		_body_mesh = MeshInstance3D.new()
		_body_mesh.name = "Visual"
		var cm: CapsuleMesh = CapsuleMesh.new()
		cm.radius = 0.34
		cm.height = 1.75
		var mat: StandardMaterial3D = StandardMaterial3D.new()
		mat.albedo_color = Color(0.18, 0.22, 0.28)
		mat.roughness = 0.55
		cm.material = mat
		_body_mesh.mesh = cm
		_body_mesh.position = Vector3(0.0, 0.88, 0.0)
		add_child(_body_mesh)
	else:
		_body_mesh = get_node("Visual") as MeshInstance3D

	_cam_pivot = Node3D.new()
	_cam_pivot.name = "CamPivot"
	_cam_pivot.position = Vector3(0.45, 1.55, 0.0)
	add_child(_cam_pivot)

	_spring_arm = SpringArm3D.new()
	_spring_arm.name = "SpringArm"
	_spring_arm.spring_length = 4.2
	_spring_arm.margin = 0.2
	_cam_pivot.add_child(_spring_arm)

	_camera = Camera3D.new()
	_camera.name = "PlayerCamera"
	_camera.fov = 68.0
	_camera.current = true
	_spring_arm.add_child(_camera)


func get_camera() -> Camera3D:
	return _camera


func set_active_control(enabled: bool) -> void:
	active_control = enabled
	visible = enabled
	set_physics_process(enabled)
	set_process_unhandled_input(enabled)
	if _col_shape != null:
		_col_shape.disabled = not enabled
	if _camera != null:
		_camera.current = enabled


func restore_health() -> void:
	hp = MAX_HP
	health_changed.emit(hp, MAX_HP)


func apply_damage(amount: float, _source: Node3D = null) -> void:
	if hp <= 0.0:
		return
	hp = maxf(0.0, hp - amount)
	health_changed.emit(hp, MAX_HP)
	if hp <= 0.0:
		player_downed.emit()


func register_interactable(item: InteractableBase) -> void:
	if not nearby_interactables.has(item):
		nearby_interactables.append(item)
		_emit_prompt()


func unregister_interactable(item: InteractableBase) -> void:
	nearby_interactables.erase(item)
	_emit_prompt()


func _emit_prompt() -> void:
	if nearby_interactables.is_empty():
		prompt_changed.emit("")
	else:
		var top: InteractableBase = nearby_interactables[nearby_interactables.size() - 1]
		prompt_changed.emit("[E] " + top.get_prompt())


func _unhandled_input(event: InputEvent) -> void:
	if not active_control:
		return
	var can_act: bool = GameState.mode == GameState.GameMode.FREE_ROAM or GameState.mode == GameState.GameMode.COVER_COMBAT
	if not can_act:
		return
	if event is InputEventMouseMotion and Input.mouse_mode == Input.MOUSE_MODE_CAPTURED:
		var mm: InputEventMouseMotion = event
		_yaw -= mm.relative.x * 0.0028
		_pitch = clampf(_pitch - mm.relative.y * 0.0024, -0.78, 0.55)
		rotation.y = _yaw
		_cam_pivot.rotation.x = _pitch
	if event.is_action_pressed("os_focus"):
		os_toggle_requested.emit()
	elif event.is_action_pressed("enter_vehicle"):
		enter_vehicle_requested.emit()
	elif event.is_action_pressed("crouch"):
		is_crouching = not is_crouching
		if is_in_cover:
			is_in_cover = false
			GameState.transition_mode(GameState.GameMode.FREE_ROAM)
	elif event.is_action_pressed("cover"):
		_toggle_cover()
	elif event.is_action_pressed("interact") and not nearby_interactables.is_empty():
		var target: InteractableBase = nearby_interactables[nearby_interactables.size() - 1]
		if target.can_interact(self):
			target.interact(self)


func _toggle_cover() -> void:
	if is_in_cover:
		is_in_cover = false
		GameState.transition_mode(GameState.GameMode.FREE_ROAM)
		return
	var space: PhysicsDirectSpaceState3D = get_world_3d().direct_space_state
	var origin: Vector3 = global_position + Vector3.UP * 0.85
	var query: PhysicsRayQueryParameters3D = PhysicsRayQueryParameters3D.create(origin, origin - global_basis.z * 1.45)
	query.exclude = [get_rid()]
	var hit: Dictionary = space.intersect_ray(query)
	if not hit.is_empty():
		is_in_cover = true
		is_crouching = true
		GameState.transition_mode(GameState.GameMode.COVER_COMBAT)
		var normal: Vector3 = hit["normal"]
		var snap_pos: Vector3 = hit["position"] + normal * 0.48
		global_position.x = snap_pos.x
		global_position.z = snap_pos.z


func _physics_process(delta: float) -> void:
	if not active_control:
		return
	if GameState.mode == GameState.GameMode.OS_FOCUS or GameState.mode == GameState.GameMode.INTERROGATION:
		velocity = Vector3.ZERO
		return

	_fire_cd = maxf(0.0, _fire_cd - delta)
	_gun_flash_timer = maxf(0.0, _gun_flash_timer - delta)
	is_aiming = Input.is_action_pressed("aim")

	# Over-shoulder camera interpolation + paranoia ADS sway
	var target_len: float = 2.05 if is_aiming else 4.2
	var target_fov: float = 54.0 if is_aiming else 68.0
	_spring_arm.spring_length = lerpf(_spring_arm.spring_length, target_len, clampf(delta * 10.0, 0.0, 1.0))
	_camera.fov = lerpf(_camera.fov, target_fov, clampf(delta * 10.0, 0.0, 1.0))
	if is_aiming and HeatManager.get_paranoia_band() == &"spiraling":
		_camera.rotation.z = sin(Time.get_ticks_msec() * 0.008) * 0.015
	else:
		_camera.rotation.z = lerpf(_camera.rotation.z, 0.0, clampf(delta * 8.0, 0.0, 1.0))

	# Movement
	var move_vec: Vector2 = Input.get_vector("move_left", "move_right", "move_forward", "move_back")
	var fwd: Vector3 = -global_basis.z
	var right: Vector3 = global_basis.x
	var dir: Vector3 = (fwd * -move_vec.y + right * move_vec.x).normalized()
	var sprinting: bool = Input.is_action_pressed("sprint") and not is_crouching and not is_aiming
	var speed: float = CROUCH_SPEED if is_crouching else (SPRINT_SPEED if sprinting else WALK_SPEED)
	if dir.length_squared() > 0.01:
		if is_in_cover and move_vec.y > 0.4:
			is_in_cover = false
			GameState.transition_mode(GameState.GameMode.FREE_ROAM)
		velocity.x = dir.x * speed
		velocity.z = dir.z * speed
	else:
		velocity.x = move_toward(velocity.x, 0.0, 22.0 * delta)
		velocity.z = move_toward(velocity.z, 0.0, 22.0 * delta)

	if not is_on_floor():
		velocity.y -= GRAVITY_ACCEL * delta
	else:
		velocity.y = 0.0

	if _body_mesh != null:
		_body_mesh.scale.y = lerpf(_body_mesh.scale.y, 0.68 if is_crouching else 1.0, clampf(delta * 12.0, 0.0, 1.0))

	move_and_slide()

	if Input.is_action_just_pressed("shoot") and _fire_cd <= 0.0 and Input.mouse_mode == Input.MOUSE_MODE_CAPTURED:
		_fire_weapon()


func _fire_weapon() -> void:
	_fire_cd = FIRE_COOLDOWN_SEC
	_gun_flash_timer = 0.05
	HeatManager.add_heat(6.0, HeatManager.HeatVector.STREET_VIOLENCE)
	var space: PhysicsDirectSpaceState3D = get_world_3d().direct_space_state
	var origin: Vector3 = _camera.global_position
	var end: Vector3 = origin - _camera.global_basis.z * 90.0
	var query: PhysicsRayQueryParameters3D = PhysicsRayQueryParameters3D.create(origin, end)
	query.exclude = [get_rid()]
	var hit: Dictionary = space.intersect_ray(query)
	if hit.is_empty():
		shot_fired.emit(end, false)
		return
	var hit_enemy: bool = false
	var collider: Object = hit.get("collider")
	if collider is HeatResponderAI:
		var enemy: HeatResponderAI = collider
		enemy.apply_damage(PISTOL_DAMAGE)
		hit_enemy = true
	shot_fired.emit(hit["position"], hit_enemy)
