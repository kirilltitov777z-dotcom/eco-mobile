extends Control

var move_vector := Vector2.ZERO
var aim_vector := Vector2.ZERO
var shooting := false

var stick_size := 1.0
var stick_alpha := 0.85
var sensitivity := 1.0
var left_center := Vector2(170, 980)
var right_center := Vector2(550, 980)
var swap_center := Vector2(560, 760)
var loot_center := Vector2(560, 650)
var emote_center := Vector2(560, 540)

var swap_requested := false
var loot_requested := false
var emote_requested := false

var pointers: Dictionary = {}
var left_active := Vector2.ZERO
var right_active := Vector2.ZERO
var left_active_flag := false
var right_active_flag := false

func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	load_settings()
	set_process_unhandled_input(true)

func load_settings() -> void:
	stick_size = clampf(float(GameData.setting("ctrl_size", 1.0)), 0.6, 1.8)
	stick_alpha = clampf(float(GameData.setting("ctrl_alpha", 0.85)), 0.2, 1.0)
	sensitivity = clampf(float(GameData.setting("ctrl_sens", 1.0)), 0.5, 2.0)
	left_center = Vector2(170 + float(GameData.setting("left_x", 0.0)), 980 + float(GameData.setting("left_y", 0.0)))
	right_center = Vector2(550 + float(GameData.setting("right_x", 0.0)), 980 + float(GameData.setting("right_y", 0.0)))
	swap_center = Vector2(560 + float(GameData.setting("swap_x", 0.0)), 760 + float(GameData.setting("swap_y", 0.0)))
	loot_center = Vector2(560 + float(GameData.setting("loot_x", 0.0)), 650 + float(GameData.setting("loot_y", 0.0)))

func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventScreenTouch:
		var touch := event as InputEventScreenTouch
		if touch.pressed:
			var zone := zone_at(touch.position)
			if zone == "":
				return
			pointers[touch.index] = { "zone": zone, "start": touch.position, "pos": touch.position }
			if zone == "left":
				left_active = touch.position
				left_active_flag = true
			elif zone == "right":
				right_active = touch.position
				right_active_flag = true
			queue_redraw()
			get_viewport().set_input_as_handled()
		else:
			if not pointers.has(touch.index):
				return
			var pointer: Dictionary = pointers[touch.index]
			var zone := String(pointer["zone"])
			if zone == "left":
				move_vector = Vector2.ZERO
				left_active_flag = false
			elif zone == "right":
				aim_vector = Vector2.ZERO
				shooting = false
				right_active_flag = false
			elif zone == "swap":
				swap_requested = true
			elif zone == "loot":
				loot_requested = true
			elif zone == "emote":
				emote_requested = true
			pointers.erase(touch.index)
			queue_redraw()
			get_viewport().set_input_as_handled()
	elif event is InputEventScreenDrag:
		var drag := event as InputEventScreenDrag
		if not pointers.has(drag.index):
			return
		var pointer: Dictionary = pointers[drag.index]
		pointer["pos"] = drag.position
		var zone := String(pointer["zone"])
		var start: Vector2 = pointer["start"]
		var radius := 60.0 * stick_size
		if zone == "left":
			move_vector = clamp_vector(drag.position - start, radius) / radius * sensitivity
			left_active = start
		elif zone == "right":
			var vec := clamp_vector(drag.position - start, radius)
			aim_vector = vec / radius
			shooting = aim_vector.length() > 0.25
			right_active = start
		queue_redraw()
		get_viewport().set_input_as_handled()

func clamp_vector(vec: Vector2, radius: float) -> Vector2:
	if vec.length() > radius:
		return vec.normalized() * radius
	return vec

func zone_at(pos: Vector2) -> String:
	if pos.distance_to(swap_center) < 52.0 * stick_size:
		return "swap"
	if pos.distance_to(loot_center) < 52.0 * stick_size:
		return "loot"
	if pos.distance_to(emote_center) < 52.0 * stick_size:
		return "emote"
	if pos.y > 620.0:
		if pos.x < 360.0:
			return "left"
		return "right"
	return ""

func consume_swap() -> bool:
	var value := swap_requested
	swap_requested = false
	return value

func consume_loot() -> bool:
	var value := loot_requested
	loot_requested = false
	return value

func consume_emote() -> bool:
	var value := emote_requested
	emote_requested = false
	return value

func _draw() -> void:
	var radius := 60.0 * stick_size
	var handle_radius := 26.0 * stick_size
	var base := Color(0.10, 0.12, 0.20, stick_alpha)
	var edge := Color(0.35, 0.85, 1.0, stick_alpha)

	draw_circle(left_center, radius, base)
	draw_arc(left_center, radius, 0.0, TAU, 40, edge, 3.0)
	var left_handle := left_center
	if left_active_flag:
		left_handle = left_center + clamp_vector(move_vector * radius / maxf(sensitivity, 0.01), radius)
	draw_circle(left_handle, handle_radius, Color(0.95, 0.95, 1.0, stick_alpha * 0.9))

	draw_circle(right_center, radius, base)
	draw_arc(right_center, radius, 0.0, TAU, 40, Color(1.0, 0.45, 0.15, stick_alpha), 3.0)
	var right_handle := right_center
	if right_active_flag:
		right_handle = right_center + aim_vector * radius
	draw_circle(right_handle, handle_radius, Color(1.0, 0.85, 0.35, stick_alpha * 0.9))

	draw_button(swap_center, "СМЕНА", Color(0.20, 0.45, 0.95, stick_alpha))
	draw_button(loot_center, "ЛОТ", Color(0.85, 0.25, 0.65, stick_alpha))
	draw_button(emote_center, "ЭМОЦИЯ", Color(0.95, 0.75, 0.15, stick_alpha))

func draw_button(center: Vector2, text: String, color: Color) -> void:
	var r := 50.0 * stick_size
	draw_circle(center, r, color)
	draw_arc(center, r, 0.0, TAU, 32, Color.WHITE, 2.0)
	var font := ThemeDB.fallback_font
	if font != null:
		draw_string(font, Vector2(center.x - 34.0 * stick_size, center.y + 6.0 * stick_size), text,
			HORIZONTAL_ALIGNMENT_LEFT, -1, 18.0 * stick_size, Color.WHITE)
