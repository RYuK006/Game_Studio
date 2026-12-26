class_name GlassBasinAndUndergridBuilder
extends RefCounted
## Builds Ward 3: Glass Basin (East, X=+180) and Ward 4: Undergrid (West, X=-180).
## Houses Aurelia Mezzanine Suite (Marcus Bellamy) & Hardware Repair Arcade (Sora Min).


static func build_wards(root: Node3D, on_prop: Callable) -> Dictionary:
	var result: Dictionary = {}
	result["glass_basin"] = _build_glass_basin(root, on_prop)
	result["undergrid"] = _build_undergrid(root, on_prop)
	return result


static func _build_glass_basin(root: Node3D, on_prop: Callable) -> Node3D:
	var ward: Node3D = Node3D.new()
	ward.name = "Ward_03_GlassBasin"
	root.add_child(ward)

	var marble: StandardMaterial3D = Phase1GreyboxBuilder.make_mat(Color(0.18, 0.20, 0.24), 0.22, 0.14)
	var glass: StandardMaterial3D = Phase1GreyboxBuilder.make_mat(Color(0.10, 0.18, 0.26), 0.10, 0.65)
	var rail: StandardMaterial3D = Phase1GreyboxBuilder.make_mat(Color(0.28, 0.30, 0.34), 0.50, 0.35)
	var stripe: StandardMaterial3D = Phase1GreyboxBuilder.make_mat(Color(0.88, 0.76, 0.28), 0.45, 0.0)

	Phase1GreyboxBuilder.add_box(ward, "BasinPlaza", Vector3(180.0, -0.25, 0.0), Vector3(160.0, 0.5, 110.0), marble)
	Phase1GreyboxBuilder.add_box(ward, "BasinRailE", Vector3(259.5, 0.9, 0.0), Vector3(1.0, 1.8, 110.0), rail)
	Phase1GreyboxBuilder.add_box(ward, "BasinRailN", Vector3(180.0, 0.9, -54.5), Vector3(160.0, 1.8, 1.0), rail)
	Phase1GreyboxBuilder.add_box(ward, "BasinRailS", Vector3(180.0, 0.9, 54.5), Vector3(160.0, 1.8, 1.0), rail)

	for xi: int in range(10, 16):
		Phase1GreyboxBuilder.add_box(ward, "EastDash_%d" % xi, Vector3(xi * 10.0, 0.02, 6.0), Vector3(4.5, 0.02, 0.22), stripe, false)

	# Rain-streaked glass towers & skybridge
	Phase1GreyboxBuilder.add_box(ward, "TowerA", Vector3(198.0, 22.0, -34.0), Vector3(22.0, 44.0, 18.0), glass)
	Phase1GreyboxBuilder.add_box(ward, "TowerB", Vector3(230.0, 26.0, 24.0), Vector3(20.0, 52.0, 20.0), glass)
	Phase1GreyboxBuilder.add_box(ward, "Skybridge", Vector3(214.0, 14.0, -5.0), Vector3(8.0, 3.0, 44.0), glass, false)

	# Hero Interior 7: Aurelia Mezzanine Suite
	Phase1GreyboxBuilder.add_box(ward, "Aurelia_Back", Vector3(204.0, 2.5, -18.0), Vector3(18.0, 5.0, 0.4), glass)
	Phase1GreyboxBuilder.add_box(ward, "Aurelia_L", Vector3(195.0, 2.5, -11.0), Vector3(0.4, 5.0, 14.0), glass)
	Phase1GreyboxBuilder.add_box(ward, "Aurelia_R", Vector3(213.0, 2.5, -11.0), Vector3(0.4, 5.0, 14.0), glass)
	Phase1GreyboxBuilder.add_box(ward, "Aurelia_Roof", Vector3(204.0, 5.1, -11.0), Vector3(18.6, 0.3, 14.4), marble)
	Phase1GreyboxBuilder.add_box(ward, "Aurelia_Marquee", Vector3(204.0, 4.3, -4.1), Vector3(6.8, 0.4, 0.16), Phase1GreyboxBuilder.make_mat(Color(0.55, 0.85, 1.0), 0.2, 0.0, Color(0.55, 0.85, 1.0), 2.5), false)

	var l1: OmniLight3D = OmniLight3D.new()
	l1.position = Vector3(204.0, 4.0, -11.0)
	l1.light_color = Color(0.68, 0.88, 1.0)
	l1.light_energy = 3.2
	l1.omni_range = 24.0
	ward.add_child(l1)

	Phase1GreyboxBuilder.add_interactable_prop(
		ward,
		&"aurelia_contact",
		"Aurelia Mezzanine — Marcus Bellamy (Corporate Buyout)",
		Vector3(204.0, 0.0, -13.5),
		Color(0.55, 0.85, 1.0),
		on_prop
	)
	return ward


