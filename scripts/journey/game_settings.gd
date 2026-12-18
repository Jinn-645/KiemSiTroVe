extends RefCounted
## Persistent Audio, Display, Particle, Comfort & Keyboard+Mouse Input Remapping Manager.
## Configures Master / BGM / SFX AudioServer buses and binds Mouse + Keyboard actions cleanly.

const SETTINGS_PATH := "user://demo75_settings_v1.json"

const RESOLUTIONS := [
	Vector2i(1280, 720),
	Vector2i(1366, 768),
	Vector2i(1600, 900),
	Vector2i(1920, 1080)
]

const REMAP_ACTIONS := [
	["attack", "Chém kiếm"],
	["parry", "Đỡ / Phản đòn"],
	["jump", "Nhảy / Nhảy đôi"],
	["dash", "Lướt né"],
	["interact", "Phá Ấn"],
	["bow", "Kiếm Khí"],
	["heal", "Tụ khí hồi máu"]
]

const DEFAULT_PRIMARY := {
	"attack": [{"kind": "key", "code": KEY_J}, {"kind": "mouse", "button": MOUSE_BUTTON_LEFT}],
	"parry": [{"kind": "key", "code": KEY_L}, {"kind": "mouse", "button": MOUSE_BUTTON_RIGHT}],
	"jump": [{"kind": "key", "code": KEY_SPACE}],
	"dash": [{"kind": "key", "code": KEY_SHIFT}],
	"interact": [{"kind": "key", "code": KEY_E}],
	"bow": [{"kind": "key", "code": KEY_Q}, {"kind": "mouse", "button": MOUSE_BUTTON_XBUTTON1}],
	"heal": [{"kind": "key", "code": KEY_R}],
	"use_potion": [{"kind": "key", "code": KEY_V}, {"kind": "mouse", "button": MOUSE_BUTTON_MIDDLE}]
}

static var master_vol := 0.85
static var bgm_vol := 0.72
static var sfx_vol := 0.85
static var fullscreen := false
static var resolution_idx := 0   # 0..3 into RESOLUTIONS (Part 4.2 Resolutions)
static var particles_level := 2  # 0 = Tắt, 1 = Vừa, 2 = Cao
static var shake_mode := 2       # 0 = Tắt, 1 = 50%, 2 = 100%
static var touch_controls := false # Part 4.1 / HW04 Optional On-Screen Virtual Joystick & Buttons
static var save_format := 0      # 0 = JSON + BIN, 1 = BINARY (.dat), 2 = JSON (.json)
static var active_scheme := "KB + CHUỘT"
static var bgm_duck_db := 0.0    # Driven smoothly by BgmDirector Audio Mixer Snapshots
static var custom_binds: Dictionary = {}
static var _initialized := false

static func ensure_initialized(tree_root: Node = null) -> void:
	ensure_audio_buses()
	ensure_default_actions()
	if not _initialized:
		_initialized = true
		load_settings()
	apply_all(tree_root)

static func ensure_audio_buses() -> void:
	if AudioServer.get_bus_index("BGM") < 0:
		var idx := AudioServer.bus_count
		AudioServer.add_bus(idx)
		AudioServer.set_bus_name(idx, "BGM")
		AudioServer.set_bus_send(idx, "Master")
	var bgm_i := AudioServer.get_bus_index("BGM")
	if bgm_i >= 0 and AudioServer.get_bus_effect_count(bgm_i) == 0:
		var lpf := AudioEffectLowPassFilter.new()
		lpf.cutoff_hz = 20500.0
		lpf.resonance = 0.55
		AudioServer.add_bus_effect(bgm_i, lpf, 0)
	if AudioServer.get_bus_index("SFX") < 0:
		var idx2 := AudioServer.bus_count
		AudioServer.add_bus(idx2)
		AudioServer.set_bus_name(idx2, "SFX")
		AudioServer.set_bus_send(idx2, "Master")

static func _add_mouse_if_missing(action: String, btn: MouseButton) -> void:
	if not InputMap.has_action(action):
		InputMap.add_action(action, 0.2)
	for ev in InputMap.action_get_events(action):
		if ev is InputEventMouseButton and ev.button_index == btn:
			return
	var mb := InputEventMouseButton.new()
	mb.button_index = btn
	InputMap.action_add_event(action, mb)

static func _add_key_if_missing(action: String, code: Key) -> void:
	if not InputMap.has_action(action):
		InputMap.add_action(action, 0.2)
	for ev in InputMap.action_get_events(action):
		if ev is InputEventKey and (ev.keycode == code or ev.physical_keycode == code):
			return
	var ek := InputEventKey.new()
	ek.keycode = code
	InputMap.action_add_event(action, ek)

