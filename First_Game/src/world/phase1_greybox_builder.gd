class_name Phase1GreyboxBuilder
extends RefCounted
## Vertical Slice 2x2-block (200x200 m) Saltline Vice layout with all 4 hero interior shells:
## 1. Safehouse   2. Garage (drive-in bay)   3. Underground Club (Velvet Circuit)   4. Server Bunker
## Uses procedural wet_asphalt.gdshader + rain GPUParticles3D (budget-safe for RTX 3050 6 GB).


static func make_mat(color: Color, roughness: float = 0.72, metallic: float = 0.0, emission: Color = Color.BLACK, emission_energy: float = 0.0) -> StandardMaterial3D:
	var mat: StandardMaterial3D = StandardMaterial3D.new()
	mat.albedo_color = color
	mat.roughness = roughness
	mat.metallic = metallic
	if emission_energy > 0.0:
		mat.emission_enabled = true
		mat.emission = emission
		mat.emission_energy_multiplier = emission_energy
	return mat


static func add_box(parent: Node3D, node_name: String, pos: Vector3, size: Vector3, mat: Material, with_collision: bool = true) -> Node3D:
	var root: Node3D
	if with_collision:
		var body: StaticBody3D = StaticBody3D.new()
		body.name = node_name
		body.position = pos
		var col: CollisionShape3D = CollisionShape3D.new()
		var bs: BoxShape3D = BoxShape3D.new()
		bs.size = size
		col.shape = bs
		body.add_child(col)
		root = body
	else:
		root = Node3D.new()
		root.name = node_name
		root.position = pos
	var mi: MeshInstance3D = MeshInstance3D.new()
	mi.name = "Mesh"
	var bm: BoxMesh = BoxMesh.new()
	bm.size = size
	bm.material = mat
	mi.mesh = bm
	root.add_child(mi)
	parent.add_child(root)
	return root


static func add_interactable_prop(
	parent: Node3D,
	prop_id: StringName,
	prompt: String,
	pos: Vector3,
	color: Color,
	callback: Callable
) -> GreyboxInteractables.WorldProp:
	var prop: GreyboxInteractables.WorldProp = GreyboxInteractables.WorldProp.new()
	prop.name = String(prop_id)
	prop.prop_id = prop_id
	prop.prompt_text = prompt
	prop.position = pos
	var col: CollisionShape3D = CollisionShape3D.new()
	var sphere: SphereShape3D = SphereShape3D.new()
	sphere.radius = 2.2
	col.shape = sphere
	prop.add_child(col)

	var mi: MeshInstance3D = MeshInstance3D.new()
	var bm: BoxMesh = BoxMesh.new()
	bm.size = Vector3(0.65, 0.9, 0.45)
	bm.material = make_mat(color, 0.35, 0.4, color, 0.72)
	mi.mesh = bm
	mi.position = Vector3(0.0, 0.45, 0.0)
	prop.add_child(mi)

	prop.triggered.connect(callback)
	parent.add_child(prop)
	return prop


static func _add_rain_system(root: Node3D) -> void:
	var rain: GPUParticles3D = GPUParticles3D.new()
	rain.name = "CoastalRain"
	rain.amount = 750
	rain.lifetime = 1.15
	rain.position = Vector3(0.0, 18.0, 0.0)
	rain.visibility_aabb = AABB(Vector3(-80, -24, -80), Vector3(160, 30, 160))

	var pm: ParticleProcessMaterial = ParticleProcessMaterial.new()
	pm.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_BOX
	pm.emission_box_extents = Vector3(60.0, 1.0, 60.0)
	pm.direction = Vector3(0.06, -1.0, 0.03)
	pm.spread = 3.0
	pm.initial_velocity_min = 24.0
	pm.initial_velocity_max = 30.0
	pm.gravity = Vector3.ZERO
	rain.process_material = pm

	var streak: BoxMesh = BoxMesh.new()
	streak.size = Vector3(0.025, 0.85, 0.025)
	streak.material = make_mat(Color(0.65, 0.78, 0.92, 0.35), 0.1, 0.0, Color(0.55, 0.72, 0.90), 0.6)
	rain.draw_pass_1 = streak
	root.add_child(rain)


