extends Control

const ArenaScript = preload("res://scripts/Arena.gd")
const TouchScript = preload("res://scripts/TouchControls.gd")

const BG := Color(0.05, 0.06, 0.12)
const ORANGE := Color(0.95, 0.32, 0.12)
const BLUE := Color(0.20, 0.26, 0.45)
const GREEN := Color(0.15, 0.62, 0.35)
const RED := Color(0.65, 0.16, 0.22)
const TEXT := Color(0.92, 0.94, 1.0)

var screen: Control
var arena: Node2D
var controls: Control
var hud_alive: Label
var hud_info: Label
var hud_hp: Label
var game_active := false
var shop_kind := "skin"
var toast := ""
var toast_until := 0.0

func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	screen = Control.new()
	screen.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(screen)
	apply_saved_settings()
	if not GameData.registered:
		show_register()
	else:
		show_menu()

func apply_saved_settings() -> void:
	var fps := int(GameData.setting("fps", 60))
	Engine.max_fps = fps

func clear_screen() -> void:
	for child in screen.get_children():
		child.queue_free()

func add_bg() -> void:
	var bg := ColorRect.new()
	bg.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	bg.color = BG
	screen.add_child(bg)

func add_panel(pos: Vector2, size: Vector2, color: Color) -> void:
	var rect := ColorRect.new()
	rect.position = pos
	rect.size = size
	rect.color = color
	screen.add_child(rect)

func add_label(text: String, pos: Vector2, size: Vector2, font_size: int, color: Color) -> Label:
	var label := Label.new()
	label.text = text
	label.position = pos
	label.size = size
	label.add_theme_font_size_override("font_size", font_size)
	label.add_theme_color_override("font_color", color)
	screen.add_child(label)
	return label

func add_button(text: String, pos: Vector2, size: Vector2, color: Color, callback: Callable) -> Button:
	var button := Button.new()
	button.text = text
	button.position = pos
	button.size = size
	button.add_theme_font_size_override("font_size", 19)
	var style := StyleBoxFlat.new()
	style.bg_color = color
	style.border_color = Color(1, 1, 1, 0.35)
	style.set_border_width_all(2)
	style.set_corner_radius_all(12)
	button.add_theme_stylebox_override("normal", style)
	var hover := StyleBoxFlat.new()
	hover.bg_color = color.lightened(0.18)
	hover.set_corner_radius_all(12)
	button.add_theme_stylebox_override("hover", hover)
	button.pressed.connect(callback)
	screen.add_child(button)
	return button

func add_slider(pos: Vector2, size: Vector2, min_v: float, max_v: float, step: float, value: float, callback: Callable) -> HSlider:
	var slider := HSlider.new()
	slider.position = pos
	slider.size = size
	slider.min_value = min_v
	slider.max_value = max_v
	slider.step = step
	slider.value = value
	slider.value_changed.connect(callback)
	screen.add_child(slider)
	return slider

func add_line_edit(pos: Vector2, size: Vector2, placeholder: String, secret: bool) -> LineEdit:
	var edit := LineEdit.new()
	edit.position = pos
	edit.size = size
	edit.placeholder_text = placeholder
	edit.secret = secret
	edit.add_theme_font_size_override("font_size", 22)
	screen.add_child(edit)
	return edit

func add_back() -> void:
	add_button("НАЗАД", Vector2(30, 1160), Vector2(180, 60), BLUE, show_menu)

var register_name_edit: LineEdit
var register_pin_edit: LineEdit

func show_register() -> void:
	clear_screen()
	add_bg()
	add_label("eco", Vector2(30, 90), Vector2(660, 90), 76, TEXT)
	add_label("РЕГИСТРАЦИЯ ПРОФИЛЯ", Vector2(30, 190), Vector2(660, 60), 32, ORANGE)
	add_label("Имя игрока", Vector2(40, 300), Vector2(640, 40), 20, TEXT)
	register_name_edit = add_line_edit(Vector2(40, 350), Vector2(640, 70), "от 2 до 20 символов", false)
	add_label("ПИН-код", Vector2(40, 460), Vector2(640, 40), 20, TEXT)
	register_pin_edit = add_line_edit(Vector2(40, 510), Vector2(640, 70), "4-8 цифр", true)
	add_button("ЗАРЕГИСТРИРОВАТЬСЯ", Vector2(40, 640), Vector2(640, 86), GREEN, do_register)
	add_label("Профиль хранится локально на устройстве.", Vector2(30, 780), Vector2(660, 50), 17, Color(0.70, 0.82, 0.95))

func do_register() -> void:
	if register_name_edit == null or register_pin_edit == null:
		return
	if not GameData.register_profile(register_name_edit.text, register_pin_edit.text):
		show_toast("Проверь имя и ПИН")
		show_register()
		return
	show_toast("Профиль создан")
	show_menu()

