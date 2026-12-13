extends Node

const SAVE_PATH := "user://eco_save.json"

const SKINS := [
	{ "id": "skin_default", "name": "Стандарт", "price": 0, "c1": [0.25, 0.55, 0.95], "c2": [0.95, 0.95, 0.95] },
	{ "id": "skin_banana", "name": "Банановый Бандит", "price": 180, "c1": [1.0, 0.86, 0.18], "c2": [0.20, 0.16, 0.10] },
	{ "id": "skin_alien", "name": "Зелёный Пришелец", "price": 320, "c1": [0.30, 0.95, 0.45], "c2": [0.08, 0.25, 0.12] },
	{ "id": "skin_neon", "name": "Неоновый Рейдер", "price": 420, "c1": [0.95, 0.20, 0.65], "c2": [0.15, 0.90, 0.95] },
	{ "id": "skin_hotdog", "name": "Хот-Дог", "price": 260, "c1": [0.95, 0.38, 0.12], "c2": [1.0, 0.90, 0.45] },
	{ "id": "skin_robot", "name": "Робот-Клоун", "price": 380, "c1": [0.65, 0.70, 0.80], "c2": [1.0, 0.25, 0.20] },
	{ "id": "skin_penguin", "name": "Пингвин-Босс", "price": 300, "c1": [0.10, 0.12, 0.18], "c2": [1.0, 1.0, 1.0] },
	{ "id": "skin_camo", "name": "Камо-Гопник", "price": 340, "c1": [0.35, 0.42, 0.22], "c2": [0.62, 0.52, 0.30] },
	{ "id": "skin_flame", "name": "Огняный Фанат", "price": 460, "c1": [1.0, 0.32, 0.08], "c2": [1.0, 0.92, 0.20] },
	{ "id": "skin_ghost", "name": "Белый Призрак", "price": 520, "c1": [0.90, 0.93, 1.0], "c2": [0.40, 0.50, 0.70] },
	{ "id": "skin_gold", "name": "Золотой Дядя", "price": 600, "c1": [1.0, 0.78, 0.10], "c2": [0.30, 0.20, 0.05] },
	{ "id": "skin_grandma", "name": "Баба-Боец", "price": 240, "c1": [0.95, 0.65, 0.80], "c2": [0.35, 0.15, 0.30] }
]

const SWORDS := [
	{ "id": "sword_steel", "name": "Стальной Меч", "price": 0, "c1": [0.72, 0.76, 0.82], "c2": [0.25, 0.16, 0.10] },
	{ "id": "sword_fire", "name": "Меч Огня", "price": 280, "c1": [1.0, 0.30, 0.06], "c2": [1.0, 0.90, 0.15] },
	{ "id": "sword_ice", "name": "Ледяной Клинок", "price": 300, "c1": [0.35, 0.85, 1.0], "c2": [0.85, 0.98, 1.0] },
	{ "id": "sword_gold", "name": "Золотой Клинок", "price": 420, "c1": [1.0, 0.80, 0.12], "c2": [0.45, 0.28, 0.04] },
	{ "id": "sword_neon", "name": "Неоновый Катана", "price": 500, "c1": [0.95, 0.15, 0.70], "c2": [0.15, 0.95, 0.85] },
	{ "id": "sword_toxic", "name": "Ядовитый Меч", "price": 360, "c1": [0.45, 0.95, 0.15], "c2": [0.08, 0.25, 0.05] }
]

const EMOTES := [
	{ "id": "emote_wave", "name": "Машет", "price": 120, "text": "привет!" },
	{ "id": "emote_laugh", "name": "Ржёт", "price": 140, "text": "ха-ха-ха" },
	{ "id": "emote_dance", "name": "Танцует", "price": 220, "text": "танцует" },
	{ "id": "emote_flex", "name": "Качает", "price": 260, "text": "качает" },
	{ "id": "emote_clown", "name": "Клоун", "price": 200, "text": "клоун" }
]

const WEAPON_STATS := [
	{ "name": "Меч", "damage": 32, "cooldown": 0.7, "range": 70, "type": "ближний" },
	{ "name": "Пистолет", "damage": 12, "cooldown": 0.35, "range": 420, "type": "дальний" },
	{ "name": "Автомат", "damage": 9, "cooldown": 0.12, "range": 480, "type": "дальний" },
	{ "name": "Дробовик", "damage": 26, "cooldown": 0.8, "range": 260, "type": "дальний" }
]

var data: Dictionary = {}
var tampered := false

func _ready() -> void:
	load_data()
	var defaults := {
		"eco": 150,
		"owned": {},
		"equipped_skin": "skin_default",
		"equipped_sword": "sword_steel",
		"equipped_emote": "emote_wave",
		"matches": 0,
		"wins": 0,
		"xp": 0,
		"pass_level": 1,
		"pass_claimed": [],
		"settings": {},
		"registered": false,
		"profile_name": "",
		"profile_pin": ""
	}
	for key in defaults.keys():
		if not data.has(key):
			data[key] = defaults[key]
	save_data()

func load_data() -> void:
	if not FileAccess.file_exists(SAVE_PATH):
		data = {}
		return
	var file := FileAccess.open(SAVE_PATH, FileAccess.READ)
	if file == null:
		data = {}
		return
	var text := file.get_as_text()
	file.close()
	var parsed = JSON.parse_string(text)
	if parsed is Dictionary:
		if AntiCheat.verify(parsed):
			data = parsed
		else:
			tampered = true
			data = AntiCheat.sanitize(parsed)
	else:
		data = {}

