extends Control
## Native Godot Scene-Tree Main Menu, Pause Menu (ESC), Options (Display & Live Key/Mouse Remap),
## 3 Save Profiles (Dual JSON/Binary) + Chapter Select, and Combat Guide for Demo 75%.
## Mở res://scenes/world/journey.tscn hoặc res://scenes/ui/main_menu_ui.tscn trong Godot Editor
## để kéo thả, đổi chữ, đổi cỡ, đổi màu trực tiếp từng thành phần giao diện!

const Rooms = preload("res://scripts/journey/rooms.gd")
const Cartography = preload("res://scripts/journey/cartography.gd")
const GameSettings = preload("res://scripts/journey/game_settings.gd")
const Jades = preload("res://scripts/journey/jades.gd")

const GOLD := Color("f6d892")
const GOLD_BRIGHT := Color("ffe8b0")
const ICE := Color("7cece4")
const JADE_GREEN := Color("56f2b4")
const IVORY := Color("efe5d0")
const PALE := Color("cfc3ab")
const MUTED := Color("8d9aa6")
const ROMAN := ["I", "II", "III"]

enum View { NONE, TITLE, PAUSE, OPTIONS, SLOTS, TUTORIAL }

var game
var view: int = View.NONE
var return_view: int = View.TITLE
var active_slot: int = 1
var waiting_remap_action: String = ""
var status_note: String = ""
var status_note_t: float = 0.0
var ui_time: float = 0.0

var _title_panel: Control
var _pause_panel: Control
var _options_panel: Control
var _slots_panel: Control
var _tutorial_panel: Control
var _soul_emblem: TextureRect

func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	process_mode = Node.PROCESS_MODE_ALWAYS
	_title_panel = get_node_or_null("TitleScreen") as Control
	_pause_panel = get_node_or_null("PausePanel") as Control
	_options_panel = get_node_or_null("OptionsPanel") as Control
	_slots_panel = get_node_or_null("SlotsPanel") as Control
	_tutorial_panel = get_node_or_null("TutorialPanel") as Control
	_soul_emblem = get_node_or_null("TitleScreen/HeaderBox/TitleRow/SoulEmblem") as TextureRect

	# TitleScreen buttons
	_wire_btn("TitleScreen/MenuButtons/BtnContinue", _on_title_continue)
	_wire_btn("TitleScreen/MenuButtons/BtnSlots", func(): _open_sub(View.SLOTS))
	_wire_btn("TitleScreen/MenuButtons/BtnTutorial", func(): _open_sub(View.TUTORIAL))
	_wire_btn("TitleScreen/MenuButtons/BtnOptions", func(): _open_sub(View.OPTIONS))
	_wire_btn("TitleScreen/MenuButtons/BtnQuit", func(): get_tree().quit())

	# PausePanel buttons
	_wire_btn("PausePanel/CenterCard/VBox/BtnResume", close_menu)
	_wire_btn("PausePanel/CenterCard/VBox/BtnPauseSlots", func(): _open_sub(View.SLOTS))
	_wire_btn("PausePanel/CenterCard/VBox/BtnPauseTutorial", func(): _open_sub(View.TUTORIAL))
	_wire_btn("PausePanel/CenterCard/VBox/BtnPauseOptions", func(): _open_sub(View.OPTIONS))
	_wire_btn("PausePanel/CenterCard/VBox/BtnToTitle", open_title)

	# OptionsPanel buttons
	_wire_btn("OptionsPanel/ShellFrame/RootVBox/TopBar/BtnBack", _go_back)
	_wire_btn("OptionsPanel/ShellFrame/RootVBox/Columns/DisplayCol/BtnFullscreen", _toggle_fullscreen)
	_wire_btn("OptionsPanel/ShellFrame/RootVBox/Columns/DisplayCol/BtnResolution", _cycle_resolution)
	_wire_btn("OptionsPanel/ShellFrame/RootVBox/Columns/DisplayCol/BtnParticles", _cycle_particles)
	_wire_btn("OptionsPanel/ShellFrame/RootVBox/Columns/DisplayCol/BtnShake", _cycle_shake)
	_wire_btn("OptionsPanel/ShellFrame/RootVBox/Columns/DisplayCol/BtnTouch", _toggle_touch)
	_wire_btn("OptionsPanel/ShellFrame/RootVBox/Columns/ControlsCol/BtnResetKeys", _reset_keys)
	for pair in GameSettings.REMAP_ACTIONS:
		var act_name: String = String(pair[0])
		_wire_btn("OptionsPanel/ShellFrame/RootVBox/Columns/ControlsCol/RemapList/Remap_" + act_name, _begin_remap.bind(act_name))

	# SlotsPanel buttons
	_wire_btn("SlotsPanel/ShellFrame/RootVBox/TopBar/BtnBack", _go_back)
	_wire_btn("SlotsPanel/ShellFrame/RootVBox/TopBar/BtnFormat", _cycle_save_format)
	for s in range(1, 4):
		var base: String = "SlotsPanel/ShellFrame/RootVBox/SlotCards/SlotCard%d/VBox" % s
		_wire_btn(base + "/ActionsRow/BtnLoad", func(): load_from_slot(s, false))
		_wire_btn(base + "/ActionsRow/BtnNew", func(): load_from_slot(s, true))
		_wire_btn(base + "/BtnSave", func(): save_to_slot(s, false))
	_wire_btn("SlotsPanel/ShellFrame/RootVBox/ChapterCards/ChapterCard1/VBox/BtnChapter", func(): start_chapter_level(1))
	_wire_btn("SlotsPanel/ShellFrame/RootVBox/ChapterCards/ChapterCard2/VBox/BtnChapter", func(): start_chapter_level(2))

	# TutorialPanel buttons
	_wire_btn("TutorialPanel/ShellFrame/RootVBox/TopBar/BtnBack", _go_back)
	_wire_btn("TutorialPanel/ShellFrame/RootVBox/BtnStartPractice", start_interactive_tutorial)

	_apply_view_visibility()

