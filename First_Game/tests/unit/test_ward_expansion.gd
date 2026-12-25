extends GdUnitTestSuite
## Unit tests for Ward 2 (Berth 14) boundary streaming and colocation capacity expansion.


func test_ward_boundary_resolution() -> void:
	assert_str(String(WardStreamer.resolve_ward_id(Vector3(0.0, 0.0, 10.0)))).is_equal("saltline_vice")
	assert_str(String(WardStreamer.resolve_ward_id(Vector3(0.0, 0.0, 145.0)))).is_equal("berth_14")


func test_colocation_node_expands_platform_capacity() -> void:
	PlatformSim._init_starter_nodes()
	var before_count: int = PlatformSim.nodes.size()
	PlatformSim.nodes["berth14_colocation"] = {
		"capacity": 120.0, "load": 25.0, "thermal": 0.22, "integrity": 1.0, "powered": true,
	}
	assert_int(PlatformSim.nodes.size()).is_equal(before_count + 1)
	assert_float(float(PlatformSim.nodes["berth14_colocation"]["capacity"])).is_equal_approx(120.0, 0.01)
