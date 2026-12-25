extends GdUnitTestSuite
## Unit tests for the 5-beat Vertical Slice Prologue mission tracker.


func test_prologue_advances_in_order_and_rewards() -> void:
	GameState.flags.clear()
	LedgerService.fiat_balance = 500.0
	var tracker: PrologueMissionTracker = PrologueMissionTracker.new()
	assert_int(tracker.current_index).is_equal(0)

	# Out-of-order event should not skip beats.
	tracker.notify_event(&"nadia_meet")
	assert_int(tracker.current_index).is_equal(0)

	tracker.notify_event(&"os_route")
	tracker.notify_event(&"cctv_hijack")
	tracker.notify_event(&"sabotage")
	tracker.notify_event(&"garage_swap")
	assert_bool(tracker.finished).is_false()
	tracker.notify_event(&"nadia_meet")

	assert_bool(tracker.finished).is_true()
	assert_bool(bool(GameState.get_flag(&"prologue_complete", false))).is_true()
	assert_float(LedgerService.fiat_balance).is_equal_approx(1500.0, 0.01)