func _wire_btn(node_path: String, cb: Callable) -> void:
	var b: BaseButton = get_node_or_null(node_path) as BaseButton
	if b != null:
		b.pressed.connect(func():
			if game and "sound" in game and game.sound:
				game.sound.cue("ui_tick")
			cb.call()
		)

func blocks_world_input() -> bool:
	return view != View.NONE

func open_title() -> void:
	view = View.TITLE
	return_view = View.TITLE
	waiting_remap_action = ""
	mouse_filter = Control.MOUSE_FILTER_STOP
	get_tree().paused = true
	if game and "bgm" in game and game.bgm:
		game.bgm.sync_for_world(game, true)
	_apply_view_visibility()
	_refresh_title_ui()
	_focus_first("TitleScreen/MenuButtons/BtnContinue")

func open_pause() -> void:
	view = View.PAUSE
	return_view = View.PAUSE
	waiting_remap_action = ""
	mouse_filter = Control.MOUSE_FILTER_STOP
	get_tree().paused = true
	_apply_view_visibility()
	_refresh_pause_ui()
	_focus_first("PausePanel/CenterCard/VBox/BtnResume")

func close_menu() -> void:
	view = View.NONE
	waiting_remap_action = ""
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	if is_inside_tree():
		get_tree().paused = false
	if game and "bgm" in game and game.bgm:
		game.bgm.sync_for_world(game, false)
	_apply_view_visibility()

func _open_sub(target_view: int) -> void:
	return_view = view if view in [View.TITLE, View.PAUSE] else return_view
	view = target_view
	waiting_remap_action = ""
	_apply_view_visibility()
	match view:
		View.OPTIONS:
			_refresh_options_ui()
			_focus_first("OptionsPanel/ShellFrame/RootVBox/Columns/DisplayCol/BtnFullscreen")
		View.SLOTS:
			_refresh_slots_ui()
			_focus_first("SlotsPanel/ShellFrame/RootVBox/SlotCards/SlotCard1/VBox/ActionsRow/BtnLoad")
		View.TUTORIAL:
			_focus_first("TutorialPanel/ShellFrame/RootVBox/BtnStartPractice")

func _go_back() -> void:
	waiting_remap_action = ""
	if return_view == View.PAUSE:
		open_pause()
	else:
		open_title()

func _focus_first(node_path: String) -> void:
	var c: Control = get_node_or_null(node_path) as Control
	if c != null and c.visible and c.focus_mode != Control.FOCUS_NONE:
		c.grab_focus()

func _apply_view_visibility() -> void:
	if _title_panel: _title_panel.visible = (view == View.TITLE)
	if _pause_panel: _pause_panel.visible = (view == View.PAUSE)
	if _options_panel: _options_panel.visible = (view == View.OPTIONS)
	if _slots_panel: _slots_panel.visible = (view == View.SLOTS)
	if _tutorial_panel: _tutorial_panel.visible = (view == View.TUTORIAL)
	visible = (view != View.NONE)