static func _build_shell(parent: Node3D, prefix: String, center: Vector3, size: Vector3, open_dir: String, wall_mat: Material, neon_color: Color) -> void:
	var hw: float = size.x * 0.5
	var hd: float = size.z * 0.5
	var h: float = size.y
	var wt: float = 0.4
	add_box(parent, prefix + "_Roof", center + Vector3(0.0, h + 0.15, 0.0), Vector3(size.x + 0.4, 0.3, size.z + 0.4), wall_mat)
	if open_dir != "N":
		add_box(parent, prefix + "_N", center + Vector3(0.0, h * 0.5, -hd), Vector3(size.x, h, wt), wall_mat)
	if open_dir != "S":
		add_box(parent, prefix + "_S", center + Vector3(0.0, h * 0.5, hd), Vector3(size.x, h, wt), wall_mat)
	else:
		add_box(parent, prefix + "_SL", center + Vector3(-hw + (size.x - 4.4) * 0.25, h * 0.5, hd), Vector3((size.x - 4.4) * 0.5, h, wt), wall_mat)
		add_box(parent, prefix + "_SR", center + Vector3(hw - (size.x - 4.4) * 0.25, h * 0.5, hd), Vector3((size.x - 4.4) * 0.5, h, wt), wall_mat)
		add_box(parent, prefix + "_Marquee", center + Vector3(0.0, h - 0.65, hd + 0.25), Vector3(5.0, 0.42, 0.14), make_mat(neon_color, 0.25, 0.0, neon_color, 2.5), false)
	if open_dir != "W":
		add_box(parent, prefix + "_W", center + Vector3(-hw, h * 0.5, 0.0), Vector3(wt, h, size.z), wall_mat)
	if open_dir != "E":
		add_box(parent, prefix + "_E", center + Vector3(hw, h * 0.5, 0.0), Vector3(wt, h, size.z), wall_mat)


