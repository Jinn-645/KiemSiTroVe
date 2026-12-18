extends Control
## All coordinates are in the same logical 640 x 360 frame as the platformer.
const Rooms = preload("res://scripts/journey/rooms.gd")
const Cartography = preload("res://scripts/journey/cartography.gd")
const Jades = preload("res://scripts/journey/jades.gd")
const Economy = preload("res://scripts/journey/economy.gd")
const WISP_SHEET := preload("res://assets/sprites/wisp/soul_wisp_sheet.png")
const TRUTH_SEAL_TEX := preload("res://assets/props/truth_seal.png")
const SHARD_TEX := preload("res://assets/props/soul_shard_coin.png")
const POTION_TEX := preload("res://assets/props/healing_elixir.png")
const INCENSE_TEX := preload("res://assets/props/spirit_incense.png")
const AEGIS_TEX := preload("res://assets/props/aegis_talisman.png")
const GOLD := Color("ffda8c")
const ICE := Color("84ede6")
const WHITE := Color("fff4dc")
const MUTED := Color("b1c2c6")
const INK := Color("111727ec")
const TONES := [Color("ffc17d"),Color("82dedb"),Color("ff939a")]
var game
var opened := false
var detailed:=false
var codex_open:=false
var codex_page:=0
var selected_relic:=0
var hovered_relic:=-1
var selected_jade:=0
var hovered_jade:=-1
var jade_notice:=""
var jade_notice_t:=0.0
var selected_shop:=0
var hovered_shop:=-1
var shop_notice:=""
var shop_notice_t:=0.0
var minimap_visible := false
const MINI_ZOOMS := [1.0, 1.6, 2.4]
var mini_zoom_idx := 0
var _last_shards := -1
var _shard_pulse_t := 0.0
var mini_hot := false
var hovered_room := ""
var selected_room := ""
var last_click_room := ""
var last_click_ms := 0
var hovered_btn := ""
var hovered_exit := ""
var exit_rects: Dictionary = {}
var ui_time := 0.0
var font := SystemFont.new()
const BTN_PAGE_MARTIAL := Rect2(132, 13, 88, 21)
const BTN_PAGE_JADES := Rect2(226, 13, 88, 21)
const BTN_PAGE_SHOP := Rect2(-200, -200, 1, 1) # Tắt tab Tiệm rèn ở Bản Demo 75%
const BTN_PAGE_JOURNAL := Rect2(320, 13, 88, 21)
const BTN_CODEX := Rect2(354, 13, 80, 21)
const BTN_TAB := Rect2(436, 13, 88, 21)
const BTN_CLOSE := Rect2(530, 13, 92, 21)
const BTN_COMFORT := Rect2(442, 319, 176, 19)
const BTN_TOUR := Rect2(18, 285, 194, 21)
const BTN_SKILLS := Rect2(223, 285, 194, 21)
const BTN_PRACTICE := Rect2(428, 285, 194, 21)
const BTN_WARP := Rect2(486, 320, 130, 19)

func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	font.font_names=PackedStringArray(["Segoe UI","Arial","DejaVu Sans"])
	font.font_weight=600
	display.font_names=PackedStringArray(["Palatino Linotype","Times New Roman","DejaVu Serif"])
	display.font_weight=600
	mouse_filter=MOUSE_FILTER_IGNORE
	process_mode=PROCESS_MODE_ALWAYS

func _process(delta: float) -> void:
	ui_time+=delta
	if jade_notice_t>0.0:
		jade_notice_t=maxf(0.0,jade_notice_t-delta)
		if jade_notice_t<=0.0:
			jade_notice=""
	if shop_notice_t>0.0:
		shop_notice_t=maxf(0.0,shop_notice_t-delta)
		if shop_notice_t<=0.0:
			shop_notice=""
	var cur_sh := Economy.shards(game)
	if _last_shards < 0:
		_last_shards = cur_sh
	elif cur_sh != _last_shards:
		_last_shards = cur_sh
		_shard_pulse_t = 3.2
	if _shard_pulse_t > 0.0:
		_shard_pulse_t = maxf(0.0, _shard_pulse_t - delta)
	if room_key!=game.id:
		room_key=game.id
		elapsed=0.0
	if not opened:elapsed+=delta
	if game.closing and not opened:
		close_time+=delta
		if close_time>0.2 and (absf(Input.get_axis("move_left","move_right"))>0.1 or absf(game.actor.position.x-game.cfg.gift[0])>56):
			game.closing=false
			game.timer=0.0
	queue_redraw()

func toggle() -> void:
	opened=not opened
	detailed=false
	codex_open=false
	codex_page=0
	hovered_relic=-1
	hovered_jade=-1
	hovered_shop=-1
	jade_notice=""
	jade_notice_t=0.0
	shop_notice=""
	shop_notice_t=0.0
	hovered_room=""
	selected_room=game.id if opened else ""
	last_click_room=""
	last_click_ms=0
	hovered_btn=""
	hovered_exit=""
	mini_hot=false
	mouse_filter=MOUSE_FILTER_STOP if opened else MOUSE_FILTER_IGNORE
	mouse_default_cursor_shape=Control.CURSOR_ARROW
	get_tree().paused=opened
	if game and "bgm" in game and game.bgm != null:
		game.bgm.sync_for_world(game, false)
	queue_redraw()

func open_shop_direct() -> void:
	opened = true
	detailed = false
	codex_open = true
	codex_page = 2
	shop_notice = ""
	mouse_filter = MOUSE_FILTER_STOP
	get_tree().paused = true
	if game and "bgm" in game and game.bgm != null:
		game.bgm.sync_for_world(game, false)
	if game.has_method("mark_tutorial_step"):
		game.mark_tutorial_step(4)
	queue_redraw()

func _buy_selected_shop(idx: int) -> void:
	shop_notice = Economy.buy_item(game, idx)
	shop_notice_t = 3.4
	queue_redraw()

