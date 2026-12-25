extends GdUnitTestSuite
## Unit tests for FactionTracker clamping and dynamic Civic Spire interrogation exhibits.


func test_faction_trust_and_leverage_bounds() -> void:
	var f: FactionTracker = FactionTracker.new()
	f.adjust(&"pelagic_cartel", -180, 150)
	assert_int(f.get_trust(&"pelagic_cartel")).is_equal(-100)
	assert_int(f.get_leverage(&"pelagic_cartel")).is_equal(100)

	f.adjust(&"nightlife_brokers", 25, 10)
	assert_int(f.get_trust(&"nightlife_brokers")).is_equal(40)


func test_dynamic_interrogation_exhibits_reflect_flags() -> void:
	GameState.flags.clear()
	var base: PackedStringArray = FactionTracker.build_interrogation_exhibits()
	assert_int(base.size()).is_equal(1)

	GameState.set_flag(&"intel_saltline_ledger", true)
	GameState.set_flag(&"cctv_loop_active", true)
	GameState.set_flag(&"burned_safehouse_saltline", true)
	var loaded: PackedStringArray = FactionTracker.build_interrogation_exhibits()
	assert_int(loaded.size()).is_equal(3)
