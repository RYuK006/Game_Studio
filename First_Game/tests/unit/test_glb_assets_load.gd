extends GdUnitTestSuite
## Verifies all exported GLB assets under res://assets/art/ load cleanly in Godot 4.7.2.


func test_all_exported_glbs_instantiate() -> void:
	var paths: Array[String] = [
		"res://assets/art/vehicles/coupe_mk4.glb",
		"res://assets/art/environment/harbor_skiffs.glb",
		"res://assets/art/environment/facade_4x4.glb",
		"res://assets/art/environment/alley_wall_8x4.glb",
		"res://assets/art/environment/curb_strip_4m.glb",
		"res://assets/art/environment/jersey_barrier.glb",
		"res://assets/art/environment/server_rack_unit.glb",
		"res://assets/art/environment/container_12m.glb",
	]
	for p: String in paths:
		assert_bool(ResourceLoader.exists(p)).is_true()
		var packed: PackedScene = load(p) as PackedScene
		assert_object(packed).is_not_null()
		var inst: Node = packed.instantiate()
		assert_object(inst).is_not_null()
		inst.free()
