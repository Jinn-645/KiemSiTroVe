extends Node2D
## Friendly World NPCs & Environmental Storytelling Memorials (GDD v2 Section 6 & 8):
## - 1B (Sân làng): Lính Gác sống sót (npc_blacksmith_guard.png) — short lore line + tempers Ancient Whetstones (Đá Mài Cổ)!
## - 2A (Sân trước): Sư Thầy Mù (npc_blind_monk.png) — explains the Blue Soul Lamp & the 3 hidden Seals.
## - 3A (Cổng thành): Học Giả ẩn náu (npc_royal_scholar.png) — reveals the King hasn't left the throne in 3 years.
## - 3B (Khu thành đổ): Di hài Đội trưởng Cận vệ — fallen Royal Guard Captain beside the Thiên Giáng Trọng Kích relic.

const TEX_GUARD := preload("res://assets/sprites/npcs/npc_blacksmith_guard.png")
const TEX_MONK := preload("res://assets/sprites/npcs/npc_blind_monk.png")
const TEX_SCHOLAR := preload("res://assets/sprites/npcs/npc_royal_scholar.png")
const Catalog = preload("res://scripts/journey/catalog.gd")
const FX = preload("res://scripts/journey/fx.gd")
const Rooms = preload("res://scripts/journey/rooms.gd")

const WHETSTONE_FLAGS := ["cache_1A", "cache_1E", "cache_2F"]
const NPC_SCALE := 1.18

var game
var stage
var actor: YiPlayer
var id := ""
var npc_sprite: Sprite2D
var npc_pos := Vector2.ZERO
var npc_name := ""
var npc_lines: Array[String] = []
var npc_portrait: Texture2D
var active_dialog: Dictionary = {} # CSC13007 HW03 — Portrait NPC Dialogue Box state
var marker_glow: ColorRect
var time := 0.0

static func bonuses(g) -> void:
	var forged_n := int(g.flags.get("forged_stones", 0))
	if forged_n > 0 and is_instance_valid(g.actor):
		g.actor.attack_power_bonus += float(forged_n) * 2.0

static func count_whetstones(g) -> int:
	var n := 0
	for k in WHETSTONE_FLAGS:
		if g.tell(k):
			n += 1
	return n

func build(world) -> void:
	game = world
	stage = world.stage
	actor = world.actor
	id = world.id
	z_index = -3

	var marker_xy: Array = world.cfg.get("npc_pos", [])
	match id:
		"1B":
			var p1b := Vector2(float(marker_xy[0]), float(marker_xy[1])) if marker_xy.size() >= 2 else Vector2(204.0, float(Rooms.floor_y("1B", 204.0)))
			_spawn_npc(TEX_GUARD, p1b, "Lính Gác", [
				"Lính Gác: \"Cổng đóng từ hôm đó. Người ta bảo làng có dịch.\"",
				"Lính Gác: \"Có dịch thật thì đâu cần trói tay người bệnh.\""
			], Color("ffae584c"), false)
		"2A":
			var p2a := Vector2(float(marker_xy[0]), float(marker_xy[1])) if marker_xy.size() >= 2 else Vector2(288.0, float(Rooms.floor_y("2A", 288.0)))
			_spawn_npc(TEX_MONK, p2a, "Sư Thầy Mù", [
				"Sư Thầy Mù: \"Lạ thật. Ai đi qua cổng này cũng lạnh dần đi. Riêng ngươi vẫn ấm… Có thứ gì đang đi theo ngươi, phải không?\"",
				"Sư Thầy Mù: \"Hồi trước chuông chỉ đánh để tiễn người chết. Giờ đêm nào cũng đánh.\"",
				"Sư Thầy Mù: \"Chủ Trì từng ghé đây, để lại thứ gì đó ở những nơi kín nhất. Hãy hạ Chủ Đền tại Chính điện để mở lối.\""
			], Color("68ede64c"), false)


func _spawn_npc(tex: Texture2D, feet: Vector2, title: String, lines: Array[String], glow_col: Color, flip_default: bool) -> void:
	npc_pos = feet
	npc_name = title
	npc_lines = lines
	npc_portrait = tex
	# Ground contact shadow ellipse so NPC stands firmly on stone tiles
	var sh := Polygon2D.new()
	sh.position = feet
	sh.color = Color("0d0918c4")
	sh.z_index = -3
	var pts := PackedVector2Array()
	for i in 14:
		pts.append(Vector2(11.0, 2.0) * Vector2.from_angle(float(i) * TAU / 14.0))
	sh.polygon = pts
	add_child(sh)

	npc_sprite = Sprite2D.new()
	npc_sprite.texture = tex
	npc_sprite.material = stage.art
	npc_sprite.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	var h := float(tex.get_height())
	npc_sprite.position = feet
	npc_sprite.offset = Vector2(0.0, -h * 0.5)
	npc_sprite.scale = Vector2(NPC_SCALE, NPC_SCALE)
	npc_sprite.flip_h = flip_default
	npc_sprite.z_index = -2
	add_child(npc_sprite)
	marker_glow = stage.dressing.glow(feet.x, feet.y - 22.0, 32.0, glow_col, -6)


