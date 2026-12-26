extends GdUnitTestSuite
## Unit test covering all 6 flagship ward boundaries of Vespera Port.


func test_all_six_wards_resolve() -> void:
	assert_str(String(WardStreamer.resolve_ward_id(Vector3(0.0, 0.0, 0.0)))).is_equal("saltline_vice")
	assert_str(String(WardStreamer.resolve_ward_id(Vector3(0.0, 0.0, 150.0)))).is_equal("berth_14")
	assert_str(String(WardStreamer.resolve_ward_id(Vector3(180.0, 0.0, 0.0)))).is_equal("glass_basin")
	assert_str(String(WardStreamer.resolve_ward_id(Vector3(-180.0, 0.0, 0.0)))).is_equal("undergrid")
	assert_str(String(WardStreamer.resolve_ward_id(Vector3(0.0, 0.0, -165.0)))).is_equal("civic_spire")
	assert_str(String(WardStreamer.resolve_ward_id(Vector3(180.0, 0.0, 150.0)))).is_equal("breakwater_terrace")