func _notify(msg: String) -> void:
	status_note = msg
	status_note_t = 3.0
	_update_status_labels()

func _update_status_labels() -> void:
	var opt_foot: Label = get_node_or_null("OptionsPanel/ShellFrame/RootVBox/StatusFooter") as Label
	if opt_foot != null:
		opt_foot.text = status_note if not status_note.is_empty() else "Click trực tiếp bằng chuột hoặc dùng phím mũi tên / Enter   ·   ESC quay lại"
		opt_foot.add_theme_color_override("font_color", JADE_GREEN if not status_note.is_empty() else MUTED)
	var slot_foot: Label = get_node_or_null("SlotsPanel/ShellFrame/RootVBox/StatusFooter") as Label
	if slot_foot != null:
		slot_foot.text = status_note if not status_note.is_empty() else "Tự động lưu tại Đèn Trấn Hồn hoặc ghi thủ công vào 3 hồ sơ từ màn Tạm dừng"
		slot_foot.add_theme_color_override("font_color", JADE_GREEN if not status_note.is_empty() else MUTED)

func _refresh_title_ui() -> void:
	var btn_c: Button = get_node_or_null("TitleScreen/MenuButtons/BtnContinue") as Button
	if btn_c != null:
		var s_info: Dictionary = read_slot_summary(active_slot)
		var has_save: bool = bool(s_info.exists)
		if has_save:
			btn_c.text = "Tiếp tục  ·  %s" % String(Rooms.NAMES.get(String(s_info.cp), "1A"))
		else:
			btn_c.text = "Khởi hành"

func _refresh_pause_ui() -> void:
	var sub: Label = get_node_or_null("PausePanel/CenterCard/VBox/RoomSubtitle") as Label
	if sub != null and game:
		sub.text = "%s  ·  %s" % [String(game.id), String(Rooms.NAMES.get(String(game.id), ""))]

func _refresh_options_ui() -> void:
	_set_btn_text("OptionsPanel/ShellFrame/RootVBox/Columns/DisplayCol/BtnFullscreen",
		"Chế độ màn hình:   ‹ %s ›" % ("Toàn màn hình" if GameSettings.fullscreen else "Cửa sổ"))
	_set_btn_text("OptionsPanel/ShellFrame/RootVBox/Columns/DisplayCol/BtnResolution",
		"Độ phân giải:   ‹ %s ›" % GameSettings.resolution_label())
	_set_btn_text("OptionsPanel/ShellFrame/RootVBox/Columns/DisplayCol/BtnParticles",
		"Hạt môi trường:   ‹ %s ›" % GameSettings.particles_label().capitalize())
	_set_btn_text("OptionsPanel/ShellFrame/RootVBox/Columns/DisplayCol/BtnShake",
		"Rung & Chớp đòn:   ‹ %s ›" % GameSettings.shake_label())
	_set_btn_text("OptionsPanel/ShellFrame/RootVBox/Columns/DisplayCol/BtnTouch",
		"Joystick / Phím ảo:   ‹ %s ›" % ("Bật" if GameSettings.touch_controls else "Tắt"))
	var dev: Label = get_node_or_null("OptionsPanel/ShellFrame/RootVBox/Columns/ControlsCol/ControlsHeaderRow/DeviceLabel") as Label
	if dev != null:
		dev.text = "Thiết bị: " + GameSettings.active_scheme
	for pair in GameSettings.REMAP_ACTIONS:
		var act_name: String = String(pair[0])
		var act_title: String = String(pair[1])
		var waiting: bool = (waiting_remap_action == act_name)
		var bind_txt: String = "Nhấn phím / chuột..." if waiting else GameSettings.binding_label(act_name)
		var b: Button = get_node_or_null("OptionsPanel/ShellFrame/RootVBox/Columns/ControlsCol/RemapList/Remap_" + act_name) as Button
		if b != null:
			b.text = "%s   —   %s" % [act_title, bind_txt]
			b.add_theme_color_override("font_color", ICE if waiting else IVORY)
	_update_status_labels()