func _sync_default_relic() -> void:
	for i in Cartography.RELIC_META.size():
		if game.tell(String(Cartography.RELIC_META[i][1])):
			selected_relic = i
			return

func _sync_default_jade() -> void:
	for i in Jades.CATALOG.size():
		if game.tell("jade_" + String(Jades.CATALOG[i].id)):
			selected_jade = i
			return

func _toggle_selected_jade(idx: int) -> void:
	if idx < 0 or idx >= Jades.CATALOG.size():
		return
	var jid := String(Jades.CATALOG[idx].id)
	jade_notice = Jades.toggle_equip(game, jid)
	jade_notice_t = 3.2
	if game.sound:
		game.sound.cue("reward" if jade_notice.begins_with("Đã ") else "touch")
	queue_redraw()

func _hit_test(pos: Vector2) -> void:
	hovered_room=""
	hovered_btn=""
	hovered_exit=""
	hovered_relic=-1
	hovered_jade=-1
	hovered_shop=-1
	if codex_open and BTN_PAGE_MARTIAL.has_point(pos): hovered_btn="page_martial"
	elif codex_open and BTN_PAGE_JADES.has_point(pos): hovered_btn="page_jades"
	elif codex_open and BTN_PAGE_SHOP.has_point(pos): hovered_btn="page_shop"
	elif codex_open and BTN_PAGE_JOURNAL.has_point(pos): hovered_btn="page_journal"
	elif not codex_open and BTN_CODEX.has_point(pos): hovered_btn="codex"
	elif BTN_TAB.has_point(pos): hovered_btn="tab"
	elif BTN_CLOSE.has_point(pos): hovered_btn="close"
	elif codex_open:
		if BTN_COMFORT.has_point(pos):
			hovered_btn="comfort"
		elif codex_page == 1:
			for ji in Jades.CATALOG.size():
				if Cartography.jade_slot_rect(ji).has_point(pos):
					hovered_jade = ji
					selected_jade = ji
					break
		elif codex_page == 2:
			for si in Economy.ITEMS.size():
				if Cartography.shop_slot_rect(si).has_point(pos):
					hovered_shop = si
					selected_shop = si
					break
		elif codex_page == 3:
			for ri in Cartography.RELIC_META.size():
				if Cartography.relic_slot_rect(ri).has_point(pos):
					hovered_relic = ri
					selected_relic = ri
					break
	elif detailed:
		for key in exit_rects:
			var er: Rect2=exit_rects[key]
			if er.has_point(pos):
				hovered_exit=key
				break
	else:
		var warp_target: String = selected_room if not selected_room.is_empty() else String(game.id)
		if warp_target != game.id and BTN_WARP.has_point(pos): hovered_btn="warp"
		elif BTN_TOUR.has_point(pos): hovered_btn="tour"
		elif BTN_SKILLS.has_point(pos): hovered_btn="skills"
		elif BTN_PRACTICE.has_point(pos): hovered_btn="practice"
		else:
			for key in Cartography.ATLAS_RECTS:
				var r: Rect2=Cartography.ATLAS_RECTS[key]
				if r.has_point(pos):
					hovered_room=key
					break
	mouse_default_cursor_shape=Control.CURSOR_POINTING_HAND if (hovered_room!="" or hovered_btn!="" or hovered_exit!="" or hovered_relic>=0 or hovered_jade>=0 or hovered_shop>=0) else Control.CURSOR_ARROW