func save_data() -> void:
	var file := FileAccess.open(SAVE_PATH, FileAccess.WRITE)
	if file != null:
		file.store_string(JSON.stringify(AntiCheat.wrap_data(data)))
		file.close()

var eco: int:
	get: return int(data.get("eco", 0))
	set(value):
		data["eco"] = maxi(0, value)
		save_data()

var xp: int:
	get: return int(data.get("xp", 0))
	set(value):
		data["xp"] = value
		save_data()

var pass_level: int:
	get: return int(data.get("pass_level", 1))
	set(value):
		data["pass_level"] = maxi(1, value)
		save_data()

var equipped_skin: String:
	get: return String(data.get("equipped_skin", "skin_default"))
	set(value):
		data["equipped_skin"] = value
		save_data()

var equipped_sword: String:
	get: return String(data.get("equipped_sword", "sword_steel"))
	set(value):
		data["equipped_sword"] = value
		save_data()

var equipped_emote: String:
	get: return String(data.get("equipped_emote", "emote_wave"))
	set(value):
		data["equipped_emote"] = value
		save_data()

var registered: bool:
	get: return bool(data.get("registered", false))
	set(value):
		data["registered"] = value
		save_data()

var profile_name: String:
	get: return String(data.get("profile_name", ""))
	set(value):
		data["profile_name"] = value
		save_data()

func register_profile(name: String, pin: String) -> bool:
	if name.strip_edges().length() < 2 or name.length() > 20:
		return false
	if pin.length() < 4 or pin.length() > 8:
		return false
	for c in pin:
		if not ("0123456789".contains(String(c))):
			return false
	data["registered"] = true
	data["profile_name"] = name.strip_edges()
	data["profile_pin"] = pin
	save_data()
	return true

func login(pin: String) -> bool:
	return registered and pin == String(data.get("profile_pin", ""))

func catalog(kind: String) -> Array:
	match kind:
		"sword": return SWORDS
		"emote": return EMOTES
		_: return SKINS

func find_item(id: String, kind: String) -> Dictionary:
	var list := catalog(kind)
	for item in list:
		if item["id"] == id:
			return item
	return list[0]

func is_owned(id: String) -> bool:
	var owned: Dictionary = data.get("owned", {})
	if owned.get(id, false) == true or id == "skin_default" or id == "sword_steel" or id == "emote_wave":
		return true
	return false

func buy(id: String, kind: String) -> bool:
	var item := find_item(id, kind)
	if is_owned(id):
		return true
	var price := int(item["price"])
	if eco < price:
		return false
	eco = eco - price
	var owned: Dictionary = data.get("owned", {})
	owned[id] = true
	data["owned"] = owned
	equip(id, kind)
	save_data()
	return true

func equip(id: String, kind: String) -> void:
	if not is_owned(id):
		return
	match kind:
		"sword": equipped_sword = id
		"emote": equipped_emote = id
		_: equipped_skin = id

func reward_for_place(place: int, total: int) -> int:
	if place <= 1: return 300
	if place == 2: return 220
	if place == 3: return 160
	if place == 4: return 120
	if place == 5: return 90
	if place <= 10: return 60
	return 25

func award_match(place: int, total: int) -> int:
	var reward := reward_for_place(place, total)
	eco = eco + reward
	data["matches"] = int(data.get("matches", 0)) + 1
	if place == 1:
		data["wins"] = int(data.get("wins", 0)) + 1
	add_xp(50 + maxi(0, 11 - place) * 10)
	save_data()
	return reward

func xp_needed(level: int) -> int:
	return 100 + level * 60

func add_xp(amount: int) -> void:
	xp = xp + amount
	while xp >= xp_needed(pass_level):
		xp = xp - xp_needed(pass_level)
		pass_level = pass_level + 1

func pass_reward(level: int) -> Dictionary:
	if level % 3 == 0:
		return { "kind": "coins", "id": "", "amount": 120, "name": "120 ЭКО" }
	if level % 5 == 0:
		return { "kind": "emote", "id": "emote_dance", "amount": 0, "name": "Эмоция: Танцует" }
	if level % 4 == 0:
		return { "kind": "skin", "id": "skin_neon", "amount": 0, "name": "Скин: Неоновый Рейдер" }
	if level % 2 == 0:
		return { "kind": "sword", "id": "sword_ice", "amount": 0, "name": "Меч: Ледяной Клинок" }
	return { "kind": "coins", "id": "", "amount": 60, "name": "60 ЭКО" }

func is_pass_claimed(level: int) -> bool:
	var claimed: Array = data.get("pass_claimed", [])
	return claimed.has(level)

func claim_pass(level: int) -> Dictionary:
	if level >= pass_level or is_pass_claimed(level):
		return { "ok": false, "name": "" }
	var reward := pass_reward(level)
	var claimed: Array = data.get("pass_claimed", [])
	claimed.append(level)
	data["pass_claimed"] = claimed
	if reward["kind"] == "coins":
		eco = eco + int(reward["amount"])
	else:
		var owned: Dictionary = data.get("owned", {})
		owned[String(reward["id"])] = true
		data["owned"] = owned
	save_data()
	reward["ok"] = true
	return reward

func setting(key: String, fallback):
	return data.get("settings", {}).get(key, fallback)

func set_setting(key: String, value) -> void:
	var settings: Dictionary = data.get("settings", {})
	settings[key] = value
	data["settings"] = settings
	save_data()

func reset_settings() -> void:
	data["settings"] = {}
	save_data()