func _refresh_slots_ui() -> void:
	_set_btn_text("SlotsPanel/ShellFrame/RootVBox/TopBar/BtnFormat", "Định dạng: ‹ %s ›" % GameSettings.save_format_label())
	for s in range(1, 4):
		var base: String = "SlotsPanel/ShellFrame/RootVBox/SlotCards/SlotCard%d/VBox" % s
		var info: Dictionary = read_slot_summary(s)
		var exists: bool = bool(info.exists)
		var is_cur: bool = (active_slot == s)
		var badge: Label = get_node_or_null(base + "/Header/SlotBadge") as Label
		var fmt_tag: String = String(info.get("fmt", ""))
		if badge != null:
			if is_cur:
				badge.text = "Đang dùng" + ("" if fmt_tag.is_empty() else " · " + fmt_tag)
				badge.add_theme_color_override("font_color", ICE)
			else:
				badge.text = fmt_tag
				badge.add_theme_color_override("font_color", MUTED)
		var l_chap: Label = get_node_or_null(base + "/SlotChapter") as Label
		var l_loc: Label = get_node_or_null(base + "/SlotLocation") as Label
		var l_prog: Label = get_node_or_null(base + "/SlotProgress") as Label
		var b_load: Button = get_node_or_null(base + "/ActionsRow/BtnLoad") as Button
		var b_new: Button = get_node_or_null(base + "/ActionsRow/BtnNew") as Button
		var b_save: Button = get_node_or_null(base + "/BtnSave") as Button
		if exists:
			var cp_id: String = String(info.cp)
			var fl: Dictionary = info.flags
			var chap: int = clampi(int(cp_id.left(1)) - 1, 0, 2)
			var seals: int = int(fl.has("gift1E")) + int(fl.has("gift2F"))
			var jades_n := 0
			for ji in Jades.CATALOG:
				if fl.has("jade_" + String(ji.id)):
					jades_n += 1
			if l_chap:
				l_chap.text = "Chương %s · %s" % [ROMAN[chap], String(Rooms.REGIONS[chap])]
				l_chap.add_theme_color_override("font_color", Cartography.TONES[chap])
			if l_loc:
				l_loc.text = "Đèn nghỉ: %s" % String(Rooms.NAMES.get(cp_id, cp_id))
				l_loc.add_theme_color_override("font_color", IVORY)
			if l_prog:
				l_prog.text = "Ấn %d/2  ·  Ngọc %d/4" % [seals, jades_n]
				l_prog.add_theme_color_override("font_color", PALE)
			if b_load:
				b_load.visible = true
				b_load.text = "❖ Tiếp tục"
			if b_new:
				b_new.text = "Chơi mới"
		else:
			if l_chap:
				l_chap.text = "Chưa có dấu chân"
				l_chap.add_theme_color_override("font_color", MUTED)
			if l_loc:
				l_loc.text = "Bắt đầu từ Lò Lửa Xanh"
				l_loc.add_theme_color_override("font_color", Color("667488"))
			if l_prog:
				l_prog.text = ""
			if b_load:
				b_load.visible = false
			if b_new:
				b_new.text = "❖ Khởi hành tại đây"
		if b_save:
			b_save.visible = (return_view == View.PAUSE)
	_update_status_labels()

func _set_btn_text(path: String, txt: String) -> void:
	var b: Button = get_node_or_null(path) as Button
	if b != null:
		b.text = txt

func _on_title_continue() -> void:
	load_from_slot(active_slot, false)

func _toggle_fullscreen() -> void:
	GameSettings.fullscreen = not GameSettings.fullscreen
	GameSettings.apply_all(game)
	GameSettings.save_settings()
	_refresh_options_ui()

func _cycle_resolution() -> void:
	GameSettings.resolution_idx = (GameSettings.resolution_idx + 1) % GameSettings.RESOLUTIONS.size()
	GameSettings.fullscreen = false
	GameSettings.apply_all(game)
	GameSettings.save_settings()
	_notify("Độ phân giải cửa sổ: " + GameSettings.resolution_label())
	_refresh_options_ui()

func _cycle_particles() -> void:
	GameSettings.particles_level = (GameSettings.particles_level + 1) % 3
	GameSettings.apply_all(game)
	GameSettings.save_settings()
	if game and "stage" in game and is_instance_valid(game.stage) and game.stage.has_method("sync_particle_settings"):
		game.stage.sync_particle_settings()
	_refresh_options_ui()

func _cycle_shake() -> void:
	GameSettings.shake_mode = (GameSettings.shake_mode + 1) % 3
	GameSettings.apply_all(game)
	GameSettings.save_settings()
	_refresh_options_ui()