func _input(event: InputEvent) -> void:
	if "main_menu" in game and game.main_menu != null and game.main_menu.blocks_world_input():
		return
	if game.changing or ScreenTransition._busy or (is_instance_valid(game.actor) and game.actor.state==YiPlayer.State.DEAD): return
	if not opened and minimap_visible and not game.closing:
		if event is InputEventMouseMotion:
			var was_hot:=mini_hot
			mini_hot=Cartography.MINI_RECT.has_point(get_local_mouse_position())
			if mini_hot!=was_hot: queue_redraw()
			return
		if event is InputEventMouseButton and event.pressed and event.button_index==MOUSE_BUTTON_LEFT:
			var mp := get_local_mouse_position()
			if Cartography.MINI_ZOOM_OUT_RECT.has_point(mp):
				mini_zoom_idx = maxi(0, mini_zoom_idx - 1)
				if game.sound: game.sound.cue("ui_tick")
				queue_redraw()
				get_viewport().set_input_as_handled()
				return
			if Cartography.MINI_ZOOM_IN_RECT.has_point(mp):
				mini_zoom_idx = mini(MINI_ZOOMS.size() - 1, mini_zoom_idx + 1)
				if game.sound: game.sound.cue("ui_tick")
				queue_redraw()
				get_viewport().set_input_as_handled()
				return
			if Cartography.MINI_RECT.has_point(mp):
				toggle()
				get_viewport().set_input_as_handled()
				return
		if event is InputEventKey and event.pressed and not event.echo:
			if event.keycode in [KEY_EQUAL, KEY_KP_ADD]:
				mini_zoom_idx = mini(MINI_ZOOMS.size() - 1, mini_zoom_idx + 1)
				if game.sound: game.sound.cue("ui_tick")
				queue_redraw()
				get_viewport().set_input_as_handled()
				return
			if event.keycode in [KEY_MINUS, KEY_KP_SUBTRACT]:
				mini_zoom_idx = maxi(0, mini_zoom_idx - 1)
				if game.sound: game.sound.cue("ui_tick")
				queue_redraw()
				get_viewport().set_input_as_handled()
				return
	if opened and event is InputEventMouseMotion:
		_hit_test(get_local_mouse_position())
		queue_redraw()
		return
	if opened and event is InputEventMouseButton and event.pressed and event.button_index==MOUSE_BUTTON_LEFT:
		_hit_test(get_local_mouse_position())
		if hovered_room!="":
			var target:=hovered_room
			var now_ms := Time.get_ticks_msec()
			if target == last_click_room and (now_ms - last_click_ms) <= 420:
				toggle()
				game.jump_to_room(target)
			else:
				selected_room = target
				last_click_room = target
				last_click_ms = now_ms
				if game.sound:
					game.sound.cue("ui_tick")
				queue_redraw()
			get_viewport().set_input_as_handled()
			return
		if hovered_exit!="":
			var target_ex:=hovered_exit.get_slice(":",1) if hovered_exit.contains(":") else hovered_exit
			toggle()
			game.jump_to_room(target_ex)
			get_viewport().set_input_as_handled()
			return
		if hovered_shop>=0:
			selected_shop=hovered_shop
			_buy_selected_shop(selected_shop)
			get_viewport().set_input_as_handled()
			return
		if hovered_jade>=0:
			selected_jade=hovered_jade
			_toggle_selected_jade(selected_jade)
			get_viewport().set_input_as_handled()
			return
		if hovered_relic>=0:
			selected_relic=hovered_relic
			queue_redraw()
			get_viewport().set_input_as_handled()
			return
		match hovered_btn:
			"page_martial":
				codex_open=true
				codex_page=0
				detailed=false
				_hit_test(get_local_mouse_position())
				queue_redraw()
				get_viewport().set_input_as_handled()
				return
			"page_jades":
				codex_open=true
				codex_page=1
				detailed=false
				_sync_default_jade()
				_hit_test(get_local_mouse_position())
				queue_redraw()
				get_viewport().set_input_as_handled()
				return
			"page_shop":
				codex_open=true
				codex_page=2
				detailed=false
				_hit_test(get_local_mouse_position())
				queue_redraw()
				get_viewport().set_input_as_handled()
				return
			"page_journal":
				codex_open=true
				codex_page=3
				detailed=false
				_sync_default_relic()
				_hit_test(get_local_mouse_position())
				queue_redraw()
				get_viewport().set_input_as_handled()
				return
			"codex":
				if not codex_open:
					codex_open=true
					codex_page=0
					detailed=false
				elif codex_page==0:
					codex_page=1
					_sync_default_jade()
				elif codex_page==1:
					codex_page=3
					_sync_default_relic()
				else:
					codex_open=false
					codex_page=0
				_hit_test(get_local_mouse_position())
				queue_redraw()
				get_viewport().set_input_as_handled()
				return
			"comfort":
				HitFeel.cycle_comfort_mode()
				queue_redraw()
				get_viewport().set_input_as_handled()
				return
			"tab":
				codex_open=false
				detailed=not detailed
				_hit_test(get_local_mouse_position())
				queue_redraw()
				get_viewport().set_input_as_handled()
				return
			"close":
				toggle()
				get_viewport().set_input_as_handled()
				return
			"warp":
				var target_w: String = selected_room if not selected_room.is_empty() else String(game.id)
				if target_w != game.id:
					toggle()
					game.jump_to_room(target_w)
				get_viewport().set_input_as_handled()
				return
			"tour":
				toggle()
				game.toggle_review_tour()
				get_viewport().set_input_as_handled()
				return
			"skills":
				game.unlock_demo_skills()
				queue_redraw()
				get_viewport().set_input_as_handled()
				return
			"practice":
				toggle()
				game.toggle_review_practice()
				get_viewport().set_input_as_handled()
				return
		return
	if not (event is InputEventKey and event.pressed and not event.echo): return
	if not opened and event.keycode==KEY_N:
		minimap_visible=not minimap_visible
		queue_redraw()
		get_viewport().set_input_as_handled()
		return
	if event.keycode==KEY_M or (opened and event.keycode==KEY_ESCAPE):
		toggle()
		if opened and game.has_method("mark_tutorial_step"):
			game.mark_tutorial_step(4)
		get_viewport().set_input_as_handled()
	elif opened and event.keycode==KEY_TAB:
		codex_open=false
		detailed=not detailed
		queue_redraw()
		get_viewport().set_input_as_handled()
	elif opened and event.keycode==KEY_K:
		if not codex_open:
			codex_open=true
			codex_page=0
			detailed=false
		elif codex_page==0:
			codex_page=1
			_sync_default_jade()
		elif codex_page==1:
			codex_page=3
			_sync_default_relic()
		else:
			codex_open=false
			codex_page=0
		queue_redraw()
		get_viewport().set_input_as_handled()
	elif opened and codex_open and event.keycode in [KEY_LEFT, KEY_RIGHT, KEY_A, KEY_D]:
		var step_p := 1 if event.keycode in [KEY_RIGHT, KEY_D] else 3
		codex_page = (codex_page + step_p) % 4
		if codex_page == 1:
			_sync_default_jade()
		elif codex_page == 3:
			_sync_default_relic()
		queue_redraw()
		get_viewport().set_input_as_handled()
	elif opened and codex_open and codex_page == 1 and event.keycode in [KEY_UP, KEY_DOWN, KEY_W, KEY_S]:
		var step_j := 1 if event.keycode in [KEY_DOWN, KEY_S] else (Jades.CATALOG.size() - 1)
		selected_jade = (selected_jade + step_j) % Jades.CATALOG.size()
		queue_redraw()
		get_viewport().set_input_as_handled()
	elif opened and codex_open and codex_page == 1 and event.keycode in [KEY_ENTER, KEY_KP_ENTER, KEY_SPACE, KEY_F]:
		_toggle_selected_jade(selected_jade)
		get_viewport().set_input_as_handled()
	elif opened and codex_open and codex_page == 2 and event.keycode in [KEY_UP, KEY_DOWN, KEY_W, KEY_S]:
		var step_s := 1 if event.keycode in [KEY_DOWN, KEY_S] else (Economy.ITEMS.size() - 1)
		selected_shop = (selected_shop + step_s) % Economy.ITEMS.size()
		queue_redraw()
		get_viewport().set_input_as_handled()
	elif opened and codex_open and codex_page == 2 and event.keycode in [KEY_ENTER, KEY_KP_ENTER, KEY_SPACE, KEY_F]:
		_buy_selected_shop(selected_shop)
		get_viewport().set_input_as_handled()
	elif opened and event.keycode==KEY_H:
		HitFeel.cycle_comfort_mode()
		queue_redraw()
		get_viewport().set_input_as_handled()
	elif opened and not detailed and not codex_open and event.keycode in [KEY_LEFT, KEY_RIGHT, KEY_A, KEY_D]:
		var all_ids := Rooms.CHAPTER.keys()
		var cur_r: String = selected_room if not selected_room.is_empty() else String(game.id)
		var cur_i := maxi(0, all_ids.find(cur_r))
		var step_r := 1 if event.keycode in [KEY_RIGHT, KEY_D] else -1
		selected_room = String(all_ids[posmod(cur_i + step_r, all_ids.size())])
		if game.sound:
			game.sound.cue("ui_tick")
		queue_redraw()
		get_viewport().set_input_as_handled()
	elif opened and not detailed and not codex_open and event.keycode in [KEY_ENTER, KEY_KP_ENTER]:
		var target_k: String = selected_room if not selected_room.is_empty() else String(game.id)
		if target_k != game.id:
			toggle()
			game.jump_to_room(target_k)
			get_viewport().set_input_as_handled()
	elif opened and not detailed and not codex_open and not game.testing and event.keycode==KEY_G:
		toggle()
		game.toggle_review_tour()
		get_viewport().set_input_as_handled()
	elif opened and not detailed and not game.testing and event.keycode==KEY_U:
		game.unlock_demo_skills()
		queue_redraw()
		get_viewport().set_input_as_handled()
	elif opened and not detailed and not game.testing and event.keycode==KEY_P:
		toggle()
		game.toggle_review_practice()
		get_viewport().set_input_as_handled()
	elif opened and game.fast_available():
		for key in Rooms.FAST:
			if event.keycode==KEY_0+Rooms.CHECKPOINTS[key] and key!=game.id and game.tell("fire"+key):
				toggle()
				game._travel(key,"warp")
				get_viewport().set_input_as_handled()
				return