static func _add_joy_button_if_missing(action: String, btn: JoyButton) -> void:
	if not InputMap.has_action(action):
		InputMap.add_action(action, 0.2)
	for ev in InputMap.action_get_events(action):
		if ev is InputEventJoypadButton and ev.button_index == btn:
			return
	var jb := InputEventJoypadButton.new()
	jb.button_index = btn
	InputMap.action_add_event(action, jb)

static func _add_joy_axis_if_missing(action: String, axis: JoyAxis, val: float) -> void:
	if not InputMap.has_action(action):
		InputMap.add_action(action, 0.25)
	for ev in InputMap.action_get_events(action):
		if ev is InputEventJoypadMotion and ev.axis == axis and signf(ev.axis_value) == signf(val):
			return
	var jm := InputEventJoypadMotion.new()
	jm.axis = axis
	jm.axis_value = val
	InputMap.action_add_event(action, jm)

static func ensure_default_actions() -> void:
	_add_mouse_if_missing("attack", MOUSE_BUTTON_LEFT)
	_add_mouse_if_missing("parry", MOUSE_BUTTON_RIGHT)
	_add_mouse_if_missing("bow", MOUSE_BUTTON_XBUTTON1)
	_add_key_if_missing("use_potion", KEY_V)
	_add_mouse_if_missing("use_potion", MOUSE_BUTTON_MIDDLE)
	# CSC13007 Part 4.1 Control Schemes — Standard Gamepad Auto-Bindings
	_add_joy_axis_if_missing("move_left", JOY_AXIS_LEFT_X, -1.0)
	_add_joy_axis_if_missing("move_right", JOY_AXIS_LEFT_X, 1.0)
	_add_joy_axis_if_missing("move_up", JOY_AXIS_LEFT_Y, -1.0)
	_add_joy_axis_if_missing("move_down", JOY_AXIS_LEFT_Y, 1.0)
	_add_joy_button_if_missing("move_left", JOY_BUTTON_DPAD_LEFT)
	_add_joy_button_if_missing("move_right", JOY_BUTTON_DPAD_RIGHT)
	_add_joy_button_if_missing("move_up", JOY_BUTTON_DPAD_UP)
	_add_joy_button_if_missing("move_down", JOY_BUTTON_DPAD_DOWN)
	_add_joy_button_if_missing("jump", JOY_BUTTON_A)
	_add_joy_button_if_missing("attack", JOY_BUTTON_X)
	_add_joy_button_if_missing("parry", JOY_BUTTON_RIGHT_SHOULDER)
	_add_joy_button_if_missing("parry", JOY_BUTTON_LEFT_SHOULDER)
	_add_joy_button_if_missing("dash", JOY_BUTTON_B)
	_add_joy_button_if_missing("interact", JOY_BUTTON_Y)
	_add_joy_axis_if_missing("bow", JOY_AXIS_TRIGGER_RIGHT, 1.0)
	_add_joy_axis_if_missing("heal", JOY_AXIS_TRIGGER_LEFT, 1.0)
	_add_joy_button_if_missing("use_potion", JOY_BUTTON_BACK)

static func _vol_to_db(v: float) -> float:
	if v <= 0.01:
		return -80.0
	return linear_to_db(clampf(v, 0.01, 1.2))

static func apply_all(tree_root: Node = null) -> void:
	ensure_audio_buses()
	var m_idx := AudioServer.get_bus_index("Master")
	var b_idx := AudioServer.get_bus_index("BGM")
	var s_idx := AudioServer.get_bus_index("SFX")
	if m_idx >= 0:
		AudioServer.set_bus_mute(m_idx, master_vol <= 0.01)
		AudioServer.set_bus_volume_db(m_idx, _vol_to_db(master_vol))
	if b_idx >= 0:
		AudioServer.set_bus_mute(b_idx, bgm_vol <= 0.01)
		AudioServer.set_bus_volume_db(b_idx, _vol_to_db(bgm_vol) + bgm_duck_db)
	if s_idx >= 0:
		AudioServer.set_bus_mute(s_idx, sfx_vol <= 0.01)
		AudioServer.set_bus_volume_db(s_idx, _vol_to_db(sfx_vol))
	if DisplayServer.get_name() != "headless":
		var cur_fs := DisplayServer.window_get_mode() in [DisplayServer.WINDOW_MODE_FULLSCREEN, DisplayServer.WINDOW_MODE_EXCLUSIVE_FULLSCREEN]
		if fullscreen != cur_fs:
			DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_FULLSCREEN if fullscreen else DisplayServer.WINDOW_MODE_WINDOWED)
		if not fullscreen:
			resolution_idx = clampi(resolution_idx, 0, RESOLUTIONS.size() - 1)
			var target_sz: Vector2i = RESOLUTIONS[resolution_idx]
			if DisplayServer.window_get_size() != target_sz:
				DisplayServer.window_set_size(target_sz)
				var scr_sz := DisplayServer.screen_get_usable_rect().size
				if scr_sz.x >= target_sz.x and scr_sz.y >= target_sz.y:
					var scr_pos := DisplayServer.screen_get_usable_rect().position
					DisplayServer.window_set_position(scr_pos + (scr_sz - target_sz) / 2)
	if tree_root != null:
		var hf := tree_root.get_node_or_null("/root/HitFeel")
		if hf != null:
			hf.shake_scale = 1.0 if shake_mode == 2 else (0.5 if shake_mode == 1 else 0.0)
			hf.flash_enabled = (shake_mode > 0)
	_apply_custom_binds()