func show_profile() -> void:
	clear_screen()
	add_bg()
	add_label("ПРОФИЛЬ", Vector2(30, 80), Vector2(660, 70), 40, TEXT)
	add_label("Имя: " + GameData.profile_name, Vector2(30, 200), Vector2(660, 50), 24, TEXT)
	add_label("Каток: " + str(GameData.data.get("matches", 0)) + "  Побед: " + str(GameData.data.get("wins", 0)),
		Vector2(30, 270), Vector2(660, 44), 20, Color(0.75, 0.85, 1.0))
	add_label("ЭКО: " + str(GameData.eco) + "  Pass: " + str(GameData.pass_level),
		Vector2(30, 330), Vector2(660, 44), 20, Color(1.0, 0.90, 0.25))
	add_button("СМЕНИТЬ ПРОФИЛЬ", Vector2(40, 460), Vector2(640, 80), BLUE, show_register)
	add_back()

func show_toast(text: String) -> void:
	toast = text
	toast_until = Time.get_ticks_msec() + 2500

func _process(_delta: float) -> void:
	if toast != "" and Time.get_ticks_msec() > toast_until:
		toast = ""
	if game_active and arena != null and hud_alive != null:
		hud_alive.text = "Живых: " + str(arena.alive)
		hud_info.text = "Круг: " + str(int(arena.ring_r)) + "  |  ЭКО: " + str(GameData.eco)
		var hp := int(arena.player.get("hp", 0))
		var shield := int(arena.player.get("shield", 0))
		var weapon: Dictionary = GameData.WEAPON_STATS[int(arena.player.get("weapon", 0))]
		hud_hp.text = "HP " + str(hp) + "  Щит " + str(shield) + "  " + String(weapon["name"])

func show_menu() -> void:
	game_active = false
	clear_screen()
	add_bg()
	add_panel(Vector2(0, 0), Vector2(720, 10), ORANGE)
	add_label("eco", Vector2(30, 60), Vector2(660, 90), 76, TEXT)
	add_label("баттл до последнего", Vector2(30, 150), Vector2(660, 40), 22, Color(0.70, 0.82, 0.95))
	add_label("ЭКО: " + str(GameData.eco) + "   |   Уровень pass: " + str(GameData.pass_level),
		Vector2(30, 205), Vector2(660, 40), 21, Color(1.0, 0.90, 0.25))
	add_label("Каток: " + str(GameData.data.get("matches", 0)) + "   Побед: " + str(GameData.data.get("wins", 0)),
		Vector2(30, 245), Vector2(660, 36), 18, Color(0.70, 0.82, 0.95))
	add_label("Профиль: " + GameData.profile_name, Vector2(30, 280), Vector2(660, 36), 18, Color(0.70, 0.82, 0.95))

	add_button("ИГРАТЬ", Vector2(60, 340), Vector2(600, 86), ORANGE, start_game)
	add_button("МАГАЗИН", Vector2(60, 445), Vector2(290, 76), BLUE, show_shop)
	add_button("ПАСС", Vector2(370, 445), Vector2(290, 76), Color(0.45, 0.22, 0.65), show_pass)
	add_button("БАЛАНС", Vector2(60, 545), Vector2(290, 76), BLUE, show_balance)
	add_button("НАСТРОЙКИ", Vector2(370, 545), Vector2(290, 76), BLUE, show_settings)
	add_button("УПРАВЛЕНИЕ", Vector2(60, 645), Vector2(600, 76), BLUE, show_controls)
	add_button("ПРОФИЛЬ", Vector2(60, 740), Vector2(600, 64), Color(0.35, 0.20, 0.52), show_profile)
	add_label("Скины, мечи, эмоции, pass и баланс — всё внутри.", Vector2(30, 840), Vector2(660, 60), 17, Color(0.70, 0.82, 0.95))
	if GameData.tampered or AntiCheat.violations > 0:
		add_label("АНТИЧИТ: сохранение проверено, читы отброшены", Vector2(30, 920), Vector2(660, 50), 18, Color(1.0, 0.45, 0.35))
	if toast != "":
		add_label(toast, Vector2(30, 1050), Vector2(660, 50), 19, Color(1.0, 0.90, 0.30))

func start_game() -> void:
	clear_screen()
	game_active = true

	arena = ArenaScript.new()
	add_child(arena)

	controls = TouchScript.new()
	controls.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(controls)
	arena.controls = controls
	arena.match_finished.connect(_on_match_finished)

	hud_alive = add_label("Живых: 10", Vector2(20, 16), Vector2(320, 40), 22, TEXT)
	hud_info = add_label("Круг: 900", Vector2(20, 54), Vector2(460, 36), 18, Color(0.75, 0.85, 1.0))
	hud_hp = add_label("HP 100", Vector2(20, 90), Vector2(520, 36), 18, Color(0.75, 0.95, 0.80))