func label(s: String,x: float,y: float,sz: int=11,col:=WHITE,w: float=0) -> void:
	if w>0:
		while sz>8 and font.get_string_size(s,HORIZONTAL_ALIGNMENT_LEFT,-1,sz).x>w: sz-=1
		draw_string(font,Vector2(x-w*0.5,y),s,HORIZONTAL_ALIGNMENT_CENTER,w,sz,col)
	else:
		draw_string(font,Vector2(x,y),s,HORIZONTAL_ALIGNMENT_LEFT,-1,sz,col)

var display:=SystemFont.new()
var room_key:=""
var elapsed:=0.0
var close_time:=0.0
const BRASS=Color("d7ac68")
const PALE=Color("f7e6bb")
const DARK=Color("18131ceb")

func _diamond(x:float,y:float,r:float,c:Color):
	draw_colored_polygon(PackedVector2Array([Vector2(x,y-r),Vector2(x+r,y),Vector2(x,y+r),Vector2(x-r,y)]),c)

func _lettering(s:String,x:float,y:float,size:int,c:Color,face:Font,center:=true):
	var pos=Vector2(x,y)
	if center: pos.x-=roundf(face.get_string_size(s,HORIZONTAL_ALIGNMENT_LEFT,-1,size).x*0.5)
	draw_string_outline(face,pos,s,HORIZONTAL_ALIGNMENT_LEFT,-1,size,4,Color(0.046,0.027,0.073,c.a*0.71))
	draw_string(face,pos,s,HORIZONTAL_ALIGNMENT_LEFT,-1,size,c)

