extends GdUnitTestSuite
## Unit test for NoirMinimap world-to-radar projection bounds.


func test_world_to_radar_stays_in_canvas() -> void:
	var c_size: Vector2 = Vector2(172.0, 172.0)
	var center: Vector2 = NoirMinimap.world_to_radar(Vector3.ZERO, c_size)
	assert_float(center.x).is_equal_approx(86.0, 0.5)
	assert_float(center.y).is_equal_approx(86.0, 0.5)

	var clamped: Vector2 = NoirMinimap.world_to_radar(Vector3(999.0, 0.0, -999.0), c_size)
	assert_float(clamped.x).is_equal_approx(172.0, 0.01)
	assert_float(clamped.y).is_equal_approx(0.0, 0.01)