static func _apply_custom_binds() -> void:
	for action in custom_binds.keys():
		if not InputMap.has_action(action):
			continue
		var spec = custom_binds[action]
		if not (spec is Dictionary):
			continue
		if spec.get("kind", "") == "key":
			var code := int(spec.get("code", 0)) as Key
			if code > 0:
				# Replace primary key event while keeping mouse bindings intact
				var keep: Array[InputEvent] = []
				for ev in InputMap.action_get_events(action):
					if not (ev is InputEventKey):
						keep.append(ev)
				InputMap.action_erase_events(action)
				var nk := InputEventKey.new()
				nk.keycode = code
				InputMap.action_add_event(action, nk)
				for ev_k in keep:
					InputMap.action_add_event(action, ev_k)
		elif spec.get("kind", "") == "mouse":
			var btn := int(spec.get("button", 0)) as MouseButton
			if btn > 0:
				var keep_m: Array[InputEvent] = []
				for ev in InputMap.action_get_events(action):
					if not (ev is InputEventMouseButton):
						keep_m.append(ev)
				InputMap.action_erase_events(action)
				for ev_k2 in keep_m:
					InputMap.action_add_event(action, ev_k2)
				var nm := InputEventMouseButton.new()
				nm.button_index = btn
				InputMap.action_add_event(action, nm)

const RESERVED_KEYS := [KEY_ESCAPE, KEY_M, KEY_W, KEY_A, KEY_S, KEY_D, KEY_UP, KEY_DOWN, KEY_LEFT, KEY_RIGHT, KEY_F, KEY_B, KEY_K, KEY_N, KEY_TAB, KEY_ENTER, KEY_KP_ENTER]

static func bind_action_event(action: String, event: InputEvent, tree_root: Node = null) -> String:
	if event is InputEventKey and event.pressed:
		var k: Key = event.keycode if event.keycode != KEY_NONE else event.physical_keycode
		if k == KEY_NONE:
			return "Không thể gán nút này"
		if k in RESERVED_KEYS:
			return "Phím này dành cho di chuyển hoặc hệ thống"
		for other in DEFAULT_PRIMARY.keys():
			if other == action:
				continue
			for ev in InputMap.action_get_events(other):
				if ev is InputEventKey and (ev.keycode == k or ev.physical_keycode == k):
					return "Phím này đang gán cho hành động khác"
		custom_binds[action] = {"kind": "key", "code": int(k)}
		apply_all(tree_root)
		save_settings()
		return "OK"
	if event is InputEventMouseButton and event.pressed:
		if event.button_index in [MOUSE_BUTTON_WHEEL_UP, MOUSE_BUTTON_WHEEL_DOWN]:
			return "Không hỗ trợ cuộn chuột cho nút chiến đấu"
		for other in DEFAULT_PRIMARY.keys():
			if other == action:
				continue
			for ev in InputMap.action_get_events(other):
				if ev is InputEventMouseButton and ev.button_index == event.button_index:
					return "Nút chuột này đang gán cho hành động khác"
		custom_binds[action] = {"kind": "mouse", "button": int(event.button_index)}
		apply_all(tree_root)
		save_settings()
		return "OK"
	return "Không thể gán nút này"