func _status(a:YiPlayer):
	# 1. Slim Crimson Vitality Bar + Amber Internal Damage (Nine Sols × Blasphemous minimalist cluster)
	var x := 31.0
	var y := 15.0
	var w := 88.0 + (a.max_hp - 100.0) * 0.48
	var fill := w * clampf(a.hp / maxf(a.max_hp, 1.0), 0.0, 1.0)
	draw_rect(Rect2(x - 2.0, y - 3.5, w + 4.0, 7.0), DARK)
	draw_rect(Rect2(x - 1.0, y - 2.5, w + 2.0, 5.0), Color("3c1820"))
	draw_rect(Rect2(x, y - 2.0, w * clampf((a.hp + a.internal_damage) / maxf(a.max_hp, 1.0), 0.0, 1.0), 4.0), Color("c98d48"))
	draw_rect(Rect2(x, y - 2.0, fill, 4.0), Color("b82a34"))
	draw_rect(Rect2(x, y - 2.0, fill, 1.2), Color("fa6c4e"))
	draw_rect(Rect2(x - 1.5, y - 3.0, w + 3.0, 6.0), Color(BRASS, 0.78), false, 0.8)
	_diamond(x + w + 2.5, y, 3.2, DARK)
	_diamond(x + w + 2.5, y, 1.9, BRASS)

	# 2. Segmented Linh lực (Qi) Talisman Charges (4 discrete jade charges, 5 when upgraded to 125!)
	var qy := 24.0
	var seg_count := maxi(4, int(ceil(float(a.max_qi) / 25.0)))
	var seg_w := 19.5 if seg_count <= 4 else 17.0
	var seg_gap := 2.5
	var ult_ready := a.can_ultimate and a.qi >= 100
	for si in seg_count:
		var sx := x + float(si) * (seg_w + seg_gap)
		var seg_min := si * 25
		var ratio := clampf(float(a.qi - seg_min) / 25.0, 0.0, 1.0)
		var full := ratio >= 0.999
		draw_rect(Rect2(sx - 0.8, qy - 2.3, seg_w + 1.6, 5.2), Color("0d131fd8"))
		if full:
			var c_fill := Color("ffe090") if (ult_ready and si < 4) else Color("5eece4")
			var c_top := Color("fff8dc") if (ult_ready and si < 4) else Color("d4fffa")
			draw_rect(Rect2(sx, qy - 1.5, seg_w, 3.6), c_fill)
			draw_rect(Rect2(sx, qy - 1.5, seg_w, 1.1), c_top)
			draw_rect(Rect2(sx - 0.5, qy - 2.0, seg_w + 1.0, 4.6), GOLD if (ult_ready and si < 4) else Color("8cfaf2"), false, 0.75)
		else:
			draw_rect(Rect2(sx, qy - 1.5, seg_w, 3.6), Color("14202e"))
			if ratio > 0.02:
				draw_rect(Rect2(sx, qy - 1.5, seg_w * ratio, 3.6), Color("36858e"))
			draw_rect(Rect2(sx - 0.5, qy - 2.0, seg_w + 1.0, 4.6), Color(BRASS, 0.34), false, 0.65)

	# 3. Equipped Jade Pips only (Shop / Potions / Shards removed in Demo 75%)
	var item_y := 32.0
	var cur_x := x
	var eq_jades := Jades.equipped_list(game)
	if not eq_jades.is_empty():
		var cap_j := Jades.max_slots(game)
		for js in cap_j:
			var jx := cur_x + 3.0 + float(js) * 7.0
			var jy := item_y + 4.2
			var has_j := js < eq_jades.size()
			_diamond(jx, jy, 2.5, DARK)
			_diamond(jx, jy, 1.5, Color("56f2b4") if has_j else Color("34464e"))

	# 4. Compact Eclipse Medallion (left anchor, r = 11.5px)
	var mid := Vector2(18.5, 19.5)
	_diamond(mid.x, mid.y, 12.0, DARK)
	_diamond(mid.x, mid.y, 10.0, BRASS)
	_diamond(mid.x, mid.y, 8.5, Color("223642") if a.qi >= 33 else Color("4a1e26"))
	draw_circle(mid, 6.4, DARK)
	draw_arc(mid, 6.0, 0.0, TAU, 24, ICE if a.qi >= 33 else BRASS, 0.8, true)
	draw_circle(mid, 3.4, ICE if a.qi >= 33 else Color("f26244"))
	draw_circle(mid + Vector2(1.2, -1.2), 2.9, Color("161522"))

	# 5. Single-Line Contextual Tutorial Ribbon (replaces old 6-line box — 80% smaller footprint!)
	if "tutorial_active" in game and game.tutorial_active:
		var t_prompts := [
			"Chỉ dẫn 1/5  ·  Nhảy đôi trên không  [Space ×2]",
			"Chỉ dẫn 2/5  ·  Kiếm thuật 3 nhát  [J / Chuột Trái]",
			"Chỉ dẫn 3/5  ·  Đỡ đòn lóe vàng  [L / Chuột Phải]",
			"Chỉ dẫn 4/5  ·  Lướt né hoặc Pogo  [Shift / S+J]",
			"Chỉ dẫn 5/5  ·  Mở Bản đồ thế giới  [M]"
		]
		var steps_arr: Array = game.tutorial_steps
		var active_step := -1
		for ti in 5:
			if ti >= steps_arr.size() or not bool(steps_arr[ti]):
				active_step = ti
				break
		if active_step >= 0:
			var txt_t: String = t_prompts[active_step]
			var tw_t := font.get_string_size(txt_t, HORIZONTAL_ALIGNMENT_LEFT, -1, 8).x
			var ry_t := 46.0
			draw_polygon(
				PackedVector2Array([Vector2(14.0, ry_t), Vector2(36.0 + tw_t + 22.0, ry_t), Vector2(36.0 + tw_t + 22.0, ry_t + 15.0), Vector2(14.0, ry_t + 15.0)]),
				PackedColorArray([Color(0.05, 0.07, 0.12, 0.78), Color(0.05, 0.07, 0.12, 0.0), Color(0.05, 0.07, 0.12, 0.0), Color(0.05, 0.07, 0.12, 0.78)])
			)
			_diamond(21.0, ry_t + 7.5, 2.3, ICE)
			_lettering(txt_t, 28.0, ry_t + 10.5, 8, PALE, font, false)

func _split_banner_lines(s: String, sz: int, max_w: float) -> PackedStringArray:
	if font.get_string_size(s, HORIZONTAL_ALIGNMENT_LEFT, -1, sz).x <= max_w:
		return PackedStringArray([s])
	if s.contains("   •   "):
		var parts := s.split("   •   ", false, 1)
		if parts.size() == 2 and font.get_string_size(parts[0], HORIZONTAL_ALIGNMENT_LEFT, -1, sz).x <= max_w and font.get_string_size(parts[1], HORIZONTAL_ALIGNMENT_LEFT, -1, sz).x <= max_w:
			return PackedStringArray([parts[0].strip_edges(), parts[1].strip_edges()])
	var mid := int(s.length() / 2)
	var best := -1
	var best_dist := 999999
	for i in range(1, s.length() - 1):
		if s[i] == " ":
			var d := absi(i - mid)
			if d < best_dist:
				best_dist = d
				best = i
	if best > 0:
		return PackedStringArray([s.substr(0, best).strip_edges(), s.substr(best + 1).strip_edges()])
	return PackedStringArray([s])

