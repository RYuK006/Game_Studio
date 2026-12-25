extends GdUnitTestSuite
## Unit test for Evidence Lockup seizure and recovery round-trip.


func test_seize_and_reclaim_cold_wallet() -> void:
	LedgerService.cold_wallets = {"safehouse_drive": 800.0}
	LedgerService.evidence_lockup.clear()
	LedgerService.seize_location_assets(&"safehouse_drive")
	assert_float(float(LedgerService.cold_wallets["safehouse_drive"])).is_equal_approx(0.0, 0.01)
	assert_float(float(LedgerService.evidence_lockup["safehouse_drive"])).is_equal_approx(800.0, 0.01)

	# Simulate reclaiming from Evidence Lockup crate in Holding Wing.
	var reclaimed: float = float(LedgerService.evidence_lockup.get("safehouse_drive", 0.0))
	LedgerService.cold_wallets["safehouse_drive"] = float(LedgerService.cold_wallets.get("safehouse_drive", 0.0)) + reclaimed
	LedgerService.evidence_lockup["safehouse_drive"] = 0.0
	assert_float(float(LedgerService.cold_wallets["safehouse_drive"])).is_equal_approx(800.0, 0.01)
	assert_float(float(LedgerService.evidence_lockup["safehouse_drive"])).is_equal_approx(0.0, 0.01)
