extends Node2D

signal match_finished(place: int, reward: int)

const WORLD_HALF := 900.0
const SCREEN_CENTER := Vector2(360, 640)

var actors: Array = []
var bullets: Array = []
var loot: Array = []
var ring_r := WORLD_HALF
var elapsed := 0.0
var total := 10
var alive := 10
var finished := false
var controls: Node = null
var player: Dictionary = {}
var rng := RandomNumberGenerator.new()

func _ready() -> void:
	rng.randomize()
	setup_actors()
	spawn_loot()

func setup_actors() -> void:
	var skin := GameData.find_item(GameData.equipped_skin, "skin")
	var sword := GameData.find_item(GameData.equipped_sword, "sword")
	for i in range(total):
		var angle := TAU * float(i) / float(total)
		var actor := {
			"pos": Vector2(cos(angle), sin(angle)) * 760.0,
			"hp": 100.0,
			"shield": 0.0,
			"alive": true,
			"is_player": i == 0,
			"name": "игрок" if i == 0 else "бот " + str(i),
			"skin": skin if i == 0 else GameData.SKINS[rng.randi() % GameData.SKINS.size()],
			"sword": sword,
			"weapon": 0,
			"cd": 0.0,
			"aim": Vector2.RIGHT,
			"place": 0,
			"emote_timer": 0.0,
			"wobble": rng.randf() * TAU
		}
		actors.append(actor)
	player = actors[0]

func spawn_loot() -> void:
	for i in range(34):
		var kind: String = ["weapon", "armor", "heal"][i % 3]
		var item := {
			"kind": kind,
			"pos": Vector2(rng.randf_range(-820, 820), rng.randf_range(-820, 820)),
			"weapon": (i % 3) + 1,
			"color": Color(0.95, 0.75, 0.2) if kind == "weapon" else (Color(0.2, 0.65, 0.95) if kind == "armor" else Color(0.3, 0.9, 0.4))
		}
		loot.append(item)

func _process(delta: float) -> void:
	if finished:
		return

	elapsed += delta
	var shrink := clampf((elapsed - 12.0) / 105.0, 0.0, 1.0)
	ring_r = lerpf(WORLD_HALF, 90.0, shrink)

	if controls != null:
		player["move"] = controls.move_vector
		var aim: Vector2 = controls.aim_vector
		if aim.length() > 0.1:
			if not AntiCheat.valid_aim(aim):
				AntiCheat.report("aim vector")
			player["aim"] = AntiCheat.safe_aim(aim)
		if controls.consume_swap():
			player["weapon"] = (int(player["weapon"]) + 1) % 4
		if controls.consume_loot():
			pick_closest_loot()
		if controls.consume_emote():
			player["emote_timer"] = 2.2

	move_player(delta)
	move_bots(delta)
	update_bullets(delta)
	apply_ring_damage(delta)
	check_pickups()
	check_deaths()

	if player["pos"].length() > ring_r + 500.0:
		player["pos"] = player["pos"].normalized() * (ring_r + 500.0)

	position = SCREEN_CENTER - player["pos"]
	queue_redraw()

func move_player(delta: float) -> void:
	var move: Vector2 = player.get("move", Vector2.ZERO)
	var old_pos: Vector2 = player["pos"]
	var desired: Vector2 = old_pos + move * 210.0 * delta
	if not AntiCheat.valid_move(old_pos, desired, 210.0, delta):
		AntiCheat.report("teleport")
		desired = old_pos + (desired - old_pos).normalized() * 210.0 * delta
	player["pos"] = desired
	player["cd"] = maxf(0.0, float(player["cd"]) - delta)

	var weapon_index := clampi(int(player["weapon"]), 0, GameData.WEAPON_STATS.size() - 1)
	if not AntiCheat.valid_index(int(player["weapon"]), GameData.WEAPON_STATS.size()):
		AntiCheat.report("weapon index")
		player["weapon"] = weapon_index
	var stats: Dictionary = GameData.WEAPON_STATS[weapon_index]
	if controls != null and controls.shooting and float(player["cd"]) <= 0.0:
		if not AntiCheat.valid_fire(float(player["cd"])):
			AntiCheat.report("fire rate")
		if int(player["weapon"]) == 0:
			melee_attack(0, stats)
		else:
			fire_bullet(0, stats)
		player["cd"] = float(stats["cooldown"])

	if float(player["emote_timer"]) > 0.0:
		player["emote_timer"] = maxf(0.0, float(player["emote_timer"]) - delta)