func _prompt(s:String,important:bool=false):
	if s.is_empty():return
	var sz:=12 if important else 11
	while sz>10 and font.get_string_size(s,HORIZONTAL_ALIGNMENT_LEFT,-1,sz).x>544:sz-=1
	var lines := _split_banner_lines(s, sz, 544.0)
	if lines.size() > 1:
		while sz > 9 and (font.get_string_size(lines[0], HORIZONTAL_ALIGNMENT_LEFT, -1, sz).x > 548 or font.get_string_size(lines[1], HORIZONTAL_ALIGNMENT_LEFT, -1, sz).x > 548):
			sz -= 1
			lines = _split_banner_lines(s, sz, 548.0)
	var max_line_w := 0.0
	for ln in lines:
		max_line_w = maxf(max_line_w, font.get_string_size(ln, HORIZONTAL_ALIGNMENT_LEFT, -1, sz).x)
	var w := max_line_w * 0.5
	var two := lines.size() > 1
	var y := 323.0 if two else 326.0
	var hh := 19.5 if two else 13.0
	for i in 4:
		var span:=w+12+(i*9)
		draw_colored_polygon(PackedVector2Array([Vector2(320-span-4,y),Vector2(320-span+9,y-hh),Vector2(320+span-9,y-hh),Vector2(320+span+4,y),Vector2(320+span-9,y+hh),Vector2(320-span+9,y+hh)]),Color(0.045,0.038,0.063,0.38-i*0.04))
	for side in [-1,1]:
		var x:float=320+side*(w+14)
		_diamond(x,y,2.25,BRASS)
		draw_line(Vector2(x+side*3,y),Vector2(x+side*22,y),Color("efbb6588"),0.65)
	if two:
		_lettering(lines[0],320,y-3.0,sz,PALE if important else WHITE,font)
		_lettering(lines[1],320,y+11.5,sz,GOLD if (important and s.contains("   •   ")) else (PALE if important else WHITE),font)
	else:
		_lettering(s,320,330,sz,PALE if important else WHITE,font)

func _draw_world_interact_badge() -> void:
	if not game.has_method("active_interact_world_badge"):
		return
	var badge: Dictionary = game.active_interact_world_badge()
	if badge.is_empty():
		return
	var cam := get_viewport().get_camera_2d()
	if not cam:
		return
	var wpos: Vector2 = badge.pos
	var zf: float = cam.zoom.x
	var sp := (wpos - cam.get_screen_center_position()) * zf + Vector2(320.0, 180.0)
	sp.y += sin(ui_time * 4.4) * 1.4
	if sp.x < 18.0 or sp.x > 622.0 or sp.y < 36.0 or sp.y > 304.0:
		return
	var key_txt: String = String(badge.key)
	var lbl_txt: String = String(badge.label)
	var accent: Color = badge.accent
	var kw := maxf(13.0, font.get_string_size(key_txt, HORIZONTAL_ALIGNMENT_LEFT, -1, 8).x + 6.0)
	var lw := font.get_string_size(lbl_txt, HORIZONTAL_ALIGNMENT_LEFT, -1, 8).x
	var total_w := kw + lw + 10.0
	var x0 := clampf(roundf(sp.x - total_w * 0.5), 14.0, 626.0 - total_w)
	var y0 := clampf(roundf(sp.y - 16.0), 38.0, 292.0)
	var pill := Rect2(x0, y0, total_w, 15.0)
	draw_rect(pill, Color(0.05, 0.07, 0.12, 0.84))
	draw_rect(pill, Color(accent, 0.72), false, 0.8)
	var key_r := Rect2(x0 + 1.5, y0 + 1.5, kw - 1.0, 12.0)
	draw_rect(key_r, Color(accent.r * 0.24, accent.g * 0.24, accent.b * 0.28, 0.92))
	draw_rect(key_r, Color(accent, 0.85), false, 0.7)
	_lettering(key_txt, key_r.position.x + key_r.size.x * 0.5, y0 + 10.5, 8, WHITE, font, true)
	_lettering(lbl_txt, x0 + kw + 4.5, y0 + 10.5, 8, PALE, font, false)
	var tip_x := clampf(roundf(sp.x), x0 + 6.0, x0 + total_w - 6.0)
	draw_colored_polygon(PackedVector2Array([
		Vector2(tip_x - 3.0, y0 + 15.0), Vector2(tip_x + 3.0, y0 + 15.0), Vector2(tip_x, y0 + 18.5)
	]), Color(accent, 0.85))


func _draw_npc_dialog() -> bool:
	if game.npcs == null or game.npcs.active_dialog.is_empty():
		return false
	var dlg: Dictionary = game.npcs.active_dialog
	var box := Rect2(94.0, 260.0, 452.0, 78.0)
	draw_rect(box, Color(0.04, 0.05, 0.10, 0.90))
	draw_rect(box, Color(BRASS, 0.72), false, 1.0)
	_diamond(box.position.x, box.position.y, 2.2, GOLD)
	_diamond(box.end.x, box.position.y, 2.2, GOLD)
	_diamond(box.position.x, box.end.y, 2.2, GOLD)
	_diamond(box.end.x, box.end.y, 2.2, GOLD)
	# Left Portrait Frame (CSC13007 HW03 NPC Dialog UI)
	var p_rect := Rect2(box.position.x + 8.0, box.position.y + 8.0, 52.0, 62.0)
	draw_rect(p_rect, Color("0f1524"))
	draw_rect(p_rect, Color(BRASS, 0.55), false, 0.85)
	var ptex: Texture2D = dlg.get("tex", null)
	if ptex != null:
		var ts := ptex.get_size()
		var scale_p := minf(44.0 / maxf(ts.x, 1.0), 54.0 / maxf(ts.y, 1.0))
		var dw := ts.x * scale_p
		var dh := ts.y * scale_p
		draw_texture_rect(ptex, Rect2(p_rect.get_center() - Vector2(dw * 0.5, dh * 0.5), Vector2(dw, dh)), false)
	var speaker := String(dlg.get("name", ""))
	var tx := box.position.x + 70.0
	_lettering(speaker.to_upper(), tx, box.position.y + 20.0, 10, GOLD, display, false)
	var pg_txt := "%d / %d" % [int(dlg.get("idx", 1)), int(dlg.get("total", 1))]
	_lettering(pg_txt, box.end.x - 12.0 - font.get_string_size(pg_txt, HORIZONTAL_ALIGNMENT_LEFT, -1, 8).x, box.position.y + 19.0, 8, MUTED, font, false)
	draw_line(Vector2(tx, box.position.y + 25.0), Vector2(box.end.x - 12.0, box.position.y + 25.0), Color(BRASS, 0.30), 0.7)
	# Typewriter text reveal
	var full_txt := String(dlg.get("text", ""))
	var chars := mini(full_txt.length(), int(float(dlg.get("t", 0.0)) * 46.0) + 4)
	var shown := full_txt.substr(0, chars)
	var wlines := Cartography._wrap_text(font, shown, 9, box.size.x - 86.0)
	for li in mini(3, wlines.size()):
		_lettering(wlines[li], tx, box.position.y + 40.0 + float(li) * 13.0, 9, WHITE, font, false)
	var cont := "[F] Tiếp tục"
	_lettering(cont, box.end.x - 12.0 - font.get_string_size(cont, HORIZONTAL_ALIGNMENT_LEFT, -1, 7).x, box.end.y - 7.0, 7, ICE, font, false)
	return true