func _spawn_fallen_captain(feet: Vector2) -> void:
	# Fallen Royal Guard Captain (former comrade of the protagonist) resting beside the 3B Heavy Slam relic!
	var sheet: Dictionary = Catalog.MOBS[14] # Đội trưởng cận vệ
	var death_tex: Texture2D = sheet["DEATH"]
	var side := death_tex.get_height()
	var count := maxi(1, floori(death_tex.get_width() / float(side)))
	var fallen := Sprite2D.new()
	fallen.texture = death_tex
	fallen.region_enabled = true
	fallen.region_rect = Rect2((count - 1) * side, 0, side, side)
	fallen.material = stage.art
	fallen.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	fallen.position = feet
	fallen.offset = Vector2(0, -(48.0 - 15.0))
	fallen.modulate = Color("b69aa8")
	fallen.z_index = -4
	add_child(fallen)
	var banner: Sprite2D = stage.paint("banner", feet.x - 14.0, feet.y + 2.0, 38.0, -5)
	banner.modulate = Color("8c5666")
	stage.dressing.glow(feet.x + 12.0, feet.y - 14.0, 34.0, Color("7cece468"), -5)


func near_npc() -> bool:
	if npc_sprite == null or not is_instance_valid(actor):
		return false
	return absf(actor.position.x - npc_pos.x) < 38.0 and absf(actor.position.y - npc_pos.y) < 30.0


func prompt() -> String:
	if not near_npc():
		return ""
	if id == "1B":
		var avail := count_whetstones(game) - int(game.flags.get("forged_stones", 0))
		if avail > 0:
			return "F   Trò chuyện & Rèn Đá Mài Cổ (+%d Sức chém)" % [avail * 2]
		return "F   Trò chuyện với Lính Gác"
	return "F   Trò chuyện với " + npc_name


func interact() -> bool:
	if not near_npc():
		return false
	if id == "1B":
		var total := count_whetstones(game)
		var forged := int(game.flags.get("forged_stones", 0))
		if total > forged:
			var diff := total - forged
			game.flags["forged_stones"] = total
			actor.attack_power_bonus += float(diff) * 2.0
			if actor.has_method("_emit_stats"):
				actor._emit_stats()
			FX.play(stage, "parry", npc_pos + Vector2(0, -16), 0.55, 0.72)
			game.sound.cue("steel")
			game.say("Lính Gác rèn lại kiếm bằng Đá Mài Cổ   •   Sức chém +%d" % [diff * 2], 4.2)
			game.save()
			return true
	var talk_key := "npc_talk_" + id
	var step := int(game.flags.get(talk_key, 0))
	var idx := step % npc_lines.size()
	var line := npc_lines[idx]
	game.flags[talk_key] = step + 1
	var body_txt := line
	var prefix := npc_name + ": "
	if body_txt.begins_with(prefix):
		body_txt = body_txt.substr(prefix.length())
	active_dialog = {
		"name": npc_name,
		"tex": npc_portrait,
		"text": body_txt,
		"idx": idx + 1,
		"total": npc_lines.size(),
		"t": 0.0,
		"ttl": 6.5
	}
	if game.sound:
		game.sound.cue("ui_tick")
	game.say(line, 5.2)
	game.save()
	return true


func close_dialog() -> void:
	active_dialog.clear()


func tick(dt: float) -> void:
	time += dt
	if not active_dialog.is_empty():
		active_dialog["t"] = float(active_dialog.get("t", 0.0)) + dt
		active_dialog["ttl"] = float(active_dialog.get("ttl", 0.0)) - dt
		if not near_npc() or float(active_dialog.get("ttl", 0.0)) <= 0.0:
			active_dialog.clear()
	if npc_sprite != null and is_instance_valid(actor):
		# Subtle breathing idle scale & turn gently toward the swordsman when close
		var breathe := NPC_SCALE * (1.0 + 0.018 * sin(time * 2.4))
		npc_sprite.scale = Vector2(NPC_SCALE, breathe)
		if absf(actor.position.x - npc_pos.x) < 110.0 and absf(actor.position.x - npc_pos.x) > 4.0:
			# Guard & Scholar face right by default in PNG; Monk faces left by default in PNG
			var hero_left := actor.position.x < npc_pos.x
			if id == "2A":
				npc_sprite.flip_h = not hero_left
			else:
				npc_sprite.flip_h = hero_left
