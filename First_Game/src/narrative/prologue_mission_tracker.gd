class_name PrologueMissionTracker
extends RefCounted
## 5-beat Vertical Slice Prologue ("Dead Drop, Live Rack") guiding players across all 3 loops.

signal objective_changed(index: int, title: String, completed: bool)
signal prologue_completed()

const BEATS: Array[Dictionary] = [
	{"id": &"os_route", "title": "1/5  Open Nightjar OS [TAB] & route into relay_01"},
	{"id": &"cctv_hijack", "title": "2/5  Hijack street CCTV (hijack cam_hub)"},
	{"id": &"sabotage", "title": "3/5  Trigger Fuse Box or Wi-Fi Drop outside"},
	{"id": &"garage_swap", "title": "4/5  Drive west to Garage & swap plates [E]"},
	{"id": &"nadia_meet", "title": "5/5  Visit Velvet Circuit (east) & talk to Nadia [E]"},
]

var current_index: int = 0
var finished: bool = false


func get_current_title() -> String:
	if finished:
		return "PROLOGUE COMPLETE  —  Free Roam / Act I Hook Ready"
	return str(BEATS[clampi(current_index, 0, BEATS.size() - 1)]["title"])


func notify_event(beat_id: StringName) -> void:
	if finished:
		return
	var expected: StringName = BEATS[current_index]["id"]
	if beat_id != expected:
		return
	current_index += 1
	if current_index >= BEATS.size():
		finished = true
		GameState.set_flag(&"prologue_complete", true)
		LedgerService.fiat_balance += 1000.0
		EventBus.ledger_updated.emit(LedgerService.fiat_balance, LedgerService.hot_balance, LedgerService.hot_frozen)
		objective_changed.emit(current_index, get_current_title(), true)
		prologue_completed.emit()
	else:
		objective_changed.emit(current_index, get_current_title(), false)