func _draw() -> void:
	if "main_menu" in game and game.main_menu != null and game.main_menu.blocks_world_input():
		return
	if not is_instance_valid(game.actor):return
	if opened:
		_chart()
		return
	var a:YiPlayer=game.actor
	var cfg:Dictionary=game.cfg
	if game.closing:
		_ending()
		return
	if not game.tour: _status(a)
	if minimap_visible:
		Cartography.draw_hud_minimap(self, game, ui_time, font, display, elapsed, mini_hot, MINI_ZOOMS[mini_zoom_idx])
	else:
		if elapsed < 3.4:
			var alpha := clampf((3.4 - elapsed) * 1.4, 0.0, 1.0)
			var s: String = Rooms.NAMES[game.id]
			var sw := display.get_string_size(s, HORIZONTAL_ALIGNMENT_LEFT, -1, 15).x
			_lettering(s, 620.0 - sw, 38.0, 15, Color(WHITE, alpha), display, false)
			draw_line(Vector2(maxf(480.0, 616.0 - sw), 43.0), Vector2(620.0, 43.0), Color(BRASS, alpha * 0.68), 0.75)
			_diamond(622.0, 43.0, 2.0, Color(BRASS, alpha))
	if game.practice:
		var members:Array=game.PRACTICE[game.group][2]
		var names:=PackedStringArray()
		for kind in members:
			if game.FIGHTER.TYPES.has(kind):names.append(game.FIGHTER.TYPES[kind][1])
			else:names.append({"minion":"Bộ binh","spearman":"Lính giáo","gunboy":"Xạ thủ"}[kind])
		_lettering("%02d / %02d    %s"%[game.group+1,game.PRACTICE.size(),"   ·   ".join(names)],320,309,14,PALE,display)
		_prompt("Page Up / Page Down   Đổi nhóm      B   Đấu lại      J   Chém      L   Đỡ")
		return
	if game.footwork:_lettering("PgUp / PgDn    Đổi phòng      B    Thử lại",320,24,11,PALE,font)
	if game.wave>=0:
		var has_battle_hint: bool = (game.battle != null and game.battle.hint != "")
		if has_battle_hint:
			_lettering(game.battle.hint,320,49,11,GOLD,font)
		if game.timer > 0.0 and not game.message.is_empty():
			# Boss-fight combat toast (Bình Linh Dược, Hộ Tâm Phù, Tụ khí, Pha Boss) never gets swallowed!
			var ty := 67.0 if has_battle_hint else 50.0
			var msg_sz := 10
			var mw := font.get_string_size(game.message, HORIZONTAL_ALIGNMENT_LEFT, -1, msg_sz).x
			while msg_sz > 8 and mw > 420.0:
				msg_sz -= 1
				mw = font.get_string_size(game.message, HORIZONTAL_ALIGNMENT_LEFT, -1, msg_sz).x
			var hpad := mw * 0.5 + 16.0
			draw_colored_polygon(PackedVector2Array([
				Vector2(320.0 - hpad - 6.0, ty - 4.0), Vector2(320.0 - hpad + 4.0, ty - 12.5),
				Vector2(320.0 + hpad - 4.0, ty - 12.5), Vector2(320.0 + hpad + 6.0, ty - 4.0),
				Vector2(320.0 + hpad - 4.0, ty + 4.5), Vector2(320.0 - hpad + 4.0, ty + 4.5)
			]), Color(0.05, 0.04, 0.08, 0.78))
			_lettering(game.message, 320.0, ty, msg_sz, PALE, font)
		var live:=0.0
		var internal_live:=0.0
		var total:=0.0
		var any_stunned:=false
		for e in game.squad:
			if is_instance_valid(e):
				if e.visible:
					live+=e.hp
					if "internal_dmg" in e:
						internal_live+=float(e.internal_dmg)
					if "ai_state" in e and int(e.ai_state) == 5:
						any_stunned=true
				total+=e.max_hp
		var boss_ratio := clampf(live / maxf(total, 1.0), 0.0, 1.0)
		var boss_int := clampf(internal_live / maxf(total, 1.0), 0.0, boss_ratio)
		if any_stunned:
			var sp_a := 0.75 + 0.25 * sin(ui_time * 12.0)
			_lettering("❖  VỠ THẾ  —  CHÉM KẾT LIỄU!  ❖", 320.0, 304.0, 9, Color(1.0, 0.86, 0.52, sp_a), font)
		_lettering("%s    %d / %d"%[game.squad[0].title if game.squad.size()==1 and game.squad[0] is EnemyBase and "title" in game.squad[0] else cfg.arena,game.wave+1,game.roster.size()],320,319,15,PALE,display)
		draw_rect(Rect2(182,327,276,8),DARK)
		draw_rect(Rect2(182,327,276,8),BRASS,false,1)
		draw_rect(Rect2(184,329,272.0 * boss_ratio,4),Color("ce4541"))
		if boss_int > 0.01:
			var ix_b := 184.0 + 272.0 * (boss_ratio - boss_int)
			draw_rect(Rect2(ix_b, 329.0, 272.0 * boss_int, 4.0), Color("f0a63a"))
		for x in [181,459]:_diamond(x,331,4,BRASS)
		_draw_world_interact_badge()
		return
	_draw_world_interact_badge()
	var active:String="" if game.trial else game.prompt()
	if game.trial:
		_lettering("PgUp / PgDn    Đổi cảnh      B    Thử lại",320,24,11,PALE,font)
	if game.trail:
		if game.trail.recent_hint!="" and (active=="" or game.trail.bell_at()>=0 or game.trail.valve_near()):
			active=game.trail.recent_hint
		elif game.trial:
			active=game.Trails.REWARD[game.id] if game.trail.done else game.Trails.GOAL[game.id]
	if active=="" and game.id=="3C" and not game.tour and not game.tell("clear3C") and a.position.x<Rooms.arena_bounds("3C").x:
		active="Giữ R   Tụ Linh lực hồi máu trước khi vào sân" if a.hp<0.65*a.max_hp and a.qi>=33 else "Cận vệ hoàng gia — những đồng đội cũ   •   Đỡ liên tiếp khi lóe vàng"
	if _draw_npc_dialog():
		return
	if game.timer>0: _prompt(game.message,true)
	elif active=="" and a.hp<0.36*a.max_hp and a.qi>=33 and a.is_on_floor() and not game.tour:_prompt("Giữ R   Tụ Linh lực (33) để hồi máu",true)
	elif active!="": _prompt(active,true)
	elif game.tour:
		if elapsed<3.6: _prompt("Page Up  /  Page Down     Đổi phòng")
	elif elapsed<5.0 or (game.id=="1A" and elapsed<12.0) or (cfg.has("hazard") and elapsed<7.5):
		var hint:=""
		for tip in cfg.get("tips",[]):
			if a.position.x>=tip[0]:hint=tip[1]
		if game.id=="1B" and game.tell("clear1C") and a.position.x<1280:hint="E   Đâm Phá Ấn mở cổng phong ấn hoặc tường nứt"
		if game.id=="3B" and game.tell("trail3B"):hint=""
		if game.id=="2B" and game.tell("clear2D") and absf(a.position.x-1408)<260:hint="Nhảy + Shift (Lướt Tàn Ảnh) qua Rào Nghi Lễ lên Mái cao"
		_prompt(hint)