func _on_match_finished(place: int, reward: int) -> void:
	show_result(place, reward)

func show_result(place: int, reward: int) -> void:
	game_active = false
	if arena != null:
		arena.queue_free()
		arena = null
	if controls != null:
		controls.queue_free()
		controls = null
	clear_screen()
	add_bg()
	add_label("КОНЕЦ КАТКИ", Vector2(30, 120), Vector2(660, 70), 44, TEXT)
	add_label("#" + str(place) + " из 10", Vector2(30, 230), Vector2(660, 60), 38, Color(1.0, 0.88, 0.25))
	add_label("+" + str(reward) + " ЭКО", Vector2(30, 310), Vector2(660, 50), 30, GREEN)
	add_label("Pass: уровень " + str(GameData.pass_level) + "  |  XP " + str(GameData.xp) + "/" + str(GameData.xp_needed(GameData.pass_level)),
		Vector2(30, 380), Vector2(660, 40), 19, Color(0.75, 0.85, 1.0))
	add_button("ЕЩЁ КАТКА", Vector2(60, 520), Vector2(600, 86), ORANGE, start_game)
	add_button("В МЕНЮ", Vector2(60, 630), Vector2(600, 86), BLUE, show_menu)

func show_shop() -> void:
	clear_screen()
	add_bg()
	add_label("МАГАЗИН", Vector2(30, 50), Vector2(400, 60), 40, TEXT)
	add_label("ЭКО: " + str(GameData.eco), Vector2(420, 55), Vector2(270, 50), 24, Color(1.0, 0.90, 0.25))
	add_button("СКИНЫ", Vector2(30, 135), Vector2(210, 60), ORANGE if shop_kind == "skin" else BLUE, func(): switch_shop("skin"))
	add_button("МЕЧИ", Vector2(255, 135), Vector2(210, 60), ORANGE if shop_kind == "sword" else BLUE, func(): switch_shop("sword"))
	add_button("ЭМОЦИИ", Vector2(480, 135), Vector2(210, 60), ORANGE if shop_kind == "emote" else BLUE, func(): switch_shop("emote"))

	var items := GameData.catalog(shop_kind)
	var y := 220.0
	for item in items:
		var id := String(item["id"])
		var name := String(item["name"])
		var owned := GameData.is_owned(id)
		var equipped := false
		if shop_kind == "skin" and GameData.equipped_skin == id:
			equipped = true
		elif shop_kind == "sword" and GameData.equipped_sword == id:
			equipped = true
		elif shop_kind == "emote" and GameData.equipped_emote == id:
			equipped = true
		var label := name + "   "
		if equipped:
			label += "[НАДЕТО]"
		elif owned:
			label += "[НАДЕТЬ]"
		else:
			label += str(item["price"]) + " ЭКО"
		var color := GREEN if equipped else (BLUE if owned else ORANGE)
		add_button(label, Vector2(30, y), Vector2(660, 64), color, func(): on_item_pressed(id, shop_kind))
		y += 74.0
	add_back()

func switch_shop(kind: String) -> void:
	shop_kind = kind
	show_shop()

func on_item_pressed(id: String, kind: String) -> void:
	if not GameData.is_owned(id):
		if not GameData.buy(id, kind):
			show_toast("Не хватает ЭКО")
			show_shop()
			return
		show_toast("Куплено")
	else:
		GameData.equip(id, kind)
		show_toast("Надето")
	show_shop()

func show_pass() -> void:
	clear_screen()
	add_bg()
	add_label("PASS", Vector2(30, 50), Vector2(400, 60), 44, TEXT)
	add_label("Уровень " + str(GameData.pass_level) + "  |  XP " + str(GameData.xp) + "/" + str(GameData.xp_needed(GameData.pass_level)),
		Vector2(30, 120), Vector2(660, 44), 22, Color(1.0, 0.90, 0.25))
	var bar_w := 660.0 * clampf(float(GameData.xp) / float(GameData.xp_needed(GameData.pass_level)), 0.0, 1.0)
	add_panel(Vector2(30, 172), Vector2(660, 18), Color(0.20, 0.22, 0.32))
	add_panel(Vector2(30, 172), Vector2(bar_w, 18), ORANGE)

	var y := 225.0
	for level in range(1, 11):
		var reward := GameData.pass_reward(level)
		var text := "Ур. " + str(level) + "  —  " + String(reward["name"])
		if level >= GameData.pass_level:
			text += "  [ЗАБЛОКИРОВАНО]"
		elif GameData.is_pass_claimed(level):
			text += "  [ПОЛУЧЕНО]"
		var color := BLUE if level >= GameData.pass_level else (GREEN if GameData.is_pass_claimed(level) else ORANGE)
		add_button(text, Vector2(30, y), Vector2(660, 62), color, func(): claim_level(level))
		y += 72.0
	add_back()

