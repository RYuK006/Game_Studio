extends Node
## Fictional 3-bucket economy ledger (VSP-Fiat, Hot Ledger, Cold Hardware Wallets).
## Pure game-balance abstraction; models no real-world crypto or laundering procedures.

var fiat_balance: float = 1200.0
var hot_balance: float = 400.0
var hot_frozen: bool = false
var cold_wallets: Dictionary = {"safehouse_drive": 0.0}
var evidence_lockup: Dictionary = {}
var pending_shell_routes: Array[Dictionary] = []


func deposit_hot(amount: float, _source: StringName) -> void:
	if amount <= 0.0 or hot_frozen:
		return
	hot_balance += amount
	EventBus.ledger_updated.emit(fiat_balance, hot_balance, hot_frozen)


func spend_fiat(amount: float) -> bool:
	if amount < 0.0 or fiat_balance < amount:
		return false
	fiat_balance -= amount
	EventBus.ledger_updated.emit(fiat_balance, hot_balance, hot_frozen)
	return true


func freeze_hot_ledger(frozen: bool) -> void:
	hot_frozen = frozen
	EventBus.ledger_updated.emit(fiat_balance, hot_balance, hot_frozen)


func queue_shell_route(amount: float, front_id: StringName, fee_rate: float = 0.10, delay_min: float = 60.0) -> Error:
	if hot_frozen or amount <= 0.0 or amount > hot_balance:
		return ERR_CANT_ACQUIRE_RESOURCE
	hot_balance -= amount
	pending_shell_routes.append({
		"front_id": String(front_id),
		"net_amount": amount * (1.0 - clampf(fee_rate, 0.0, 0.5)),
		"ready_at_min": GameState.in_game_minutes + delay_min,
	})
	EventBus.ledger_updated.emit(fiat_balance, hot_balance, hot_frozen)
	return OK


func seize_location_assets(location_id: StringName) -> Dictionary:
	var seized: Dictionary = {"location": String(location_id), "fiat": 0.0, "cold": {}}
	var key: String = String(location_id)
	if cold_wallets.has(key) and float(cold_wallets[key]) > 0.0:
		seized["cold"][key] = cold_wallets[key]
		evidence_lockup[key] = float(evidence_lockup.get(key, 0.0)) + float(cold_wallets[key])
		cold_wallets[key] = 0.0
	return seized


func to_save_dict() -> Dictionary:
	return {
		"fiat_balance": fiat_balance,
		"hot_balance": hot_balance,
		"hot_frozen": hot_frozen,
		"cold_wallets": cold_wallets.duplicate(true),
		"evidence_lockup": evidence_lockup.duplicate(true),
		"pending_shell_routes": pending_shell_routes.duplicate(true),
	}


func from_save_dict(data: Dictionary) -> void:
	fiat_balance = float(data.get("fiat_balance", 0.0))
	hot_balance = float(data.get("hot_balance", 0.0))
	hot_frozen = bool(data.get("hot_frozen", false))
	var cw: Variant = data.get("cold_wallets", {})
	cold_wallets = cw.duplicate(true) if cw is Dictionary else {}
	var ev: Variant = data.get("evidence_lockup", {})
	evidence_lockup = ev.duplicate(true) if ev is Dictionary else {}
	pending_shell_routes.clear()
	var routes: Variant = data.get("pending_shell_routes", [])
	if routes is Array:
		for item: Variant in routes:
			if item is Dictionary:
				pending_shell_routes.append(item)