func _chart() -> void:
	if codex_open:
		Cartography.draw_codex_panel(self, game, ui_time, font, display, hovered_btn, BTN_CODEX, BTN_TAB, BTN_CLOSE, BTN_COMFORT, codex_page, selected_relic, hovered_relic, BTN_PAGE_MARTIAL, BTN_PAGE_JOURNAL, BTN_PAGE_JADES, selected_jade, hovered_jade, jade_notice, BTN_PAGE_SHOP, selected_shop, hovered_shop, shop_notice)
		return
	if detailed:
		Cartography.draw_detail_blueprint(self, game, ui_time, font, display, hovered_btn, hovered_exit, BTN_TAB, BTN_CLOSE, exit_rects, BTN_CODEX)
		return
	Cartography.draw_world_atlas(self, game, ui_time, font, display, hovered_room, hovered_btn, BTN_TAB, BTN_CLOSE, BTN_TOUR, BTN_SKILLS, BTN_PRACTICE, BTN_CODEX, selected_room, BTN_WARP)

func _ending():
	var revealed := smoothstep(0.0, 0.8, close_time)
	draw_rect(Rect2(0, 0, 640, 360), Color(0.05, 0.08, 0.14, 0.74 * revealed))
	draw_rect(Rect2(0, 0, 640, 45.0 * revealed), Color("0c0e19"))
	draw_rect(Rect2(0, 360.0 - 45.0 * revealed, 640, 45.0 * revealed), Color("0c0e19"))
	if close_time < 0.25:
		return
	for i in 28:
		var t := fposmod(close_time * 0.09 + float(i) * 0.17, 1.0)
		var pt := Vector2(55.0 + fposmod(131.0 * float(i) + 10.0 * sin(t * 5.0 + float(i)), 530.0), 290.0 - 235.0 * t)
		draw_circle(pt, 0.7 + float(i % 2) * 0.35, Color(ICE if i % 2 == 0 else GOLD, 0.58 * sin(PI * t)))
	for i in Rooms.SECRETS.size():
		var x := 320.0 + (float(i) - 0.5) * 52.0
		var earned: bool = game.tell("gift" + Rooms.SECRETS[i])
		draw_arc(Vector2(x, 100), 14, 0, TAU, 26, Color(ICE, 0.55) if earned else Color("695661"), 1.0, true)
		_diamond(x, 100, 10.5, BRASS if earned else Color("625157"))
		_diamond(x, 100, 8.0, DARK)
		if earned:
			draw_texture_rect(TRUTH_SEAL_TEX, Rect2(Vector2(roundf(x - 6.0), 91.0), Vector2(12.0, 18.0)), false, Color("b8fff8"))
	_lettering("ĐỀN CỔ    /    CHÍNH ĐIỆN    ·    BẢN DEMO 75%", 320, 30, 11, ICE, font)
	_lettering("Hết Bản Demo", 320, 158, 30, WHITE, display)
	_lettering("Bạn đã hạ Chủ Đền Biến Chất. Chương III — Kinh Thành Đổ Nát đang hoàn thiện ở bản 100%.", 320, 188, 11, GOLD, font)
	var rooms := 0
	for room in Rooms.CHAPTER:
		if game.tell("seen" + room): rooms += 1
	_lettering("%d / 11 phòng    ·    %d / 2 Ấn Ký    ·    %d lần đỡ chuẩn trong lượt này" % [rooms, game.marks(), game.perfect_guards], 320, 224, 11, PALE, font)
	_lettering("A / D    Tiếp tục khám phá           M    Xem bản đồ", 320, 342, 12, PALE, font)