static func _build_undergrid(root: Node3D, on_prop: Callable) -> Node3D:
	var ward: Node3D = Node3D.new()
	ward.name = "Ward_04_Undergrid"
	root.add_child(ward)

	var slab: StandardMaterial3D = Phase1GreyboxBuilder.make_mat(Color(0.08, 0.09, 0.11), 0.58, 0.08)
	var wall: StandardMaterial3D = Phase1GreyboxBuilder.make_mat(Color(0.11, 0.11, 0.14), 0.72, 0.18)
	var rail: StandardMaterial3D = Phase1GreyboxBuilder.make_mat(Color(0.22, 0.24, 0.28), 0.60, 0.25)
	var stripe: StandardMaterial3D = Phase1GreyboxBuilder.make_mat(Color(0.72, 0.34, 0.98), 0.35, 0.0, Color(0.72, 0.34, 0.98), 1.2)

	Phase1GreyboxBuilder.add_box(ward, "UnderDeck", Vector3(-180.0, -0.25, 0.0), Vector3(160.0, 0.5, 110.0), slab)
	Phase1GreyboxBuilder.add_box(ward, "UnderRailW", Vector3(-259.5, 0.9, 0.0), Vector3(1.0, 1.8, 110.0), rail)
	Phase1GreyboxBuilder.add_box(ward, "UnderRailN", Vector3(-180.0, 0.9, -54.5), Vector3(160.0, 1.8, 1.0), rail)
	Phase1GreyboxBuilder.add_box(ward, "UnderRailS", Vector3(-180.0, 0.9, 54.5), Vector3(160.0, 1.8, 1.0), rail)

	for xi: int in range(-15, -9):
		Phase1GreyboxBuilder.add_box(ward, "WestDash_%d" % xi, Vector3(xi * 10.0, 0.02, 6.0), Vector3(4.5, 0.02, 0.22), stripe, false)

	# Hero Interior 8: Hardware Repair Arcade (Null-Meridian hub)
	Phase1GreyboxBuilder.add_box(ward, "Arcade_Back", Vector3(-200.0, 2.2, -18.0), Vector3(18.0, 4.4, 0.4), wall)
	Phase1GreyboxBuilder.add_box(ward, "Arcade_L", Vector3(-209.0, 2.2, -12.0), Vector3(0.4, 4.4, 12.0), wall)
	Phase1GreyboxBuilder.add_box(ward, "Arcade_R", Vector3(-191.0, 2.2, -12.0), Vector3(0.4, 4.4, 12.0), wall)
	Phase1GreyboxBuilder.add_box(ward, "Arcade_Roof", Vector3(-200.0, 4.5, -12.0), Vector3(18.6, 0.3, 12.4), wall)
	Phase1GreyboxBuilder.add_box(ward, "Arcade_Marquee", Vector3(-200.0, 3.8, -6.1), Vector3(6.4, 0.4, 0.16), Phase1GreyboxBuilder.make_mat(Color(0.75, 0.32, 1.0), 0.22, 0.0, Color(0.75, 0.32, 1.0), 2.5), false)

	var l2: OmniLight3D = OmniLight3D.new()
	l2.position = Vector3(-200.0, 3.5, -12.0)
	l2.light_color = Color(0.76, 0.42, 1.0)
	l2.light_energy = 3.4
	l2.omni_range = 24.0
	ward.add_child(l2)

	Phase1GreyboxBuilder.add_interactable_prop(
		ward,
		&"sora_contact",
		"Hardware Arcade — Sora Min (Null-Meridian Leak)",
		Vector3(-200.0, 0.0, -13.5),
		Color(0.76, 0.36, 1.0),
		on_prop
	)
	return ward