func move_bots(delta: float) -> void:
	for i in range(1, actors.size()):
		var bot: Dictionary = actors[i]
		if not bool(bot["alive"]):
			continue

		var to_center: Vector2 = -Vector2(bot["pos"])
		var dist_center: float = to_center.length()
		var direction := Vector2.RIGHT
		if dist_center > ring_r - 70.0:
			direction = to_center.normalized()
		else:
			bot["wobble"] += delta
			direction = Vector2(cos(bot["wobble"]), sin(bot["wobble"]))
		bot["pos"] += direction * 120.0 * delta
		bot["cd"] = maxf(0.0, float(bot["cd"]) - delta)

		var target: Variant = nearest_enemy(i)
		if target != null and float(bot["cd"]) <= 0.0 and target["pos"].distance_to(bot["pos"]) < 380.0:
			var stats: Dictionary = GameData.WEAPON_STATS[1 + (i % 3)]
			bot["aim"] = (target["pos"] - bot["pos"]).normalized()
			if rng.randf() < 0.7:
				fire_bullet(i, stats)
			bot["cd"] = float(stats["cooldown"]) + 0.5

func nearest_enemy(index: int) -> Variant:
	var source: Dictionary = actors[index]
	var best: Variant = null
	var best_dist := 1.0e9
	for j in range(actors.size()):
		if j == index or not bool(actors[j]["alive"]):
			continue
		var d: float = actors[j]["pos"].distance_to(source["pos"])
		if d < best_dist:
			best_dist = d
			best = actors[j]
	return best

func fire_bullet(owner_index: int, stats: Dictionary) -> void:
	var owner: Dictionary = actors[owner_index]
	var aim: Vector2 = owner.get("aim", Vector2.RIGHT)
	if aim.length() < 0.01:
		aim = Vector2.RIGHT
	bullets.append({
		"pos": Vector2(owner["pos"]),
		"vel": aim.normalized() * 520.0,
		"damage": float(stats["damage"]),
		"owner": owner_index,
		"life": 1.5
	})

func melee_attack(owner_index: int, stats: Dictionary) -> void:
	var owner: Dictionary = actors[owner_index]
	for j in range(actors.size()):
		if j == owner_index or not bool(actors[j]["alive"]):
			continue
		if actors[j]["pos"].distance_to(owner["pos"]) < 80.0:
			apply_damage(actors[j], float(stats["damage"]))
			break

func update_bullets(delta: float) -> void:
	for i in range(bullets.size() - 1, -1, -1):
		var b: Dictionary = bullets[i]
		b["pos"] += b["vel"] * delta
		b["life"] -= delta
		var hit := false
		for j in range(actors.size()):
			if j == int(b["owner"]) or not bool(actors[j]["alive"]):
				continue
			if actors[j]["pos"].distance_to(b["pos"]) < 24.0:
				apply_damage(actors[j], float(b["damage"]))
				hit = true
				break
		if hit or float(b["life"]) <= 0.0 or absf(b["pos"].x) > 1200.0 or absf(b["pos"].y) > 1200.0:
			bullets.remove_at(i)

func apply_damage(actor: Dictionary, amount: float) -> void:
	if not AntiCheat.valid_damage(amount, 60.0):
		AntiCheat.report("damage spike")
		amount = 0.0
	if float(actor["shield"]) > 0.0:
		var absorbed := minf(float(actor["shield"]), amount)
		actor["shield"] = float(actor["shield"]) - absorbed
		amount -= absorbed
	actor["hp"] = clampf(float(actor["hp"]) - amount, 0.0, 100.0)
	actor["shield"] = clampf(float(actor["shield"]), 0.0, 150.0)

func apply_ring_damage(delta: float) -> void:
	for actor in actors:
		if bool(actor["alive"]) and actor["pos"].length() > ring_r:
			actor["hp"] = float(actor["hp"]) - 7.0 * delta

func pick_closest_loot() -> void:
	var best := -1
	var best_dist := 60.0
	for i in range(loot.size()):
		var d: float = loot[i]["pos"].distance_to(player["pos"])
		if d < best_dist:
			best_dist = d
			best = i
	if best >= 0:
		take_loot(best)

func check_pickups() -> void:
	for i in range(loot.size() - 1, -1, -1):
		if loot[i]["pos"].distance_to(player["pos"]) < 28.0:
			take_loot(i)

func take_loot(index: int) -> void:
	var item: Dictionary = loot[index]
	if item["kind"] == "weapon":
		player["weapon"] = int(item["weapon"])
	elif item["kind"] == "armor":
		player["shield"] = minf(150.0, float(player["shield"]) + 50.0)
	else:
		player["hp"] = minf(100.0, float(player["hp"]) + 35.0)
	loot.remove_at(index)