static func build_world(root: Node3D, on_prop: Callable, laptop_tex: Texture2D) -> Dictionary:
	var refs: Dictionary = {}

	# Overcast rain-soaked coastal night environment (SDFGI/VoxelGI OFF for RTX 3050 6 GB)
	var env_node: WorldEnvironment = WorldEnvironment.new()
	var env: Environment = Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color(0.022, 0.032, 0.052)
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color(0.16, 0.21, 0.30)
	env.ambient_light_energy = 0.78
	env.tonemap_mode = Environment.TONE_MAPPER_ACES
	env.fog_enabled = true
	env.fog_light_color = Color(0.06, 0.09, 0.14)
	env.fog_density = 0.0085
	env_node.environment = env
	root.add_child(env_node)

	var moon: DirectionalLight3D = DirectionalLight3D.new()
	moon.light_color = Color(0.62, 0.74, 0.96)
	moon.light_energy = 0.68
	moon.rotation_degrees = Vector3(-48.0, 32.0, 0.0)
	moon.shadow_enabled = true
	root.add_child(moon)
	refs["sun"] = moon
	refs["env"] = env

	_add_rain_system(root)

	# 200x200 m Saltline Vice VS block (2x2 of 100 m cells) using procedural wet-asphalt shader
	var asphalt_shader: Shader = load("res://assets/shaders/wet_asphalt.gdshader")
	var asphalt_mat: ShaderMaterial = ShaderMaterial.new()
	asphalt_mat.shader = asphalt_shader
	var sidewalk_mat: StandardMaterial3D = make_mat(Color(0.14, 0.15, 0.18), 0.45, 0.05)
	var wall_mat: StandardMaterial3D = make_mat(Color(0.12, 0.135, 0.165), 0.68, 0.08)
	var cover_mat: StandardMaterial3D = make_mat(Color(0.28, 0.29, 0.32), 0.62, 0.05)
	var stripe_mat: StandardMaterial3D = make_mat(Color(0.88, 0.76, 0.28), 0.45, 0.0)

	add_box(root, "StreetGround", Vector3(0.0, -0.25, 0.0), Vector3(200.0, 0.5, 200.0), asphalt_mat)
	# Open north causeway gap (X=-12..+12) leading to Ward 5: Civic Spire
	add_box(root, "BorderNL", Vector3(-56.0, 0.9, -100.0), Vector3(88.0, 1.8, 1.0), cover_mat)
	add_box(root, "BorderNR", Vector3(56.0, 0.9, -100.0), Vector3(88.0, 1.8, 1.0), cover_mat)
	# Open central causeway gap (X=-12..+12) leading south to Ward 2: Berth 14
	add_box(root, "BorderSL", Vector3(-56.0, 0.9, 100.0), Vector3(88.0, 1.8, 1.0), cover_mat)
	add_box(root, "BorderSR", Vector3(56.0, 0.9, 100.0), Vector3(88.0, 1.8, 1.0), cover_mat)
	# Open east/west causeway gaps (Z=-6..+18) leading to Ward 3 Glass Basin & Ward 4 Undergrid
	add_box(root, "BorderEN", Vector3(100.0, 0.9, -53.0), Vector3(1.0, 1.8, 94.0), cover_mat)
	add_box(root, "BorderES", Vector3(100.0, 0.9, 59.0), Vector3(1.0, 1.8, 82.0), cover_mat)
	add_box(root, "BorderWN", Vector3(-100.0, 0.9, -53.0), Vector3(1.0, 1.8, 94.0), cover_mat)
	add_box(root, "BorderWS", Vector3(-100.0, 0.9, 59.0), Vector3(1.0, 1.8, 82.0), cover_mat)

	# Road lane markings along cross-intersection
	for z_i: int in range(-8, 9):
		add_box(root, "DashZ_%d" % z_i, Vector3(0.0, 0.015, z_i * 10.0), Vector3(0.22, 0.02, 4.2), stripe_mat, false)
	for x_i: int in range(-8, 9):
		add_box(root, "DashX_%d" % x_i, Vector3(x_i * 10.0, 0.015, 6.0), Vector3(4.2, 0.02, 0.22), stripe_mat, false)

	# HERO INTERIOR 1 & 4: Safehouse / Server Bunker (NW center, opens south onto main strip)
	add_box(root, "SidewalkMain", Vector3(0.0, 0.08, -14.0), Vector3(24.0, 0.16, 18.0), sidewalk_mat)
	_build_shell(root, "Bunker", Vector3(0.0, 0.0, -16.0), Vector3(16.0, 4.0, 10.0), "S", wall_mat, Color(0.95, 0.12, 0.45))

	# HERO INTERIOR 2: Garage Chop-Shop Bay (West side, wide open S bay for driving straight in!)
	add_box(root, "GaragePad", Vector3(-34.0, 0.04, -14.0), Vector3(18.0, 0.08, 16.0), sidewalk_mat)
	_build_shell(root, "Garage", Vector3(-34.0, 0.0, -16.0), Vector3(14.0, 4.4, 12.0), "S", wall_mat, Color(0.98, 0.68, 0.16))

	# HERO INTERIOR 3: Underground Club — Velvet Circuit (East side, neon cyan/magenta vibe)
	add_box(root, "ClubPad", Vector3(36.0, 0.08, -14.0), Vector3(22.0, 0.16, 18.0), sidewalk_mat)
	_build_shell(root, "VelvetCircuit", Vector3(36.0, 0.0, -16.0), Vector3(18.0, 4.5, 14.0), "S", wall_mat, Color(0.18, 0.88, 0.96))

	# Budget-safe local OmniLights (6 total across 2x2 VS)
	var bunker_light: OmniLight3D = OmniLight3D.new()
	bunker_light.position = Vector3(0.0, 3.2, -16.0)
	bunker_light.light_color = Color(0.45, 0.85, 0.92)
	bunker_light.light_energy = 2.6
	bunker_light.omni_range = 15.0
	root.add_child(bunker_light)
	refs["bunker_light"] = bunker_light

	var garage_light: OmniLight3D = OmniLight3D.new()
	garage_light.position = Vector3(-34.0, 3.6, -15.0)
	garage_light.light_color = Color(1.0, 0.72, 0.34)
	garage_light.light_energy = 3.0
	garage_light.omni_range = 18.0
	root.add_child(garage_light)

	var club_light: OmniLight3D = OmniLight3D.new()
	club_light.position = Vector3(36.0, 3.8, -16.0)
	club_light.light_color = Color(0.96, 0.18, 0.72)
	club_light.light_energy = 3.6
	club_light.omni_range = 20.0
	root.add_child(club_light)

	var street_lamp_1: OmniLight3D = OmniLight3D.new()
	street_lamp_1.position = Vector3(-16.0, 7.0, 10.0)
	street_lamp_1.light_color = Color(1.0, 0.68, 0.32)
	street_lamp_1.light_energy = 4.6
	street_lamp_1.omni_range = 34.0
	root.add_child(street_lamp_1)

	var street_lamp_2: OmniLight3D = OmniLight3D.new()
	street_lamp_2.position = Vector3(20.0, 7.0, 12.0)
	street_lamp_2.light_color = Color(0.22, 0.88, 0.96)
	street_lamp_2.light_energy = 4.2
	street_lamp_2.omni_range = 34.0
	root.add_child(street_lamp_2)

	# Physical Server Rack + status beacon inside Bunker (uses exported server_rack_unit.glb)
	if AssetPropHelper.try_spawn_glb(root, "res://assets/art/environment/server_rack_unit.glb", "ServerRackGLB", Vector3(-5.2, 0.16, -18.8)) == null:
		add_box(root, "ServerRack", Vector3(-5.2, 1.15, -18.8), Vector3(1.4, 2.3, 1.1), make_mat(Color(0.09, 0.10, 0.13), 0.4, 0.65))
	else:
		var rack_col: StaticBody3D = StaticBody3D.new()
		rack_col.position = Vector3(-5.2, 1.26, -18.8)
		var rc: CollisionShape3D = CollisionShape3D.new()
		var rb: BoxShape3D = BoxShape3D.new()
		rb.size = Vector3(1.0, 2.2, 1.1)
		rc.shape = rb
		rack_col.add_child(rc)
		root.add_child(rack_col)
	var rack_led: MeshInstance3D = MeshInstance3D.new()
	var led_mat: StandardMaterial3D = make_mat(Color(0.15, 1.0, 0.55), 0.2, 0.0, Color(0.15, 1.0, 0.55), 2.2)
	var led_box: BoxMesh = BoxMesh.new()
	led_box.size = Vector3(0.28, 0.28, 0.12)
	led_box.material = led_mat
	rack_led.mesh = led_box
	rack_led.position = Vector3(-5.2, 1.75, -18.2)
	root.add_child(rack_led)
	refs["rack_led_mat"] = led_mat

	# Diegetic Desk + Laptop Screen showing live 1024x640 SubViewport texture
	add_box(root, "HackerDesk", Vector3(4.2, 0.42, -18.2), Vector3(2.4, 0.84, 1.0), make_mat(Color(0.18, 0.15, 0.12), 0.6))
	var screen_mat: StandardMaterial3D = StandardMaterial3D.new()
	screen_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	if laptop_tex != null:
		screen_mat.albedo_texture = laptop_tex
	var screen_quad: MeshInstance3D = MeshInstance3D.new()
	screen_quad.name = "DiegeticLaptopScreen"
	var qm: QuadMesh = QuadMesh.new()
	qm.size = Vector2(1.45, 0.90)
	qm.material = screen_mat
	screen_quad.mesh = qm
	screen_quad.position = Vector3(4.2, 1.32, -18.45)
	root.add_child(screen_quad)

	# Tactical Low-Cover Jersey Barriers
	add_box(root, "Cover_01", Vector3(-6.0, 0.55, 2.0), Vector3(3.2, 1.1, 0.6), cover_mat)
	add_box(root, "Cover_02", Vector3(6.0, 0.55, 4.0), Vector3(3.2, 1.1, 0.6), cover_mat)
	add_box(root, "Cover_03", Vector3(-16.0, 0.55, -2.0), Vector3(0.6, 1.1, 3.6), cover_mat)
	add_box(root, "Cover_04", Vector3(16.0, 0.55, -6.0), Vector3(0.6, 1.1, 3.6), cover_mat)

	# Distant skyline silhouettes framing the 2x2 VS block
	var bld_mat: StandardMaterial3D = make_mat(Color(0.055, 0.068, 0.095), 0.68, 0.2)
	add_box(root, "SkylineN1", Vector3(-64.0, 14.0, -56.0), Vector3(24.0, 28.0, 20.0), bld_mat, false)
	add_box(root, "SkylineN2", Vector3(66.0, 18.0, -54.0), Vector3(24.0, 36.0, 20.0), bld_mat, false)
	add_box(root, "SkylineS1", Vector3(-52.0, 12.0, 58.0), Vector3(22.0, 24.0, 18.0), bld_mat, false)
	add_box(root, "SkylineS2", Vector3(54.0, 16.0, 62.0), Vector3(26.0, 32.0, 20.0), bld_mat, false)

	# Interactable props across all 4 VS hero interiors
	add_interactable_prop(root, &"laptop_os", "Open Nightjar OS [Tab]", Vector3(4.2, 0.16, -16.9), Color(0.20, 0.95, 0.85), on_prop)
	add_interactable_prop(root, &"fuse_box", "Flip Exterior Fuse Box (Power/Heat)", Vector3(-8.7, 0.0, -14.5), Color(0.95, 0.72, 0.15), on_prop)
	add_interactable_prop(root, &"wifi_drop", "Wi-Fi Proximity Drop (Unlock Relay)", Vector3(17.5, 0.0, -6.0), Color(0.32, 0.72, 1.0), on_prop)
	add_interactable_prop(root, &"signal_jammer", "Deploy Signal Jammer (-Trace 30s)", Vector3(-16.0, 0.0, 6.0), Color(0.85, 0.45, 0.98), on_prop)
	add_interactable_prop(root, &"cold_stash", "Stash 200 Fiat -> Cold Wallet & Save", Vector3(-2.5, 0.16, -18.5), Color(0.25, 0.92, 0.42), on_prop)
	add_interactable_prop(root, &"burn_switch", "Burn Protocol (Wipe Rack / -Heat)", Vector3(-5.2, 0.16, -16.2), Color(0.95, 0.22, 0.22), on_prop)
	add_interactable_prop(root, &"garage_plate_swap", "Swap Plates & Clear Vehicle Heat (150 Fiat)", Vector3(-34.0, 0.08, -19.5), Color(0.98, 0.68, 0.16), on_prop)
	add_interactable_prop(root, &"club_broker", "Velvet Circuit — Talk to Nadia (Info / -Paranoia)", Vector3(36.0, 0.16, -19.5), Color(0.96, 0.22, 0.72), on_prop)

	return refs