func _toggle_touch() -> void:
	GameSettings.touch_controls = not GameSettings.touch_controls
	GameSettings.active_scheme = "CẢM ỨNG" if GameSettings.touch_controls else "KB + CHUỘT"
	GameSettings.save_settings()
	_notify("Phím ảo & Joystick cảm ứng: " + ("BẬT" if GameSettings.touch_controls else "TẮT"))
	_refresh_options_ui()

func _reset_keys() -> void:
	GameSettings.reset_controls(game)
	_notify("Đã khôi phục phím & chuột mặc định")
	_refresh_options_ui()

func _begin_remap(act_name: String) -> void:
	waiting_remap_action = act_name
	_notify("Nhấn phím hoặc nút chuột mới  (ESC để hủy)")
	_refresh_options_ui()

func _cycle_save_format() -> void:
	GameSettings.save_format = (GameSettings.save_format + 1) % 3
	GameSettings.save_settings()
	_notify("Định dạng lưu/nạp: " + GameSettings.save_format_label())
	_refresh_slots_ui()

func _slot_path(slot: int, binary: bool = false) -> String:
	return "user://demo75_save_slot_%d.%s" % [clampi(slot, 1, 3), "dat" if binary else "json"]

func _read_binary_slot(path: String) -> Dictionary:
	if not FileAccess.file_exists(path):
		return {}
	var f := FileAccess.open(path, FileAccess.READ)
	if f == null:
		return {}
	var magic := f.get_buffer(4).get_string_from_ascii()
	if magic != "KSTV":
		f.close()
		return {}
	var _ver := f.get_16()
	var data = f.get_var(false)
	f.close()
	return data if (data is Dictionary) else {}

func _write_binary_slot(path: String, payload: Dictionary) -> bool:
	var f := FileAccess.open(path, FileAccess.WRITE)
	if f == null:
		return false
	f.store_buffer("KSTV".to_ascii_buffer())
	f.store_16(1)
	f.store_var(payload, false)
	f.close()
	return true

func read_slot_summary(slot: int) -> Dictionary:
	var p_json := _slot_path(slot, false)
	var p_bin := _slot_path(slot, true)
	var parsed = null
	var src_fmt := ""
	if GameSettings.save_format == 1 and FileAccess.file_exists(p_bin):
		var bd := _read_binary_slot(p_bin)
		if not bd.is_empty():
			parsed = bd
			src_fmt = "BIN"
	if parsed == null and FileAccess.file_exists(p_json):
		var jp = JSON.parse_string(FileAccess.get_file_as_string(p_json))
		if jp is Dictionary:
			parsed = jp
			src_fmt = "JSON+BIN" if FileAccess.file_exists(p_bin) else "JSON"
	if parsed == null and FileAccess.file_exists(p_bin):
		var bd2 := _read_binary_slot(p_bin)
		if not bd2.is_empty():
			parsed = bd2
			src_fmt = "BIN"
	if not (parsed is Dictionary):
		return {"exists": false, "cp": "1A", "flags": {}, "fmt": ""}
	var cp_id := String(parsed.get("cp", "1A"))
	if not Rooms.CHAPTER.has(cp_id):
		cp_id = "1A"
	var fl: Dictionary = parsed.get("flags", {}) if (parsed.get("flags") is Dictionary) else {}
	return {"exists": true, "cp": cp_id, "flags": fl, "fmt": src_fmt}

func save_to_slot(slot: int, silent: bool = false) -> void:
	if not game or DisplayServer.get_name() == "headless":
		return
	active_slot = clampi(slot, 1, 3)
	var cp_out := String(game.checkpoint) if Rooms.CHAPTER.has(String(game.checkpoint)) else String(game.id)
	var payload := {"cp": cp_out, "flags": game.flags}
	var wrote_any := false
	if GameSettings.save_format in [0, 2]:
		var f := FileAccess.open(_slot_path(active_slot, false), FileAccess.WRITE)
		if f:
			f.store_string(JSON.stringify(payload))
			f.close()
			wrote_any = true
	if GameSettings.save_format in [0, 1]:
		if _write_binary_slot(_slot_path(active_slot, true), payload):
			wrote_any = true
	if wrote_any and not silent:
		if game.sound:
			game.sound.cue("reward")
		_notify("Đã ghi Hồ sơ %s [%s]  ·  %s" % [ROMAN[active_slot - 1], GameSettings.save_format_label(), String(Rooms.NAMES.get(cp_out, cp_out))])
		if view == View.SLOTS:
			_refresh_slots_ui()

