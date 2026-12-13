extends Node

signal violation(reason: String)

const SECRET := "eco-hardened-save-v1"

var tampered := false
var violations := 0

func sign_data(data: Dictionary) -> String:
	var source := JSON.stringify(data) + SECRET
	return str(source.hash()) + "-" + str(source.length())

func wrap_data(data: Dictionary) -> Dictionary:
	var output = data.duplicate(true)
	output["_sig"] = sign_data(data)
	return output

func verify(data: Dictionary) -> bool:
	var copy = data.duplicate(true)
	var signature := String(copy.get("_sig", ""))
	copy.erase("_sig")
	if signature == "":
		return false
	return signature == sign_data(copy)

func sanitize(data: Dictionary) -> Dictionary:
	var clean = data.duplicate(true)
	clean.erase("_sig")

	clean["eco"] = clampi(int(clean.get("eco", 150)), 0, 10000000)
	clean["matches"] = clampi(int(clean.get("matches", 0)), 0, 1000000)
	clean["wins"] = clampi(int(clean.get("wins", 0)), 0, 1000000)
	clean["xp"] = clampi(int(clean.get("xp", 0)), 0, 1000000)
	clean["pass_level"] = clampi(int(clean.get("pass_level", 1)), 1, 100)

	var valid_ids: Array = []
	for item in GameData.SKINS + GameData.SWORDS + GameData.EMOTES:
		valid_ids.append(String(item["id"]))

	var owned_raw = clean.get("owned", {})
	var owned_clean = {}
	if owned_raw is Dictionary:
		for key in owned_raw.keys():
			if valid_ids.has(String(key)) and bool(owned_raw[key]) == true:
				owned_clean[String(key)] = true
	clean["owned"] = owned_clean

	if not valid_ids.has(String(clean.get("equipped_skin", ""))):
		clean["equipped_skin"] = "skin_default"
	if not valid_ids.has(String(clean.get("equipped_sword", ""))):
		clean["equipped_sword"] = "sword_steel"
	if not valid_ids.has(String(clean.get("equipped_emote", ""))):
		clean["equipped_emote"] = "emote_wave"

	var claimed_raw = clean.get("pass_claimed", [])
	var claimed_clean = []
	if claimed_raw is Array:
		for level in claimed_raw:
			var lv := clampi(int(level), 1, 100)
			if lv < int(clean["pass_level"]) and not claimed_clean.has(lv):
				claimed_clean.append(lv)
	clean["pass_claimed"] = claimed_clean

	var settings_raw = clean.get("settings", {})
	if settings_raw is Dictionary:
		settings_raw["fps"] = clampi(int(settings_raw.get("fps", 60)), 30, 120)
		settings_raw["sens"] = clampf(float(settings_raw.get("sens", 1.0)), 0.5, 2.0)
		settings_raw["quality"] = clampi(int(settings_raw.get("quality", 2)), 0, 3)
		settings_raw["ctrl_size"] = clampf(float(settings_raw.get("ctrl_size", 1.0)), 0.6, 1.8)
		settings_raw["ctrl_alpha"] = clampf(float(settings_raw.get("ctrl_alpha", 0.85)), 0.2, 1.0)
		clean["settings"] = settings_raw
	else:
		clean["settings"] = {}

	clean["registered"] = bool(clean.get("registered", false))
	var name_value := String(clean.get("profile_name", "")).strip_edges()
	if name_value.length() > 20:
		name_value = name_value.substr(0, 20)
	clean["profile_name"] = name_value
	var pin_value := String(clean.get("profile_pin", ""))
	if pin_value.length() > 8:
		pin_value = pin_value.substr(0, 8)
	clean["profile_pin"] = pin_value

	return clean

func valid_move(from: Vector2, to: Vector2, max_speed: float, delta: float) -> bool:
	return from.distance_to(to) <= max_speed * delta * 1.6 + 2.0

func valid_damage(amount: float, max_amount: float) -> bool:
	return amount >= 0.0 and amount <= max_amount

func valid_index(index: int, count: int) -> bool:
	return index >= 0 and index < count

func valid_fire(cooldown: float) -> bool:
	return cooldown <= 0.0001

func valid_aim(aim: Vector2) -> bool:
	var length := aim.length()
	return length < 0.01 or absf(length - 1.0) < 0.05

func safe_aim(aim: Vector2) -> Vector2:
	if aim.length() < 0.01 or not valid_aim(aim):
		return Vector2.RIGHT
	return aim.normalized()

func report(reason: String) -> void:
	violations += 1
	violation.emit(reason)