func claim_level(level: int) -> void:
	var reward := GameData.claim_pass(level)
	if bool(reward.get("ok", false)):
		show_toast("Получено: " + String(reward["name"]))
	else:
		show_toast("Уровень ещё не открыт")
	show_pass()

func show_balance() -> void:
	clear_screen()
	add_bg()
	add_label("БАЛАНС ОРУЖИЯ", Vector2(30, 50), Vector2(660, 60), 38, TEXT)
	add_label("Оружие      Урон    Темп    Дальность", Vector2(30, 140), Vector2(660, 40), 19, Color(0.75, 0.85, 1.0))
	var y := 200.0
	for weapon in GameData.WEAPON_STATS:
		var text := String(weapon["name"]) + "   " + str(weapon["damage"]) + "   " + str(weapon["cooldown"]) + "c   " + str(weapon["range"])
		add_label(text, Vector2(30, y), Vector2(660, 44), 20, TEXT)
		y += 58.0
	add_label("Меч бьёт ближе, но больнее. Автомат стреляет часто, но слабо.",
		Vector2(30, 480), Vector2(660, 90), 18, Color(0.75, 0.85, 1.0))
	add_label("Броня: +50 щита. Аптечка: +35 HP. Круг жмёт — выходи из него.",
		Vector2(30, 580), Vector2(660, 90), 18, Color(0.75, 0.85, 1.0))
	add_back()

func show_settings() -> void:
	clear_screen()
	add_bg()
	add_label("НАСТРОЙКИ", Vector2(30, 50), Vector2(660, 60), 40, TEXT)
	var fps := int(GameData.setting("fps", 60))
	add_label("ФПС: " + str(fps), Vector2(30, 150), Vector2(300, 40), 21, TEXT)
	add_slider(Vector2(330, 158), Vector2(350, 30), 30, 120, 30, fps, on_fps_changed)
	var sens := float(GameData.setting("sens", 1.0))
	add_label("Чувствительность: " + str(sens), Vector2(30, 230), Vector2(300, 40), 21, TEXT)
	add_slider(Vector2(330, 238), Vector2(350, 30), 0.5, 2.0, 0.1, sens, on_sens_changed)
	add_label("Качество: " + str(int(GameData.setting("quality", 2))), Vector2(30, 310), Vector2(300, 40), 21, TEXT)
	add_slider(Vector2(330, 318), Vector2(350, 30), 0, 3, 1, int(GameData.setting("quality", 2)), on_quality_changed)
	add_button("СБРОСИТЬ", Vector2(30, 420), Vector2(660, 70), RED, reset_all)
	add_back()

func on_fps_changed(value: float) -> void:
	Engine.max_fps = int(value)
	GameData.set_setting("fps", int(value))

func on_sens_changed(value: float) -> void:
	GameData.set_setting("sens", value)

func on_quality_changed(value: float) -> void:
	GameData.set_setting("quality", int(value))

func show_controls() -> void:
	clear_screen()
	add_bg()
	add_label("УПРАВЛЕНИЕ", Vector2(30, 40), Vector2(660, 60), 40, TEXT)
	var rows := [
		["size", "Размер кнопок", 0.6, 1.8, 0.1, 1.0],
		["alpha", "Прозрачность", 0.2, 1.0, 0.05, 0.85],
		["ctrl_sens", "Чувствительность", 0.5, 2.0, 0.1, 1.0],
		["left_x", "Джойстик X", -120, 120, 10, 0],
		["left_y", "Джойстик Y", -120, 120, 10, 0],
		["right_x", "Атака X", -120, 120, 10, 0],
		["right_y", "Атака Y", -120, 120, 10, 0],
		["swap_x", "Смена X", -120, 120, 10, 0],
		["swap_y", "Смена Y", -120, 120, 10, 0]
	]
	var y := 130.0
	for row in rows:
		var key := String(row[0])
		add_label(String(row[1]), Vector2(20, y), Vector2(260, 34), 17, TEXT)
		add_slider(Vector2(270, y + 4), Vector2(420, 26), float(row[2]), float(row[3]), float(row[4]),
			float(GameData.setting(key, row[5])), make_slider_callback(key))
		y += 56.0
	add_button("ПРИМЕНИТЬ", Vector2(30, 690), Vector2(320, 70), GREEN, apply_controls)
	add_button("СБРОСИТЬ", Vector2(370, 690), Vector2(320, 70), RED, reset_all)
	add_back()

func make_slider_callback(key: String) -> Callable:
	return func(value: float): GameData.set_setting(key, value)

func apply_controls() -> void:
	show_toast("Управление сохранено")
	show_controls()

func reset_all() -> void:
	GameData.reset_settings()
	apply_saved_settings()
	show_toast("Настройки сброшены")
	show_menu()
