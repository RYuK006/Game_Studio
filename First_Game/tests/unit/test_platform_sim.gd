extends GdUnitTestSuite
## Unit tests for Loop 1 (PlatformSim), LedgerService, and HeatManager.


func before_test() -> void:
	GameState.flags.clear()
	GameState.in_game_minutes = 22.0 * 60.0
	PlatformSim._init_starter_nodes()
	PlatformSim.set_policy(&"default_salon", PlatformSim.PolicyTier.CONSERVATIVE)
	LedgerService.fiat_balance = 1200.0
	LedgerService.hot_balance = 400.0
	LedgerService.hot_frozen = false
	LedgerService.cold_wallets = {"safehouse_drive": 500.0}
	LedgerService.evidence_lockup.clear()
	LedgerService.pending_shell_routes.clear()
	HeatManager.heat_score = 0.0
	HeatManager.trace_exposure = 0.0
	HeatManager.paranoia = 0.0
	HeatManager.active_raid_location = &""
	HeatManager.raid_time_remaining = 0.0


func test_platform_tick_and_policy_scaling() -> void:
	var start_hot: float = LedgerService.hot_balance
	PlatformSim.set_policy(&"default_salon", PlatformSim.PolicyTier.SYNDICATE_COERCED)
	PlatformSim.tick(60.0) # 1 in-game hour
	assert_float(LedgerService.hot_balance).is_greater(start_hot)
	assert_float(HeatManager.heat_score).is_equal_approx(3.2, 0.01)
	assert_float(HeatManager.paranoia).is_equal_approx(0.65, 0.01)


func test_power_loss_drops_uptime() -> void:
	PlatformSim.set_node_power(&"bunker_rack_01", false)
	PlatformSim.set_node_power(&"safehouse_mini", false)
	PlatformSim.set_node_power(&"garage_proxy", false)
	PlatformSim.tick(5.0)
	assert_float(PlatformSim.uptime_pct).is_equal_approx(0.0, 0.001)


func test_ledger_shell_route_and_freeze() -> void:
	var ok_err: Error = LedgerService.queue_shell_route(200.0, &"dockside_import", 0.10, 60.0)
	assert_int(ok_err).is_equal(OK)
	assert_float(LedgerService.hot_balance).is_equal_approx(200.0, 0.01)
	assert_int(LedgerService.pending_shell_routes.size()).is_equal(1)

	LedgerService.freeze_hot_ledger(true)
	var fail_err: Error = LedgerService.queue_shell_route(50.0, &"dockside_import", 0.10, 60.0)
	assert_int(fail_err).is_not_equal(OK)


func test_heat_tier_escalation_and_burn_protocol() -> void:
	HeatManager.add_heat(90.0, HeatManager.HeatVector.PLATFORM_POLICY)
	assert_int(HeatManager.current_tier).is_equal(4)
	HeatManager.add_heat(10.0, HeatManager.HeatVector.STREET_VIOLENCE)
	assert_int(HeatManager.current_tier).is_equal(5)
	assert_bool(LedgerService.hot_frozen).is_true()

	HeatManager.execute_burn_protocol(&"safehouse_saltline")
	assert_bool(bool(GameState.get_flag(&"burned_safehouse_saltline", false))).is_true()
	assert_float(HeatManager.heat_score).is_equal_approx(65.0, 0.01)
