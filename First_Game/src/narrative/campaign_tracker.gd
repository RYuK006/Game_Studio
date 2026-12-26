class_name CampaignTracker
extends RefCounted
## Full 12-beat Vespera Port campaign arc across all 6 flagship wards -> EndingResolver.
## Persists cleanly via to_save_dict() / from_save_dict() inside SaveSystem.

signal beat_changed(index: int, title: String, target_pos: Vector3, finished: bool)
signal campaign_completed()

const BEATS: Array[Dictionary] = [
	{"id": &"os_route", "act": "PROLOGUE", "title": "Route Nightjar OS into relay_01 [TAB]", "pos": Vector3(4.2, 0.2, -16.9)},
	{"id": &"cctv_hijack", "act": "PROLOGUE", "title": "Hijack Saltline CCTV (hijack cam_hub)", "pos": Vector3(4.2, 0.2, -16.9)},
	{"id": &"sabotage", "act": "PROLOGUE", "title": "Flip exterior Fuse Box or Wi-Fi Drop [E]", "pos": Vector3(-8.7, 0.2, -14.5)},
	{"id": &"garage_swap", "act": "PROLOGUE", "title": "Garage (west): swap plates [E]", "pos": Vector3(-34.0, 0.2, -19.5)},
	{"id": &"nadia_meet", "act": "PROLOGUE", "title": "Velvet Circuit (east): meet Nadia [E]", "pos": Vector3(36.0, 0.2, -19.5)},
	{"id": &"berth_coloc", "act": "ACT I", "title": "Berth 14 (south): inspect Warehouse 07 [E]", "pos": Vector3(-48.0, 0.2, 168.0)},
	{"id": &"halvorsen_meet", "act": "ACT I", "title": "Berth 14: meet Viktor Halvorsen [E]", "pos": Vector3(48.0, 0.2, 168.5)},
	{"id": &"sora_meet", "act": "ACT I", "title": "Undergrid (west): meet Sora Min [E]", "pos": Vector3(-200.0, 0.2, -13.5)},
	{"id": &"bellamy_meet", "act": "ACT II", "title": "Glass Basin (east): meet Marcus Bellamy [E]", "pos": Vector3(204.0, 0.2, -13.5)},
	{"id": &"koi_meet", "act": "ACT II", "title": "Breakwater Terrace (SE): check on Koi [E]", "pos": Vector3(180.0, 0.2, 141.0)},
	{"id": &"cruz_meet", "act": "ACT III", "title": "Civic Spire (north): meet Agent Cruz [E]", "pos": Vector3(0.0, 0.2, -179.0)},
	{"id": &"finale_resolve", "act": "ACT III", "title": "Open Dossier [M] -> trigger FINALE", "pos": Vector3(0.0, 0.2, -14.5)},
]

var current_index: int = 0
var finished: bool = false


func get_current_act() -> String:
	if finished:
		return "EPILOGUE"
	return str(BEATS[clampi(current_index, 0, BEATS.size() - 1)]["act"])


func get_current_title() -> String:
	if finished:
		return "CAMPAIGN COMPLETE  —  Free Roam / Replay [M]"
	var b: Dictionary = BEATS[clampi(current_index, 0, BEATS.size() - 1)]
	return "%s (%d/%d)  %s" % [str(b["act"]), current_index + 1, BEATS.size(), str(b["title"])]


func get_target_position() -> Vector3:
	if finished:
		return Vector3.ZERO
	return BEATS[clampi(current_index, 0, BEATS.size() - 1)]["pos"]


func notify_event(beat_id: StringName) -> void:
	if finished:
		return
	# Allow matching the active beat (plus soft auto-advance if already completed via GameState flag)
	var expected: StringName = BEATS[current_index]["id"]
	if beat_id != expected:
		return
	current_index += 1
	if current_index >= BEATS.size():
		finished = true
		GameState.set_flag(&"campaign_complete", true)
		LedgerService.fiat_balance += 2500.0
		EventBus.ledger_updated.emit(LedgerService.fiat_balance, LedgerService.hot_balance, LedgerService.hot_frozen)
		beat_changed.emit(current_index, get_current_title(), Vector3.ZERO, true)
		campaign_completed.emit()
	else:
		# Award Prologue completion bonus at beat 5
		if current_index == 5:
			GameState.set_flag(&"prologue_complete", true)
			LedgerService.fiat_balance += 1000.0
			EventBus.ledger_updated.emit(LedgerService.fiat_balance, LedgerService.hot_balance, LedgerService.hot_frozen)
		beat_changed.emit(current_index, get_current_title(), get_target_position(), false)


func to_save_dict() -> Dictionary:
	return {"current_index": current_index, "finished": finished}


func from_save_dict(data: Dictionary) -> void:
	current_index = clampi(int(data.get("current_index", 0)), 0, BEATS.size())
	finished = bool(data.get("finished", false))
	beat_changed.emit(current_index, get_current_title(), get_target_position(), finished)
