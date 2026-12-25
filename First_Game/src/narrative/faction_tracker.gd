class_name FactionTracker
extends RefCounted
## Tracks Trust (-100..+100) and Leverage (0..100) for all 5 Vespera Port factions.

const FACTION_IDS: Array[StringName] = [
	&"pelagic_cartel",
	&"aurelia_offshore",
	&"jctf",
	&"null_meridian",
	&"nightlife_brokers",
]

var trust: Dictionary = {}
var leverage: Dictionary = {}


func _init() -> void:
	for fid: StringName in FACTION_IDS:
		trust[String(fid)] = 0
		leverage[String(fid)] = 0
	trust["nightlife_brokers"] = 15
	leverage["jctf"] = 10


func adjust(faction_id: StringName, trust_delta: int, leverage_delta: int = 0) -> void:
	var key: String = String(faction_id)
	trust[key] = clampi(int(trust.get(key, 0)) + trust_delta, -100, 100)
	leverage[key] = clampi(int(leverage.get(key, 0)) + leverage_delta, 0, 100)


func get_trust(faction_id: StringName) -> int:
	return int(trust.get(String(faction_id), 0))


func get_leverage(faction_id: StringName) -> int:
	return int(leverage.get(String(faction_id), 0))


static func build_interrogation_exhibits() -> PackedStringArray:
	var exhibits: PackedStringArray = PackedStringArray()
	if bool(GameState.get_flag(&"intel_saltline_ledger", false)):
		exhibits.append("EXHIBIT A: Extracted Saltline ledger fragment traced to your node.")
	if bool(GameState.get_flag(&"cctv_loop_active", false)):
		exhibits.append("EXHIBIT B: Looped street CCTV footage outside Velvet Circuit.")
	if bool(GameState.get_flag(&"burned_safehouse_saltline", false)):
		exhibits.append("EXHIBIT C: Scorched colocation drive pulled from Saltline storm gate.")
	if exhibits.is_empty():
		exhibits.append("EXHIBIT A: Circumstantial power draw logs at Saltline Vice.")
	return exhibits
