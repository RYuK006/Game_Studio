class_name Berth14WardBuilder
extends RefCounted
## Builds Ward 2: Berth 14 (Container Docks) south of Saltline Vice at Z=+150 m.
## Houses Freight Warehouse 07 (colocation cage unlock) & Seawall Radio Shack (Halvorsen meet).


static func build_ward(root: Node3D, on_prop: Callable) -> Node3D:
	var ward: Node3D = Node3D.new()
	ward.name = "Ward_02_Berth14"
	root.add_child(ward)

	var concrete_mat: StandardMaterial3D = Phase1GreyboxBuilder.make_mat(Color(0.11, 0.12, 0.14), 0.52, 0.06)
	var wall_mat: StandardMaterial3D = Phase1GreyboxBuilder.make_mat(Color(0.10, 0.12, 0.15), 0.65, 0.25)
	var rust_red: StandardMaterial3D = Phase1GreyboxBuilder.make_mat(Color(0.36, 0.12, 0.10), 0.70, 0.35)
	var navy_steel: StandardMaterial3D = Phase1GreyboxBuilder.make_mat(Color(0.08, 0.14, 0.24), 0.65, 0.35)
	var teal_steel: StandardMaterial3D = Phase1GreyboxBuilder.make_mat(Color(0.08, 0.24, 0.22), 0.68, 0.30)
	var crane_mat: StandardMaterial3D = Phase1GreyboxBuilder.make_mat(Color(0.68, 0.42, 0.10), 0.55, 0.55)
	var stripe_mat: StandardMaterial3D = Phase1GreyboxBuilder.make_mat(Color(0.88, 0.76, 0.28), 0.45, 0.0)

	# Concrete apron (160x100 m) + connecting causeway bridge from Saltline Vice (Z=+100..+105)
	Phase1GreyboxBuilder.add_box(ward, "DockApron", Vector3(0.0, -0.25, 150.0), Vector3(160.0, 0.5, 100.0), concrete_mat)
	Phase1GreyboxBuilder.add_box(ward, "DockRailS", Vector3(0.0, 0.85, 199.5), Vector3(160.0, 1.7, 1.0), crane_mat)
	Phase1GreyboxBuilder.add_box(ward, "DockRailW", Vector3(-79.5, 0.85, 150.0), Vector3(1.0, 1.7, 100.0), crane_mat)
	Phase1GreyboxBuilder.add_box(ward, "DockRailE", Vector3(79.5, 0.85, 150.0), Vector3(1.0, 1.7, 100.0), crane_mat)

	# Causeway lane dashes from Z=90..140
	for zi: int in range(9, 14):
		Phase1GreyboxBuilder.add_box(ward, "CausewayDash_%d" % zi, Vector3(0.0, 0.02, zi * 10.0), Vector3(0.22, 0.02, 4.5), stripe_mat, false)

	# Shipping container stacks (tactical cover alleys)
	Phase1GreyboxBuilder.add_box(ward, "Container_01", Vector3(-22.0, 1.4, 134.0), Vector3(12.0, 2.8, 2.6), rust_red)
	Phase1GreyboxBuilder.add_box(ward, "Container_02", Vector3(-22.0, 4.2, 134.0), Vector3(12.0, 2.8, 2.6), navy_steel)
	Phase1GreyboxBuilder.add_box(ward, "Container_03", Vector3(-36.0, 1.4, 144.0), Vector3(2.6, 2.8, 12.0), teal_steel)
	Phase1GreyboxBuilder.add_box(ward, "Container_04", Vector3(20.0, 1.4, 138.0), Vector3(12.0, 2.8, 2.6), navy_steel)
	Phase1GreyboxBuilder.add_box(ward, "Container_05", Vector3(26.0, 1.4, 152.0), Vector3(12.0, 2.8, 2.6), rust_red)

	# Harbor Gantry Crane silhouette (no collision on upper arm)
	Phase1GreyboxBuilder.add_box(ward, "CraneLegL", Vector3(-18.0, 10.0, 182.0), Vector3(1.6, 20.0, 1.6), crane_mat)
	Phase1GreyboxBuilder.add_box(ward, "CraneLegR", Vector3(18.0, 10.0, 182.0), Vector3(1.6, 20.0, 1.6), crane_mat)
	Phase1GreyboxBuilder.add_box(ward, "CraneBoom", Vector3(0.0, 19.5, 182.0), Vector3(46.0, 1.8, 2.2), crane_mat, false)

	# Hero Interior 5: Freight Warehouse 07 (West dock)
	Phase1GreyboxBuilder.add_box(ward, "WH07_Back", Vector3(-48.0, 2.5, 174.0), Vector3(22.0, 5.0, 0.4), wall_mat)
	Phase1GreyboxBuilder.add_box(ward, "WH07_L", Vector3(-59.0, 2.5, 166.0), Vector3(0.4, 5.0, 16.0), wall_mat)
	Phase1GreyboxBuilder.add_box(ward, "WH07_R", Vector3(-37.0, 2.5, 166.0), Vector3(0.4, 5.0, 16.0), wall_mat)
	Phase1GreyboxBuilder.add_box(ward, "WH07_Roof", Vector3(-48.0, 5.1, 166.0), Vector3(22.6, 0.3, 16.4), wall_mat)
	Phase1GreyboxBuilder.add_box(ward, "WH07_Marquee", Vector3(-48.0, 4.4, 158.1), Vector3(6.4, 0.45, 0.16), Phase1GreyboxBuilder.make_mat(Color(1.0, 0.62, 0.18), 0.25, 0.0, Color(1.0, 0.62, 0.18), 2.4), false)

	# Hero Interior 6: Seawall Radio Shack (East dock)
	Phase1GreyboxBuilder.add_box(ward, "Radio_Back", Vector3(48.0, 2.0, 172.0), Vector3(12.0, 4.0, 0.4), wall_mat)
	Phase1GreyboxBuilder.add_box(ward, "Radio_L", Vector3(42.0, 2.0, 167.0), Vector3(0.4, 4.0, 10.0), wall_mat)
	Phase1GreyboxBuilder.add_box(ward, "Radio_R", Vector3(54.0, 2.0, 167.0), Vector3(0.4, 4.0, 10.0), wall_mat)
	Phase1GreyboxBuilder.add_box(ward, "Radio_Roof", Vector3(48.0, 4.1, 167.0), Vector3(12.4, 0.3, 10.4), wall_mat)
	Phase1GreyboxBuilder.add_box(ward, "Radio_Marquee", Vector3(48.0, 3.4, 162.1), Vector3(4.8, 0.38, 0.14), Phase1GreyboxBuilder.make_mat(Color(0.95, 0.24, 0.28), 0.25, 0.0, Color(0.95, 0.24, 0.28), 2.4), false)

	# Budget-safe dock floodlights (2 total)
	var fl1: OmniLight3D = OmniLight3D.new()
	fl1.position = Vector3(-48.0, 4.2, 164.0)
	fl1.light_color = Color(1.0, 0.72, 0.34)
	fl1.light_energy = 3.5
	fl1.omni_range = 28.0
	ward.add_child(fl1)

	var fl2: OmniLight3D = OmniLight3D.new()
	fl2.position = Vector3(48.0, 3.4, 166.0)
	fl2.light_color = Color(0.95, 0.30, 0.34)
	fl2.light_energy = 3.2
	fl2.omni_range = 24.0
	ward.add_child(fl2)

	AssetPropHelper.try_spawn_glb(ward, "res://assets/art/environment/server_rack_unit.glb", "WH07_RackA", Vector3(-52.5, 0.0, 170.5))
	AssetPropHelper.try_spawn_glb(ward, "res://assets/art/environment/server_rack_unit.glb", "WH07_RackB", Vector3(-50.5, 0.0, 170.5))
	Phase1GreyboxBuilder.add_interactable_prop(
		ward,
		&"berth14_colocation",
		"Rent Colocation Cage (+120 Capacity | 600 Fiat)",
		Vector3(-48.0, 0.0, 168.0),
		Color(0.24, 0.90, 0.85),
		on_prop
	)
	Phase1GreyboxBuilder.add_interactable_prop(
		ward,
		&"halvorsen_contact",
		"Seawall Radio — Viktor Halvorsen (Pelagic Cartel)",
		Vector3(48.0, 0.0, 168.5),
		Color(0.95, 0.24, 0.28),
		on_prop
	)
	return ward
