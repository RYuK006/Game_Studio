extends Node
## Versioned atomic JSON save/load manager (user://saves/slot_XX.sav).

const SAVE_DIR: String = "user://saves/"
const CURRENT_SCHEMA_VERSION: int = 1


func save_slot(slot: int) -> Error:
	DirAccess.make_dir_recursive_absolute(SAVE_DIR)
	var payload: Dictionary = {
		"schema_version": CURRENT_SCHEMA_VERSION,
		"game_state": GameState.to_save_dict(),
		"platform_sim": PlatformSim.to_save_dict(),
		"ledger_service": LedgerService.to_save_dict(),
		"heat_manager": HeatManager.to_save_dict(),
	}
	var json_text: String = JSON.stringify(payload, "\t")
	var tmp_path: String = SAVE_DIR + "slot_%02d.sav.tmp" % slot
	var final_path: String = SAVE_DIR + "slot_%02d.sav" % slot
	var file: FileAccess = FileAccess.open(tmp_path, FileAccess.WRITE)
	if file == null:
		return FileAccess.get_open_error()
	file.store_string(json_text)
	file.close()
	return DirAccess.rename_absolute(tmp_path, final_path)


func load_slot(slot: int) -> Error:
	var final_path: String = SAVE_DIR + "slot_%02d.sav" % slot
	if not FileAccess.file_exists(final_path):
		return ERR_FILE_NOT_FOUND
	var file: FileAccess = FileAccess.open(final_path, FileAccess.READ)
	if file == null:
		return FileAccess.get_open_error()
	var parsed: Variant = JSON.parse_string(file.get_as_text())
	file.close()
	if not (parsed is Dictionary):
		return ERR_PARSE_ERROR
	var data: Dictionary = migrate(parsed, int(parsed.get("schema_version", 1)))
	GameState.from_save_dict(data.get("game_state", {}))
	PlatformSim.from_save_dict(data.get("platform_sim", {}))
	LedgerService.from_save_dict(data.get("ledger_service", {}))
	HeatManager.from_save_dict(data.get("heat_manager", {}))
	return OK


func migrate(data: Dictionary, from_ver: int) -> Dictionary:
	# Future schema upgrades live here deterministically.
	if from_ver == CURRENT_SCHEMA_VERSION:
		return data
	return data
