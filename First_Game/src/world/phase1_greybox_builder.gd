class_name Phase1GreyboxBuilder
extends RefCounted
## Builds the 1-block (100x100 m) wet-noir street + connected Safehouse/Server Bunker shell.
## Pure GDScript greybox geometry — zero external assets required for Phase 1.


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
	sphere.radius = 2.0
	col.shape = sphere
	prop.add_child(col)

	var mi: MeshInstance3D = MeshInstance3D.new()
	var bm: BoxMesh = BoxMesh.new()
	bm.size = Vector3(0.65, 0.9, 0.45)
	bm.material = make_mat(color, 0.35, 0.4, color, 0.65)
	mi.mesh = bm
	mi.position = Vector3(0.0, 0.45, 0.0)
	prop.add_child(mi)

	prop.triggered.connect(callback)
	parent.add_child(prop)
	return prop


static func build_world(root: Node3D, on_prop: Callable, laptop_tex: Texture2D) -> Dictionary:
	var refs: Dictionary = {}

	# Overcast rain-soaked coastal night environment (no SDFGI/VoxelGI — budget-safe)
	var env_node: WorldEnvironment = WorldEnvironment.new()
	var env: Environment = Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color(0.025, 0.035, 0.055)
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color(0.16, 0.21, 0.30)
	env.ambient_light_energy = 0.72
	env.tonemap_mode = Environment.TONE_MAPPER_ACES
	env.fog_enabled = true
	env.fog_light_color = Color(0.07, 0.10, 0.14)
	env.fog_density = 0.012
	env_node.environment = env
	root.add_child(env_node)

	var moon: DirectionalLight3D = DirectionalLight3D.new()
	moon.light_color = Color(0.62, 0.74, 0.95)
	moon.light_energy = 0.65
	moon.rotation_degrees = Vector3(-48.0, 32.0, 0.0)
	moon.shadow_enabled = true
	root.add_child(moon)

	# 100x100 m wet asphalt street block
	var asphalt_mat: StandardMaterial3D = make_mat(Color(0.075, 0.08, 0.095), 0.24, 0.08)
	var sidewalk_mat: StandardMaterial3D = make_mat(Color(0.16, 0.17, 0.19), 0.58, 0.0)
	var wall_mat: StandardMaterial3D = make_mat(Color(0.14, 0.15, 0.18), 0.72, 0.05)
	var cover_mat: StandardMaterial3D = make_mat(Color(0.28, 0.29, 0.31), 0.65, 0.05)

	add_box(root, "StreetGround", Vector3(0.0, -0.25, 0.0), Vector3(100.0, 0.5, 100.0), asphalt_mat)
	# Perimeter low curbs/walls so vehicle stays inside the 100x100 m block
	add_box(root, "BorderN", Vector3(0.0, 0.8, -50.0), Vector3(100.0, 1.6, 1.0), cover_mat)
	add_box(root, "BorderS", Vector3(0.0, 0.8, 50.0), Vector3(100.0, 1.6, 1.0), cover_mat)
	add_box(root, "BorderE", Vector3(50.0, 0.8, 0.0), Vector3(1.0, 1.6, 100.0), cover_mat)
	add_box(root, "BorderW", Vector3(-50.0, 0.8, 0.0), Vector3(1.0, 1.6, 100.0), cover_mat)

	# Raised sidewalk apron around Safehouse/Bunker shell
	add_box(root, "SidewalkMain", Vector3(0.0, 0.08, -14.0), Vector3(24.0, 0.16, 18.0), sidewalk_mat)

	# Connected Safehouse / Server Bunker interior shell (16x10x4 m, open front doorway)
	add_box(root, "BunkerBackWall", Vector3(0.0, 2.0, -21.0), Vector3(16.0, 4.0, 0.4), wall_mat)
	add_box(root, "BunkerLeftWall", Vector3(-8.0, 2.0, -16.0), Vector3(0.4, 4.0, 10.0), wall_mat)
	add_box(root, "BunkerRightWall", Vector3(8.0, 2.0, -16.0), Vector3(0.4, 4.0, 10.0), wall_mat)
	add_box(root, "BunkerFrontLeft", Vector3(-4.6, 2.0, -11.0), Vector3(6.8, 4.0, 0.4), wall_mat)
	add_box(root, "BunkerFrontRight", Vector3(4.6, 2.0, -11.0), Vector3(6.8, 4.0, 0.4), wall_mat)
	add_box(root, "BunkerRoof", Vector3(0.0, 4.1, -16.0), Vector3(16.4, 0.3, 10.4), wall_mat)

	# Interior neon sign strip & sodium lamp (max 4 local lights for VS/P1 budget)
	add_box(root, "NeonMarquee", Vector3(0.0, 3.25, -10.72), Vector3(4.8, 0.42, 0.12), make_mat(Color(0.95, 0.12, 0.45), 0.3, 0.0, Color(0.95, 0.12, 0.45), 2.4), false)

	var bunker_light: OmniLight3D = OmniLight3D.new()
	bunker_light.position = Vector3(0.0, 3.2, -16.0)
	bunker_light.light_color = Color(0.45, 0.85, 0.92)
	bunker_light.light_energy = 2.6
	bunker_light.omni_range = 14.0
	root.add_child(bunker_light)
	refs["bunker_light"] = bunker_light

	var street_lamp_1: OmniLight3D = OmniLight3D.new()
	street_lamp_1.position = Vector3(-12.0, 6.5, 4.0)
	street_lamp_1.light_color = Color(1.0, 0.68, 0.32)
	street_lamp_1.light_energy = 4.2
	street_lamp_1.omni_range = 28.0
	root.add_child(street_lamp_1)

	var street_lamp_2: OmniLight3D = OmniLight3D.new()
	street_lamp_2.position = Vector3(14.0, 6.5, 10.0)
	street_lamp_2.light_color = Color(0.95, 0.25, 0.55)
	street_lamp_2.light_energy = 3.8
	street_lamp_2.omni_range = 26.0
	root.add_child(street_lamp_2)

	# Physical Server Rack + status beacon inside Bunker
	add_box(root, "ServerRack", Vector3(-5.2, 1.15, -18.8), Vector3(1.4, 2.3, 1.1), make_mat(Color(0.09, 0.10, 0.13), 0.4, 0.65))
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

	# 4 Tactical Low-Cover Jersey Barriers on the street
	add_box(root, "Cover_01", Vector3(-6.0, 0.55, 2.0), Vector3(3.2, 1.1, 0.6), cover_mat)
	add_box(root, "Cover_02", Vector3(6.0, 0.55, 4.0), Vector3(3.2, 1.1, 0.6), cover_mat)
	add_box(root, "Cover_03", Vector3(-16.0, 0.55, -2.0), Vector3(0.6, 1.1, 3.6), cover_mat)
	add_box(root, "Cover_04", Vector3(16.0, 0.55, -6.0), Vector3(0.6, 1.1, 3.6), cover_mat)

	# Distant greybox skyline silhouettes framing the 1-block street
	var bld_mat: StandardMaterial3D = make_mat(Color(0.06, 0.075, 0.105), 0.68, 0.2)
	add_box(root, "SkylineN1", Vector3(-32.0, 12.0, -36.0), Vector3(18.0, 24.0, 16.0), bld_mat, false)
	add_box(root, "SkylineN2", Vector3(30.0, 16.0, -34.0), Vector3(20.0, 32.0, 18.0), bld_mat, false)
	add_box(root, "SkylineE1", Vector3(40.0, 9.0, 22.0), Vector3(14.0, 18.0, 24.0), bld_mat, false)

	# Physical 3rd-person sabotage & safehouse interactables
	add_interactable_prop(root, &"laptop_os", "Open Nightjar OS [Tab]", Vector3(4.2, 0.16, -16.9), Color(0.20, 0.95, 0.85), on_prop)
	add_interactable_prop(root, &"fuse_box", "Flip Exterior Fuse Box (Power/Heat)", Vector3(-8.7, 0.0, -14.5), Color(0.95, 0.72, 0.15), on_prop)
	add_interactable_prop(root, &"wifi_drop", "Wi-Fi Proximity Drop (Unlock Relay)", Vector3(17.5, 0.0, -6.0), Color(0.32, 0.72, 1.0), on_prop)
	add_interactable_prop(root, &"signal_jammer", "Deploy Signal Jammer (-Trace 30s)", Vector3(-16.0, 0.0, 6.0), Color(0.85, 0.45, 0.98), on_prop)
	add_interactable_prop(root, &"cold_stash", "Stash 200 Fiat -> Cold Wallet & Save", Vector3(-2.5, 0.16, -18.5), Color(0.25, 0.92, 0.42), on_prop)
	add_interactable_prop(root, &"burn_switch", "Burn Protocol (Wipe Rack / -Heat)", Vector3(-5.2, 0.16, -16.2), Color(0.95, 0.22, 0.22), on_prop)

	return refs
