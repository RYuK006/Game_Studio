extends GdUnitTestSuite
## Unit tests for 4-ward boundary streaming and all 5 distinct Vespera Port endings.


func test_all_four_wards_resolve_cleanly() -> void:
	assert_str(String(WardStreamer.resolve_ward_id(Vector3(0.0, 0.0, 0.0)))).is_equal("saltline_vice")
	assert_str(String(WardStreamer.resolve_ward_id(Vector3(0.0, 0.0, 140.0)))).is_equal("berth_14")
	assert_str(String(WardStreamer.resolve_ward_id(Vector3(180.0, 0.0, 0.0)))).is_equal("glass_basin")
	assert_str(String(WardStreamer.resolve_ward_id(Vector3(-180.0, 0.0, 0.0)))).is_equal("undergrid")


func test_all_five_endings_reachable() -> void:
	# B: Informant
	GameState.flags.clear()
	HeatManager.paranoia = 0.0
	var f1: FactionTracker = FactionTracker.new()
	GameState.set_flag(&"plea_informant_active", true)
	assert_str(String(EndingResolver.resolve_ending(f1)["id"])).is_equal("the_informant")

	# C: Quiet Equity
	GameState.flags.clear()
	var f2: FactionTracker = FactionTracker.new()
	f2.adjust(&"aurelia_offshore", 30, 0)
	GameState.set_flag(&"aurelia_buyout_accepted", true)
	assert_str(String(EndingResolver.resolve_ending(f2)["id"])).is_equal("quiet_equity")

	# D: Scorched Fiber
	GameState.flags.clear()
	var f3: FactionTracker = FactionTracker.new()
	f3.adjust(&"nightlife_brokers", 10, 0)
	GameState.set_flag(&"sora_leak_published", true)
	assert_str(String(EndingResolver.resolve_ending(f3)["id"])).is_equal("scorched_fiber")

	# E: Empty Room
	GameState.flags.clear()
	var f4: FactionTracker = FactionTracker.new()
	f4.adjust(&"pelagic_cartel", -40, 20)
	f4.adjust(&"aurelia_offshore", -40, 20)
	f4.adjust(&"jctf", -40, 20)
	HeatManager.paranoia = 85.0
	assert_str(String(EndingResolver.resolve_ending(f4)["id"])).is_equal("empty_room")

	# A: King of Saltline
	GameState.flags.clear()
	HeatManager.paranoia = 10.0
	var f5: FactionTracker = FactionTracker.new()
	f5.adjust(&"pelagic_cartel", 40, 0)
	assert_str(String(EndingResolver.resolve_ending(f5)["id"])).is_equal("king_of_saltline")