func check_deaths() -> void:
	for actor in actors:
		if bool(actor["alive"]) and float(actor["hp"]) <= 0.0:
			actor["alive"] = false
			actor["hp"] = 0.0
			alive -= 1
			actor["place"] = alive + 1
			if bool(actor["is_player"]):
				finish(int(actor["place"]))
				return

	if alive <= 1 and not finished:
		for actor in actors:
			if bool(actor["alive"]):
				actor["place"] = 1
				finish(1)
				break

func finish(place: int) -> void:
	if finished:
		return
	finished = true
	var reward := GameData.award_match(place, total)
	if controls != null:
		controls.queue_free()
		controls = null
	match_finished.emit(place, reward)

func _draw() -> void:
	draw_rect(Rect2(-1200, -1200, 2400, 2400), Color(0.07, 0.11, 0.10))
	for x in range(-900, 901, 150):
		draw_line(Vector2(x, -900), Vector2(x, 900), Color(0.12, 0.18, 0.16), 1.0)
	for y in range(-900, 901, 150):
		draw_line(Vector2(-900, y), Vector2(900, y), Color(0.12, 0.18, 0.16), 1.0)

	draw_arc(Vector2.ZERO, ring_r, 0.0, TAU, 80, Color(0.20, 0.85, 1.0, 0.9), 4.0)
	draw_arc(Vector2.ZERO, WORLD_HALF, 0.0, TAU, 80, Color(0.95, 0.30, 0.20, 0.35), 2.0)

	for item in loot:
		draw_rect(Rect2(item["pos"] - Vector2(9, 9), Vector2(18, 18)), item["color"])
		draw_rect(Rect2(item["pos"] - Vector2(9, 9), Vector2(18, 18)), Color(0.04, 0.04, 0.06), false, 2.0)

	for b in bullets:
		draw_circle(b["pos"], 4.0, Color(1.0, 0.92, 0.30))

	for actor in actors:
		if not bool(actor["alive"]):
			continue
		draw_actor(actor)

func draw_actor(actor: Dictionary) -> void:
	var pos: Vector2 = actor["pos"]
	var skin: Dictionary = actor["skin"]
	var c1 := Color(skin["c1"][0], skin["c1"][1], skin["c1"][2])
	var c2 := Color(skin["c2"][0], skin["c2"][1], skin["c2"][2])

	draw_circle(pos, 20.0, Color(0.03, 0.03, 0.05))
	draw_circle(pos, 17.0, c1)
	draw_rect(Rect2(pos - Vector2(15, 14), Vector2(30, 10)), c2)

	draw_circle(pos + Vector2(-6, -4), 3.0, Color.WHITE)
	draw_circle(pos + Vector2(6, -4), 3.0, Color.WHITE)
	draw_circle(pos + Vector2(-6, -4), 1.5, Color.BLACK)
	draw_circle(pos + Vector2(6, -4), 1.5, Color.BLACK)

	var sword: Dictionary = actor["sword"]
	var blade := Color(sword["c1"][0], sword["c1"][1], sword["c1"][2])
	var aim: Vector2 = actor.get("aim", Vector2.RIGHT)
	draw_line(pos, pos + aim * 30.0, blade, 5.0)
	draw_line(pos + aim * 24.0, pos + aim * 34.0, Color(0.10, 0.08, 0.06), 8.0)

	draw_rect(Rect2(pos + Vector2(-18, -30), Vector2(36, 5)), Color(0.10, 0.10, 0.12))
	draw_rect(Rect2(pos + Vector2(-18, -30), Vector2(36 * clampf(float(actor["hp"]) / 100.0, 0.0, 1.0), 5)), Color(0.25, 0.95, 0.35))
	if float(actor["shield"]) > 0.0:
		draw_rect(Rect2(pos + Vector2(-18, -36), Vector2(36 * clampf(float(actor["shield"]) / 150.0, 0.0, 1.0), 4)), Color(0.20, 0.65, 1.0))

	var font := ThemeDB.fallback_font
	if font != null:
		draw_string(font, pos + Vector2(-40, 34), String(actor["name"]), HORIZONTAL_ALIGNMENT_CENTER, 80, 12, Color.WHITE)
		if float(actor["emote_timer"]) > 0.0:
			var emote := GameData.find_item(GameData.equipped_emote, "emote")
			draw_string(font, pos + Vector2(-60, -48), String(emote["text"]), HORIZONTAL_ALIGNMENT_CENTER, 120, 16, Color(1.0, 0.90, 0.30))
