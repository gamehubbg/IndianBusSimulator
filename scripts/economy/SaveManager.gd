extends Node
## Persistent career save system (money, XP, owned buses, upgrades, drivers, achievements).

const SAVE_PATH := "user://indian_bus_save.json"

var data: Dictionary = {}


func _ready() -> void:
	load_game()


func _default_data() -> Dictionary:
	return {
		"money": 15000,
		"xp": 0,
		"company_name": "Bharat Roadways Pvt. Ltd.",
		"owned_buses": ["tata_starbus"],
		"selected_bus_id": "tata_starbus",
		"hired_drivers": 0,
		"missions_completed": 0,
		"total_passengers": 0,
		"total_km": 0.0,
		"upgrades": {
			"engine": 0,
			"brakes": 0,
			"fuel_tank": 0,
			"suspension": 0
		},
		"bus_health": {
			"tata_starbus": 100.0
		},
		"achievements": []
	}


func load_game() -> void:
	data = _default_data()
	if not FileAccess.file_exists(SAVE_PATH):
		return
	var f := FileAccess.open(SAVE_PATH, FileAccess.READ)
	if f == null:
		return
	var parsed = JSON.parse_string(f.get_as_text())
	if typeof(parsed) == TYPE_DICTIONARY:
		for k in parsed.keys():
			data[k] = parsed[k]
	GameData.selected_bus_id = str(data.get("selected_bus_id", "tata_starbus"))


func save_game() -> void:
	data["selected_bus_id"] = GameData.selected_bus_id
	var f := FileAccess.open(SAVE_PATH, FileAccess.WRITE)
	if f == null:
		return
	f.store_string(JSON.stringify(data, "\t"))


func reset_career() -> void:
	data = _default_data()
	GameData.selected_bus_id = "tata_starbus"
	save_game()


func get_money() -> int:
	return int(data.get("money", 0))


func add_money(amount: int) -> void:
	data["money"] = max(0, get_money() + amount)
	save_game()


func spend_money(amount: int) -> bool:
	if get_money() < amount:
		return false
	data["money"] = get_money() - amount
	save_game()
	return true


func add_xp(amount: int) -> void:
	data["xp"] = int(data.get("xp", 0)) + max(0, amount)
	save_game()


func is_bus_owned(bus_id: String) -> bool:
	return bus_id in data.get("owned_buses", [])


func buy_bus(bus_id: String) -> bool:
	if is_bus_owned(bus_id):
		return true
	var bus := GameData.get_bus(bus_id)
	var price := int(bus.get("price", 0))
	if spend_money(price):
		var owned: Array = data.get("owned_buses", [])
		owned.append(bus_id)
		data["owned_buses"] = owned
		var health: Dictionary = data.get("bus_health", {})
		health[bus_id] = 100.0
		data["bus_health"] = health
		GameData.selected_bus_id = bus_id
		save_game()
		unlock_achievement("first_purchase")
		return true
	return false


func get_upgrade_level(part: String) -> int:
	var ups: Dictionary = data.get("upgrades", {})
	return int(ups.get(part, 0))


func upgrade_cost(part: String) -> int:
	var lvl := get_upgrade_level(part)
	return 8000 + lvl * 12000


func buy_upgrade(part: String) -> bool:
	var lvl := get_upgrade_level(part)
	if lvl >= 5:
		return false
	var cost := upgrade_cost(part)
	if spend_money(cost):
		var ups: Dictionary = data.get("upgrades", {})
		ups[part] = lvl + 1
		data["upgrades"] = ups
		save_game()
		return true
	return false


func hire_driver() -> bool:
	var cost := 12000 + int(data.get("hired_drivers", 0)) * 8000
	if spend_money(cost):
		data["hired_drivers"] = int(data.get("hired_drivers", 0)) + 1
		save_game()
		unlock_achievement("fleet_boss")
		return true
	return false


func repair_bus(bus_id: String) -> bool:
	var health: Dictionary = data.get("bus_health", {})
	var cur := float(health.get(bus_id, 100.0))
	if cur >= 99.5:
		return true
	var cost := int(ceil((100.0 - cur) * 25.0))
	if spend_money(cost):
		health[bus_id] = 100.0
		data["bus_health"] = health
		save_game()
		return true
	return false


func set_bus_health(bus_id: String, val: float) -> void:
	var health: Dictionary = data.get("bus_health", {})
	health[bus_id] = clampf(val, 0.0, 100.0)
	data["bus_health"] = health


func get_bus_health(bus_id: String) -> float:
	var health: Dictionary = data.get("bus_health", {})
	return float(health.get(bus_id, 100.0))


func record_mission_complete(passengers: int, km: float, bonus: int) -> int:
	data["missions_completed"] = int(data.get("missions_completed", 0)) + 1
	data["total_passengers"] = int(data.get("total_passengers", 0)) + passengers
	data["total_km"] = float(data.get("total_km", 0.0)) + km
	var driver_passive := int(data.get("hired_drivers", 0)) * 450
	var total_reward := bonus + driver_passive
	add_money(total_reward)
	add_xp(120 + passengers * 8)
	unlock_achievement("first_trip")
	if int(data["total_passengers"]) >= 50:
		unlock_achievement("people_mover")
	save_game()
	return total_reward


func unlock_achievement(id: String) -> void:
	var list: Array = data.get("achievements", [])
	if id not in list:
		list.append(id)
		data["achievements"] = list
		save_game()
