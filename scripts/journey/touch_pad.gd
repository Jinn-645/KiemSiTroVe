extends Control
## CSC13007 Part 4.1 / HW04 — Optional On-Screen Virtual Joystick & Action Buttons.
## Hidden by default on PC; toggle ON in Thiết lập (Options) for Touch / Mouse-Pad demonstration.

const GameSettings = preload("res://scripts/journey/game_settings.gd")
const GOLD := Color("f6d892")
const BRASS := Color("c49a58")
const ICE := Color("7cece4")
const IVORY := Color("efe5d0")

var game
var font := SystemFont.new()

const STICK_CENTER := Vector2(68.0, 294.0)
const STICK_R := 34.0
const KNOB_R := 14.0

const BUTTONS := [
	{"id": "attack", "label": "J", "sub": "Chém", "pos": Vector2(544.0, 296.0), "r": 20.0, "col": Color("f6d892")},
	{"id": "parry", "label": "L", "sub": "Đỡ", "pos": Vector2(594.0, 272.0), "r": 18.0, "col": Color("7cece4")},
	{"id": "jump", "label": "▲", "sub": "Nhảy", "pos": Vector2(594.0, 322.0), "r": 18.0, "col": Color("56f2b4")},
	{"id": "dash", "label": "»", "sub": "Lướt", "pos": Vector2(496.0, 316.0), "r": 16.0, "col": Color("9cc8ff")},
	{"id": "bow", "label": "Q", "sub": "Khí", "pos": Vector2(500.0, 266.0), "r": 15.0, "col": Color("84ede6")},
	{"id": "key_f", "label": "F", "sub": "Dùng", "pos": Vector2(548.0, 246.0), "r": 14.0, "col": Color("ffc978")}
]

var _stick_touch_id := -1
var _stick_vec := Vector2.ZERO
var _btn_touches: Dictionary = {} # pointer_id -> button_id
var _pressed_actions: Dictionary = {}

func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	font.font_names = PackedStringArray(["Segoe UI", "Arial", "DejaVu Sans"])
	font.font_weight = 700
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	process_mode = Node.PROCESS_MODE_ALWAYS

func _is_active() -> bool:
	if not GameSettings.touch_controls or game == null:
		return false
	if game.tour or game.closing:
		return false
	if "main_menu" in game and game.main_menu != null and game.main_menu.blocks_world_input():
		return false
	if "hud" in game and game.hud != null and game.hud.opened:
		return false
	return true

func _release_all() -> void:
	_stick_touch_id = -1
	_stick_vec = Vector2.ZERO
	_btn_touches.clear()
	for act in _pressed_actions.keys():
		Input.action_release(String(act))
	_pressed_actions.clear()

func _set_act(act: String, down: bool) -> void:
	if down:
		if not _pressed_actions.has(act):
			Input.action_press(act)
			_pressed_actions[act] = true
	else:
		if _pressed_actions.erase(act):
			Input.action_release(act)

func _sync_stick_actions() -> void:
	_set_act("move_left", _stick_vec.x < -0.28)
	_set_act("move_right", _stick_vec.x > 0.28)
	_set_act("move_up", _stick_vec.y < -0.48)
	_set_act("move_down", _stick_vec.y > 0.48)

func _trigger_key_f() -> void:
	var ev := InputEventKey.new()
	ev.keycode = KEY_F
	ev.pressed = true
	Input.parse_input_event(ev)
	var up := ev.duplicate() as InputEventKey
	up.pressed = false
	Input.parse_input_event(up)

func _handle_pointer_down(pid: int, pos: Vector2) -> bool:
	if pos.distance_to(STICK_CENTER) <= STICK_R + 14.0 and _stick_touch_id < 0:
		_stick_touch_id = pid
		var d := pos - STICK_CENTER
		_stick_vec = d.limit_length(STICK_R) / STICK_R
		_sync_stick_actions()
		GameSettings.active_scheme = "CẢM ỨNG"
		queue_redraw()
		return true
	for b in BUTTONS:
		if pos.distance_to(b.pos) <= float(b.r) + 5.0:
			var bid := String(b.id)
			_btn_touches[pid] = bid
			GameSettings.active_scheme = "CẢM ỨNG"
			if bid == "key_f":
				_trigger_key_f()
			else:
				_set_act(bid, true)
			queue_redraw()
			return true
	return false

