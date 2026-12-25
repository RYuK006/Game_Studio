extends GdUnitTestSuite
## Unit tests for fuji-drift math port (VehiclePhysicsMath) and 50x park/unpark NaN check.


func test_acceleration_and_wet_grip() -> void:
	var dry: VehiclePhysicsMath = VehiclePhysicsMath.new()
	var wet: VehiclePhysicsMath = VehiclePhysicsMath.new()
	for _i: int in range(240):
		var r_dry: Dictionary = dry.integrate_step(0.0, 1.0, 0.0, false, &"asphalt", 0.0)
		var r_wet: Dictionary = wet.integrate_step(0.0, 1.0, 0.0, false, &"asphalt", 0.85)
		assert_bool(bool(r_dry["is_finite"])).is_true()
		assert_bool(bool(r_wet["is_finite"])).is_true()
	assert_float(dry.forward).is_greater(12.0)
	assert_float(wet.forward).is_greater(10.0)


func test_handbrake_drift_stays_finite() -> void:
	var car: VehiclePhysicsMath = VehiclePhysicsMath.new()
	for _i: int in range(240):
		car.integrate_step(0.0, 1.0, 0.0, false, &"asphalt", 0.2)
	for _i: int in range(180):
		var r: Dictionary = car.integrate_step(0.85, 0.7, 0.0, true, &"asphalt", 0.2)
		assert_bool(bool(r["is_finite"])).is_true()
	assert_float(absf(car.yaw_rate)).is_greater(0.05)


func test_scrape_scrub_bounds() -> void:
	assert_float(VehiclePhysicsMath.scrape_scrub(0.0)).is_equal_approx(1.0, 0.001)
	assert_float(VehiclePhysicsMath.scrape_scrub(20.0)).is_equal_approx(0.48, 0.001)


func test_normal_turn_does_not_crab_walk() -> void:
	var car: VehiclePhysicsMath = VehiclePhysicsMath.new()
	for _i: int in range(180):
		var r: Dictionary = car.integrate_step(0.65, 0.55, 0.0, false, &"asphalt", 0.22)
		assert_bool(bool(r["is_finite"])).is_true()
	assert_float(car.forward).is_greater(4.0)
	assert_float(absf(car.sideways)).is_less(0.35)
	assert_float(car.yaw_rate).is_greater(0.1)


func test_vehicle_rig_50_park_unpark_cycles_zero_nan() -> void:
	var holder: Node3D = Node3D.new()
	add_child(holder)
	var rig: VehicleRig3D = VehicleRig3D.new()
	rig.position = Vector3(0.0, 1.0, 0.0)
	holder.add_child(rig)
	for _i: int in range(50):
		rig.set_parked(false)
		assert_bool(rig.is_transform_clean()).is_true()
		rig.set_parked(true)
		assert_bool(rig.is_transform_clean()).is_true()
	holder.free()