static func reset_controls(tree_root: Node = null) -> void:
	custom_binds.clear()
	for action in DEFAULT_PRIMARY.keys():
		if not InputMap.has_action(action):
			InputMap.add_action(action, 0.2)
		InputMap.action_erase_events(action)
		for spec in DEFAULT_PRIMARY[action]:
			if spec.kind == "key":
				var ek := InputEventKey.new()
				ek.keycode = spec.code
				InputMap.action_add_event(action, ek)
			elif spec.kind == "mouse":
				var em := InputEventMouseButton.new()
				em.button_index = spec.button
				InputMap.action_add_event(action, em)
	apply_all(tree_root)
	save_settings()

static func binding_label(action: String) -> String:
	if not InputMap.has_action(action):
		return "—"
	var key_str := ""
	var mouse_str := ""
	for ev in InputMap.action_get_events(action):
		if ev is InputEventKey and key_str.is_empty():
			var kc: Key = ev.keycode if ev.keycode != 0 else ev.physical_keycode
			key_str = OS.get_keycode_string(kc)
			if key_str == "Space": key_str = "Space"
		elif ev is InputEventMouseButton and mouse_str.is_empty():
			match ev.button_index:
				MOUSE_BUTTON_LEFT: mouse_str = "Chuột Trái"
				MOUSE_BUTTON_RIGHT: mouse_str = "Chuột Phải"
				MOUSE_BUTTON_MIDDLE: mouse_str = "Chuột Giữa"
				MOUSE_BUTTON_XBUTTON1: mouse_str = "Chuột Hông 1"
				MOUSE_BUTTON_XBUTTON2: mouse_str = "Chuột Hông 2"
				_: mouse_str = "Chuột " + str(ev.button_index)
	if not key_str.is_empty() and not mouse_str.is_empty():
		return key_str + " / " + mouse_str
	return key_str if not key_str.is_empty() else (mouse_str if not mouse_str.is_empty() else "—")

static func resolution_label() -> String:
	var r: Vector2i = RESOLUTIONS[clampi(resolution_idx, 0, RESOLUTIONS.size() - 1)]
	return "%d×%d" % [r.x, r.y]

static func save_format_label() -> String:
	match save_format:
		1: return "BINARY (.dat)"
		2: return "JSON (.json)"
		_: return "JSON + BIN"

static func notify_input_device(event: InputEvent) -> void:
	if event is InputEventJoypadButton or (event is InputEventJoypadMotion and absf(event.axis_value) > 0.35):
		active_scheme = "TAY CẦM"
	elif event is InputEventScreenTouch or event is InputEventScreenDrag:
		active_scheme = "CẢM ỨNG"
	elif event is InputEventKey or event is InputEventMouseButton:
		if not touch_controls:
			active_scheme = "KB + CHUỘT"

static func particles_label() -> String:
	return "CAO" if particles_level >= 2 else ("VỪA" if particles_level == 1 else "TẮT")

static func shake_label() -> String:
	return "100%" if shake_mode >= 2 else ("50%" if shake_mode == 1 else "TẮT")

static func save_settings() -> void:
	if DisplayServer.get_name() == "headless":
		return
	var f := FileAccess.open(SETTINGS_PATH, FileAccess.WRITE)
	if f:
		f.store_string(JSON.stringify({
			"master": master_vol,
			"bgm": bgm_vol,
			"sfx": sfx_vol,
			"fullscreen": fullscreen,
			"resolution_idx": resolution_idx,
			"particles": particles_level,
			"shake": shake_mode,
			"touch_controls": touch_controls,
			"save_format": save_format,
			"binds": custom_binds
		}))
		f.close()

static func load_settings() -> void:
	if DisplayServer.get_name() == "headless" or not FileAccess.file_exists(SETTINGS_PATH):
		return
	var parsed = JSON.parse_string(FileAccess.get_file_as_string(SETTINGS_PATH))
	if parsed is Dictionary:
		master_vol = clampf(float(parsed.get("master", master_vol)), 0.0, 1.0)
		bgm_vol = clampf(float(parsed.get("bgm", bgm_vol)), 0.0, 1.0)
		sfx_vol = clampf(float(parsed.get("sfx", sfx_vol)), 0.0, 1.0)
		fullscreen = bool(parsed.get("fullscreen", fullscreen))
		resolution_idx = clampi(int(parsed.get("resolution_idx", resolution_idx)), 0, RESOLUTIONS.size() - 1)
		particles_level = clampi(int(parsed.get("particles", particles_level)), 0, 2)
		shake_mode = clampi(int(parsed.get("shake", shake_mode)), 0, 2)
		touch_controls = bool(parsed.get("touch_controls", touch_controls))
		save_format = clampi(int(parsed.get("save_format", save_format)), 0, 2)
		if parsed.get("binds") is Dictionary:
			custom_binds = parsed.binds
