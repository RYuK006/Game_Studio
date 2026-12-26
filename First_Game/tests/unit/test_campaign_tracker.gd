extends GdUnitTestSuite
## Unit tests for the full 12-beat CampaignTracker arc and save/load serialization.


func test_full_twelve_beat_campaign_and_bonuses() -> void:
	GameState.flags.clear()
	LedgerService.fiat_balance = 500.0
	var ct: CampaignTracker = CampaignTracker.new()
	assert_int(CampaignTracker.BEATS.size()).is_equal(12)

	for i: int in range(CampaignTracker.BEATS.size()):
		var bid: StringName = CampaignTracker.BEATS[i]["id"]
		ct.notify_event(bid)
		if i == 4:
			assert_bool(bool(GameState.get_flag(&"prologue_complete", false))).is_true()
			assert_float(LedgerService.fiat_balance).is_equal_approx(1500.0, 0.01)

	assert_bool(ct.finished).is_true()
	assert_bool(bool(GameState.get_flag(&"campaign_complete", false))).is_true()
	assert_float(LedgerService.fiat_balance).is_equal_approx(4000.0, 0.01)


func test_campaign_save_load_round_trip() -> void:
	var ct1: CampaignTracker = CampaignTracker.new()
	ct1.notify_event(&"os_route")
	ct1.notify_event(&"cctv_hijack")
	var snap: Dictionary = ct1.to_save_dict()

	var ct2: CampaignTracker = CampaignTracker.new()
	ct2.from_save_dict(snap)
	assert_int(ct2.current_index).is_equal(2)
	assert_bool(ct2.finished).is_false()