func _handle_pointer_move(pid: int, pos: Vector2) -> bool:
	if pid == _stick_touch_id:
		var d := pos - STICK_CENTER
		_stick_vec = d.limit_length(STICK_R) / STICK_R
		_sync_stick_actions()
		queue_redraw()
		return true
	return _btn_touches.has(pid)

func _handle_pointer_up(pid: int) -> bool:
	if pid == _stick_touch_id:
		_stick_touch_id = -1
		_stick_vec = Vector2.ZERO
		_sync_stick_actions()
		queue_redraw()
		return true
	if _btn_touches.has(pid):
		var bid := String(_btn_touches[pid])
		_btn_touches.erase(pid)
		if bid != "key_f":
			_set_act(bid, false)
		queue_redraw()
		return true
	return false

func _input(event: InputEvent) -> void:
	if not _is_active():
		if not _pressed_actions.is_empty() or _stick_touch_id >= 0:
			_release_all()
		return
	if event is InputEventScreenTouch:
		var p: Vector2 = get_viewport().get_canvas_transform().affine_inverse() * event.position
		var hit := _handle_pointer_down(event.index, p) if event.pressed else _handle_pointer_up(event.index)
		if hit:
			get_viewport().set_input_as_handled()
	elif event is InputEventScreenDrag:
		var p2: Vector2 = get_viewport().get_canvas_transform().affine_inverse() * event.position
		if _handle_pointer_move(event.index, p2):
			get_viewport().set_input_as_handled()
	elif event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT:
		var mp := get_local_mouse_position()
		var hit_m := _handle_pointer_down(999, mp) if event.pressed else _handle_pointer_up(999)
		if hit_m:
			get_viewport().set_input_as_handled()
	elif event is InputEventMouseMotion and (_stick_touch_id == 999 or _btn_touches.has(999)):
		if _handle_pointer_move(999, get_local_mouse_position()):
			get_viewport().set_input_as_handled()

func _process(_delta: float) -> void:
	var vis := _is_active()
	if visible != vis:
		visible = vis
		if not vis:
			_release_all()
	if vis:
		queue_redraw()

func _draw() -> void:
	if not _is_active():
		return
	# 1. Translucent Virtual Analog Joystick (Bottom-Left)
	draw_circle(STICK_CENTER, STICK_R, Color(0.05, 0.07, 0.12, 0.42))
	draw_arc(STICK_CENTER, STICK_R, 0.0, TAU, 32, Color(BRASS, 0.62), 1.1, true)
	draw_arc(STICK_CENTER, STICK_R * 0.42, 0.0, TAU, 20, Color(BRASS, 0.22), 0.7, true)
	var knob := STICK_CENTER + _stick_vec * (STICK_R - 8.0)
	draw_circle(knob, KNOB_R, Color(0.14, 0.18, 0.26, 0.76))
	draw_arc(knob, KNOB_R, 0.0, TAU, 24, ICE if _stick_touch_id >= 0 else GOLD, 1.2, true)
	draw_circle(knob, 3.0, ICE if _stick_touch_id >= 0 else GOLD)

	# 2. Translucent Virtual Action Buttons (Bottom-Right)
	for b in BUTTONS:
		var p: Vector2 = b.pos
		var r: float = float(b.r)
		var c: Color = b.col
		var bid := String(b.id)
		var held := _pressed_actions.has(bid) or _btn_touches.values().has(bid)
		draw_circle(p, r, Color(c.r * 0.28, c.g * 0.28, c.b * 0.30, 0.72) if held else Color(0.05, 0.07, 0.12, 0.46))
		draw_arc(p, r, 0.0, TAU, 24, Color(c, 0.96 if held else 0.64), 1.4 if held else 1.0, true)
		var lbl := String(b.label)
		var lw := font.get_string_size(lbl, HORIZONTAL_ALIGNMENT_LEFT, -1, 10).x
		draw_string(font, Vector2(p.x - lw * 0.5, p.y + 3.0), lbl, HORIZONTAL_ALIGNMENT_LEFT, -1, 10, IVORY if held else c)
		var sub := String(b.sub)
		var sw := font.get_string_size(sub, HORIZONTAL_ALIGNMENT_LEFT, -1, 6).x
		draw_string(font, Vector2(p.x - sw * 0.5, p.y + 11.0), sub, HORIZONTAL_ALIGNMENT_LEFT, -1, 6, Color(IVORY, 0.76))
