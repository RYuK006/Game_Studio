extends GdUnitTestSuite
## Unit tests verifying all 9 fictional OS verbs (scan, ping, route, mask, hijack, trip, pull, scrub, abort).


func before_test() -> void:
	HeatManager.heat_score = 0.0
	HeatManager.trace_exposure = 0.0
	LedgerService.hot_balance = 400.0
	LedgerService.hot_frozen = false
	PlatformSim._init_starter_nodes()
	GameState.flags.clear()


func test_all_nine_verbs_registered_and_flow() -> void:
	var cmds: TerminalCommands = TerminalCommands.new()
	assert_int(cmds.get_command_names().size()).is_equal(9)

	var graph: SubnetGraph = SubnetGraph.new()
	var ctx: Dictionary = {"graph": graph, "cctv_hijacked": false, "tripped_node": "", "abort_requested": false}

	assert_bool(bool(cmds.run_line("scan gateway", ctx)["ok"])).is_true()
	assert_bool(bool(graph.nodes["relay_01"]["discovered"])).is_true()
	assert_bool(bool(cmds.run_line("ping relay_01", ctx)["ok"])).is_true()
	assert_bool(bool(cmds.run_line("mask", ctx)["ok"])).is_true()
	assert_float(graph.mask_time_left).is_equal_approx(15.0, 0.01)

	assert_bool(bool(cmds.run_line("route gateway relay_01", ctx)["ok"])).is_true()
	assert_bool(bool(cmds.run_line("scan relay_01", ctx)["ok"])).is_true()
	assert_bool(bool(cmds.run_line("route relay_01 door_lock", ctx)["ok"])).is_true()
	assert_bool(bool(cmds.run_line("scan door_lock", ctx)["ok"])).is_true()
	assert_bool(bool(cmds.run_line("route door_lock data_vault", ctx)["ok"])).is_true()

	assert_bool(bool(cmds.run_line("hijack cam_hub", ctx)["ok"])).is_true()
	assert_bool(bool(ctx["cctv_hijacked"])).is_true()

	assert_bool(bool(cmds.run_line("trip power_bus", ctx)["ok"])).is_true()
	assert_bool(bool(PlatformSim.nodes["bunker_rack_01"]["powered"])).is_false()

	var hot_before: float = LedgerService.hot_balance
	assert_bool(bool(cmds.run_line("pull data_vault", ctx)["ok"])).is_true()
	assert_float(LedgerService.hot_balance).is_equal_approx(hot_before + 750.0, 0.01)
	assert_bool(bool(GameState.get_flag(&"intel_saltline_ledger", false))).is_true()

	var trace_before: float = graph.local_trace
	assert_bool(bool(cmds.run_line("scrub", ctx)["ok"])).is_true()
	assert_float(graph.local_trace).is_less(trace_before)

	assert_bool(bool(cmds.run_line("abort", ctx)["ok"])).is_true()
	assert_bool(bool(ctx["abort_requested"])).is_true()
