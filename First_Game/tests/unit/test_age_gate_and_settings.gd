extends GdUnitTestSuite
## Unit tests for PauseSettingsUI render scale clamping.


func test_render_scale_clamp_bounds() -> void:
	assert_float(PauseSettingsUI.clamp_render_scale(0.1)).is_equal_approx(0.5, 0.001)
	assert_float(PauseSettingsUI.clamp_render_scale(0.77)).is_equal_approx(0.77, 0.001)
	assert_float(PauseSettingsUI.clamp_render_scale(2.5)).is_equal_approx(1.0, 0.001)
