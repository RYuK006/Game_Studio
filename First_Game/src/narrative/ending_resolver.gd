class_name EndingResolver
extends RefCounted
## Evaluates all 5 distinct Vespera Port endings (A-E) plus modular epilogue summary cards.


static func resolve_ending(factions: FactionTracker) -> Dictionary:
	var pelagic: int = factions.get_trust(&"pelagic_cartel")
	var aurelia: int = factions.get_trust(&"aurelia_offshore")
	var brokers: int = factions.get_trust(&"nightlife_brokers")
	var null_m: int = factions.get_trust(&"null_meridian")
	var plea: bool = bool(GameState.get_flag(&"plea_informant_active", false))
	var buyout: bool = bool(GameState.get_flag(&"aurelia_buyout_accepted", false))
	var dumped: bool = bool(GameState.get_flag(&"sora_leak_published", false))

	var hostile_count: int = 0
	for fid: StringName in FactionTracker.FACTION_IDS:
		if factions.get_trust(fid) < 0:
			hostile_count += 1

	var ending_id: StringName
	var title: String
	var summary: String
	if plea:
		ending_id = &"the_informant"
		title = "ENDING B — THE INFORMANT"
		summary = "You turned over authenticated Nightjar logs to Agent Cruz. Pelagic and Aurelia fall in staged perp walks; you live quiet, broke, and paranoid in coastal relocation."
	elif buyout and aurelia >= 20:
		ending_id = &"quiet_equity"
		title = "ENDING C — QUIET EQUITY"
		summary = "Marcus Bellamy absorbed Nightjar under Aurelia's kill-switch. You carry a Breakwater keycard and legal immunity — complicit in burying every leak."
	elif dumped and brokers >= 10:
		ending_id = &"scorched_fiber"
		title = "ENDING D — SCORCHED FIBER"
		summary = "Leverage auctions wiped, Aurelia and Pelagic exposed simultaneously. Nadia and Koi escape clean as Vespera Port erupts into dock strikes and indictments."
	elif HeatManager.paranoia >= 70.0 and hostile_count >= 3:
		ending_id = &"empty_room"
		title = "ENDING E — EMPTY ROOM"
		summary = "Nobody extracts you. Alone behind unlit glass as sirens echo off the seawall, Nightjar forks itself under Null-Meridian — proving the machine outlives its architect."
	elif pelagic >= 20:
		ending_id = &"king_of_saltline"
		title = "ENDING A — KING OF SALTLINE"
		summary = "You absorbed Halvorsen's corridor behind reinforced bunker steel. Wealthy, untouchable on paper, permanently hunted — Nadia shutters Velvet Circuit and leaves town."
	elif null_m >= 20:
		ending_id = &"scorched_fiber"
		title = "ENDING D — SCORCHED FIBER"
		summary = "Null-Meridian broadcasts the unredacted dossier across Vespera Port. Your servers burn; your name becomes folklore on the Undergrid."
	else:
		ending_id = &"empty_room"
		title = "ENDING E — EMPTY ROOM"
		summary = "Half-measures left every faction holding leverage. Without a decisive alliance, the storm sweeps your bunker clean."

	var epilogues: PackedStringArray = PackedStringArray([
		"KOI (26): " + ("Relocated safely off-platform." if brokers >= 10 or dumped else "Identity still exposed in private auctions."),
		"NADIA (32): " + ("Kept Velvet Circuit independent." if brokers >= 15 and not buyout else "Shuttered the club and left Vespera Port."),
		"SALTLINE VICE: " + ("Under your quiet syndicate rule." if ending_id == &"king_of_saltline" else "Patrols doubled along the seawall."),
	])
	return {"id": ending_id, "title": title, "summary": summary, "epilogues": epilogues}
