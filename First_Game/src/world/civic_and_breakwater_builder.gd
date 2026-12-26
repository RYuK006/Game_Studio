class_name CivicAndBreakwaterBuilder
extends RefCounted
## Builds Ward 5: Civic Spire (North, Z=-165) and Ward 6: Breakwater Terrace (SE, X=+180, Z=+150).
## Completes all 6 flagship wards of Vespera Port.


static func build_wards(root: Node3D, on_prop: Callable) -> Dictionary:
	return {
		"civic_spire": _build_civic_spire(root, on_prop),
		"breakwater_terrace": _build_breakwater(root, on_prop),
	}


static func _build_civic_spire(root: Node3D, on_prop: Callable) -> Node3D:
	var ward: Node3D = Node3D.new()
	ward.name = "Ward_05_CivicSpire"
	root.add_child(ward)

	var limestone: StandardMaterial3D = Phase1GreyboxBuilder.make_mat(Color(0.24, 0.24, 0.26), 0.72, 0.04)
	var plaza_mat: StandardMaterial3D = Phase1GreyboxBuilder.make_mat(Color(0.15, 0.16, 0.18), 0.48, 0.06)
	var stripe: StandardMaterial3D = Phase1GreyboxBuilder.make_mat(Color(0.26, 0.56, 0.98), 0.30, 0.0, Color(0.26, 0.56, 0.98), 1.4)

	Phase1GreyboxBuilder.add_box(ward, "CivicPlaza", Vector3(0.0, -0.25, -165.0), Vector3(150.0, 0.5, 110.0), plaza_mat)
	Phase1GreyboxBuilder.add_box(ward, "CivicRailN", Vector3(0.0, 0.9, -219.5), Vector3(150.0, 1.8, 1.0), limestone)
	Phase1GreyboxBuilder.add_box(ward, "CivicRailW", Vector3(-74.5, 0.9, -165.0), Vector3(1.0, 1.8, 110.0), limestone)
	Phase1GreyboxBuilder.add_box(ward, "CivicRailE", Vector3(74.5, 0.9, -165.0), Vector3(1.0, 1.8, 110.0), limestone)

	for zi: int in range(-14, -9):
		Phase1GreyboxBuilder.add_box(ward, "NorthDash_%d" % zi, Vector3(0.0, 0.02, zi * 10.0), Vector3(0.22, 0.02, 4.5), stripe, false)

	# Brutalist Civic Spire tower + Field Office foyer
	Phase1GreyboxBuilder.add_box(ward, "SpireMonolith", Vector3(0.0, 20.0, -196.0), Vector3(26.0, 40.0, 18.0), limestone)
	Phase1GreyboxBuilder.add_box(ward, "Foyer_L", Vector3(-11.0, 2.4, -178.0), Vector3(0.5, 4.8, 14.0), limestone)
	Phase1GreyboxBuilder.add_box(ward, "Foyer_R", Vector3(11.0, 2.4, -178.0), Vector3(0.5, 4.8, 14.0), limestone)
	Phase1GreyboxBuilder.add_box(ward, "Foyer_Roof", Vector3(0.0, 4.9, -178.0), Vector3(22.6, 0.3, 14.6), limestone)
	Phase1GreyboxBuilder.add_box(ward, "Foyer_Marquee", Vector3(0.0, 4.1, -171.2), Vector3(6.8, 0.42, 0.16), stripe, false)

	var l1: OmniLight3D = OmniLight3D.new()
	l1.position = Vector3(0.0, 3.8, -176.0)
	l1.light_color = Color(0.32, 0.62, 1.0)
	l1.light_energy = 3.4
	l1.omni_range = 26.0
	ward.add_child(l1)

	Phase1GreyboxBuilder.add_interactable_prop(
		ward,
		&"cruz_contact",
		"Civic Spire — Special Agent Hannah Cruz (JCTF)",
		Vector3(0.0, 0.0, -179.0),
		Color(0.26, 0.56, 0.98),
		on_prop
	)
	return ward


static func _build_breakwater(root: Node3D, on_prop: Callable) -> Node3D:
	var ward: Node3D = Node3D.new()
	ward.name = "Ward_06_BreakwaterTerrace"
	root.add_child(ward)

	var teak: StandardMaterial3D = Phase1GreyboxBuilder.make_mat(Color(0.26, 0.18, 0.13), 0.58, 0.04)
	var villa_glass: StandardMaterial3D = Phase1GreyboxBuilder.make_mat(Color(0.16, 0.24, 0.30), 0.12, 0.55)
	var water_mat: StandardMaterial3D = Phase1GreyboxBuilder.make_mat(Color(0.03, 0.08, 0.14), 0.08, 0.30)

	# Coastal terrace + marina boardwalk + real exported harbor_skiffs.glb
	Phase1GreyboxBuilder.add_box(ward, "BreakwaterDeck", Vector3(180.0, -0.25, 150.0), Vector3(140.0, 0.5, 100.0), teak)
	Phase1GreyboxBuilder.add_box(ward, "MarinaWater", Vector3(180.0, -0.65, 220.0), Vector3(160.0, 0.2, 60.0), water_mat, false)
	AssetPropHelper.try_spawn_glb(ward, "res://assets/art/environment/harbor_skiffs.glb", "MarinaSkiffs", Vector3(180.0, -0.55, 212.0))

	# Cliffside Glasshouse Villa
	Phase1GreyboxBuilder.add_box(ward, "Villa_Back", Vector3(180.0, 2.5, 134.0), Vector3(20.0, 5.0, 0.4), villa_glass)
	Phase1GreyboxBuilder.add_box(ward, "Villa_L", Vector3(170.0, 2.5, 141.0), Vector3(0.4, 5.0, 14.0), villa_glass)
	Phase1GreyboxBuilder.add_box(ward, "Villa_R", Vector3(190.0, 2.5, 141.0), Vector3(0.4, 5.0, 14.0), villa_glass)
	Phase1GreyboxBuilder.add_box(ward, "Villa_Roof", Vector3(180.0, 5.1, 141.0), Vector3(20.6, 0.3, 14.6), teak)
	Phase1GreyboxBuilder.add_box(ward, "Villa_Marquee", Vector3(180.0, 4.3, 148.1), Vector3(6.4, 0.4, 0.16), Phase1GreyboxBuilder.make_mat(Color(0.98, 0.80, 0.34), 0.2, 0.0, Color(0.98, 0.80, 0.34), 2.2), false)

	var l2: OmniLight3D = OmniLight3D.new()
	l2.position = Vector3(180.0, 3.8, 142.0)
	l2.light_color = Color(1.0, 0.82, 0.46)
	l2.light_energy = 3.2
	l2.omni_range = 26.0
	ward.add_child(l2)

	Phase1GreyboxBuilder.add_interactable_prop(
		ward,
		&"koi_contact",
		"Glasshouse Villa — Devon 'Koi' Park (26)",
		Vector3(180.0, 0.0, 141.0),
		Color(0.98, 0.80, 0.34),
		on_prop
	)
	return ward