func load_from_slot(slot: int, start_fresh: bool = false) -> void:
	if not game:
		return
	active_slot = clampi(slot, 1, 3)
	var info := read_slot_summary(active_slot)
	game.tour = false
	game.practice = false
	game.review_unlocked = false
	game.closing = false
	if start_fresh or not bool(info.exists):
		game.flags = {}
		game.checkpoint = "1A"
		close_menu()
		game._open("1A", "rest")
		game.say("Khởi hành tại Đường vào làng  ·  Hồ sơ %s" % ROMAN[active_slot - 1], 2.6)
		return
	game.flags = (info.flags as Dictionary).duplicate(true)
	var target_cp := String(info.cp)
	game.checkpoint = target_cp
	close_menu()
	game._open(target_cp, "rest")
	game.say("Hồ sơ %s   •   %s" % [ROMAN[active_slot - 1], String(Rooms.NAMES.get(target_cp, target_cp))], 2.6)

func start_chapter_level(level_num: int) -> void:
	if not game:
		return
	game.tour = false
	game.practice = false
	game.closing = false
	var start_room := "1A"
	var base_flags := {}
	if level_num == 2:
		start_room = "2A"
		base_flags.merge({"clear1C": true, "gate1C2A": true, "seen1A": true, "seen1B": true, "seen1C": true, "fire1B": true, "fire2A": true})
	else:
		level_num = 1
	game.flags = base_flags
	game.checkpoint = start_room
	close_menu()
	game._open(start_room, "rest")
	game.say("Chương %s   •   %s" % [ROMAN[clampi(level_num - 1, 0, 2)], String(Rooms.REGIONS[clampi(level_num - 1, 0, 2)])], 2.8)

func start_interactive_tutorial() -> void:
	if not game:
		return
	game.tour = false
	game.practice = false
	game.closing = false
	game.tutorial_active = true
	game.tutorial_steps = [false, false, false, false, false]
	close_menu()
	game._open("1A", "rest")
	game.say("Thực hiện từng động tác gợi ý để hoàn tất 5 bước chỉ dẫn", 3.4)

func _process(delta: float) -> void:
	if view == View.NONE:
		return
	ui_time += delta
	if status_note_t > 0.0:
		status_note_t = maxf(0.0, status_note_t - delta)
		if status_note_t <= 0.0:
			status_note = ""
			_update_status_labels()
	if view == View.TITLE and _soul_emblem != null and _soul_emblem.texture is AtlasTexture:
		var wf: int = int(floor(ui_time * 9.5)) % 8
		(_soul_emblem.texture as AtlasTexture).region = Rect2(float(wf) * 24.0, 0.0, 24.0, 28.0)

func _input(event: InputEvent) -> void:
	if not game:
		return
	if view == View.NONE:
		if not game.testing and not game.closing and (game.hud == null or not game.hud.opened):
			if event is InputEventKey and event.pressed and not event.echo and event.keycode == KEY_ESCAPE:
				open_pause()
				get_viewport().set_input_as_handled()
		return

	if not waiting_remap_action.is_empty():
		if event is InputEventKey and event.pressed and event.keycode == KEY_ESCAPE:
			waiting_remap_action = ""
			_notify("Đã hủy đổi nút")
			_refresh_options_ui()
			get_viewport().set_input_as_handled()
			return
		if (event is InputEventKey and event.pressed and not event.echo) or (event is InputEventMouseButton and event.pressed):
			var act := waiting_remap_action
			waiting_remap_action = ""
			var res: String = GameSettings.bind_action_event(act, event, game)
			_notify("Đã cập nhật nút điều khiển" if res == "OK" else res)
			_refresh_options_ui()
			get_viewport().set_input_as_handled()
			return
		return

	if event is InputEventKey and event.pressed and not event.echo:
		if event.keycode == KEY_ESCAPE:
			if view in [View.OPTIONS, View.SLOTS, View.TUTORIAL]:
				_go_back()
			elif view == View.PAUSE:
				close_menu()
			get_viewport().set_input_as_handled()
			return
		if event.keycode in [KEY_W, KEY_S]:
			var cur: Control = get_viewport().gui_get_focus_owner()
			if cur != null:
				var nxt: Control = cur.find_valid_focus_neighbor(SIDE_TOP if event.keycode == KEY_W else SIDE_BOTTOM)
				if nxt != null:
					nxt.grab_focus()
					get_viewport().set_input_as_handled()
