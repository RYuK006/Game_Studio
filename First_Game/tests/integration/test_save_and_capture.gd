extends GdUnitTestSuite
## Integration tests for SaveSystem atomic round-trip and CaptureArcController outcomes.


func test_save_load_round_trip() -> void:
	GameState.set_flag(&"test_flag_alpha", true)
	LedgerService.fiat_balance = 3333.0
	LedgerService.cold_wallets["safehouse_drive"] = 999.0
	HeatManager.heat_score = 44.0

	assert_int(SaveSystem.save_slot(9)).is_equal(OK)
	GameState.flags.clear()
	LedgerService.fiat_balance = 0.0
	LedgerService.cold_wallets["safehouse_drive"] = 0.0
	HeatManager.heat_score = 0.0

	assert_int(SaveSystem.load_slot(9)).is_equal(OK)
	assert_bool(bool(GameState.get_flag(&"test_flag_alpha", false))).is_true()
	assert_float(LedgerService.fiat_balance).is_equal_approx(3333.0, 0.01)
	assert_float(float(LedgerService.cold_wallets["safehouse_drive"])).is_equal_approx(999.0, 0.01)
	assert_float(HeatManager.heat_score).is_equal_approx(44.0, 0.01)


func test_capture_arc_seizure_and_plea_deal() -> void:
	LedgerService.cold_wallets["safehouse_drive"] = 450.0
	LedgerService.evidence_lockup.clear()
	GameState.mode = GameState.GameMode.FREE_ROAM
	var cap: CaptureArcController = CaptureArcController.new()
	add_child(cap)
	cap.open_capture_arc({"reason": "unit_test"})
	assert_float(float(LedgerService.evidence_lockup.get("safehouse_drive", 0.0))).is_equal_approx(450.0, 0.01)
	assert_bool(LedgerService.hot_frozen).is_true()
	cap.resolve(&"plea_deal")
	assert_bool(bool(GameState.get_flag(&"plea_informant_active", false))).is_true()
	assert_bool(LedgerService.hot_frozen).is_false()
	assert_int(GameState.mode).is_equal(GameState.GameMode.FREE_ROAM)
	cap.free()
