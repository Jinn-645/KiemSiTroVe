extends Node2D
## Đốm Lửa Xanh — Silent Soul-Lamp Companion (inspired by Ender Lilies & Ori).
## Splits off from the 1A Blue Brazier, shields the swordsman from life-force drain,
## nudges gently toward main objectives, glows warm gold near hidden secrets/cracked walls,
## circles newly unlockable doors, absorbs cyan life-force motes on Deflect/Kill,
## and speaks at most 4 ultra-short lines in the entire game.

const Rooms = preload("res://scripts/journey/rooms.gd")
const WISP_SHEET := preload("res://assets/sprites/wisp/soul_wisp_sheet.png")
const CELL_W := 24
const CELL_H := 28
const SHEET_COLS := 8

static var _cached_frames: SpriteFrames = null

const CYAN_CORE := Color("f0fffe")
const CYAN_MID := Color("76ece4")
const CYAN_RIM := Color("24687d")
const GOLD_CORE := Color("fff8dc")
const GOLD_MID := Color("ffcf6e")
const GOLD_RIM := Color("945322")

var game
var stage
var actor: YiPlayer
var pos := Vector2.ZERO
var vel := Vector2.ZERO
var time := 0.0
var idle_time := 0.0
var secret_mix := 0.0
var secret_anchor := Vector2.ZERO
var backtrack_anchor := Vector2.ZERO
var wayfind_anchor := Vector2.ZERO
var absorb_flash := 0.0
var rescue_t := 0.0

var aura: ColorRect
var cyan_sprite: AnimatedSprite2D
var gold_sprite: AnimatedSprite2D
var _gliding := false
var _facing_left := false
var _ember_accum := 0.0
var embers: Array[Dictionary] = []
var motes: Array[Dictionary] = []

# Minimalist speech (ONLY the 4 approved GDD lines!) + compact first-time action tag
var speech_text := ""
var speech_timer := 0.0
var micro_hint := ""
var micro_timer := 0.0
var warned_incomplete := false
var font := SystemFont.new()

static func _get_wisp_frames() -> SpriteFrames:
	if _cached_frames != null:
		return _cached_frames
	var sf := SpriteFrames.new()
	if sf.has_animation("default"):
		sf.remove_animation("default")
	var rows := [
		["Idle_Cyan", 0, 10.5],
		["Glide_Cyan", 1, 13.5],
		["Idle_Gold", 2, 10.5],
		["Glide_Gold", 3, 13.5],
	]
	for spec in rows:
		var anim_name: String = spec[0]
		var row_idx: int = spec[1]
		var fps: float = spec[2]
		sf.add_animation(anim_name)
		sf.set_animation_loop(anim_name, true)
		sf.set_animation_speed(anim_name, fps)
		for col in SHEET_COLS:
			var cell := AtlasTexture.new()
			cell.atlas = WISP_SHEET
			cell.region = Rect2(col * CELL_W, row_idx * CELL_H, CELL_W, CELL_H)
			cell.filter_clip = true
			sf.add_frame(anim_name, cell)
	_cached_frames = sf
	return sf


func build(world) -> void:
	game = world
	stage = world.stage
	actor = world.actor
	z_index = 12
	font.font_names = PackedStringArray(["Segoe UI", "Arial", "DejaVu Sans"])
	font.font_weight = 600

	# In 1A road entrance, Lò Lửa Xanh stands at x=148; Wisp perches inside it until the swordsman steps close, then visibly splits off!
	if game.id == "1A":
		var fy := float(Rooms.floor_y("1A", 148.0))
		if stage.room_scene == null or stage.room_scene.get_node_or_null("Landmarks/BlueBrazier_148") == null:
			var brazier: Sprite2D = stage.paint("fire", 148.0, fy, 32.0, -6)
			brazier.modulate = Color("bfeff4")
		stage.dressing.glow(148.0, fy - 28.0, 56.0, Color("58ede6b4"), -4)
		stage.dressing.sparks(Vector2(148.0, fy - 26.0), Vector2(6, 4), Color("84fff3"), Vector2(2, -16), 2.4, 12, 1)
		if not game.wisp_memory.has("born") and actor.position.x < 134.0 and not game.tour:
			pos = Vector2(148.0, fy - 30.0)
		else:
			game.wisp_memory["born"] = true
			pos = Vector2(148.0, fy - 30.0) if (not game.tour and actor.position.x < 210.0) else (actor.position + Vector2(-actor.facing * 16.0, -28.0))
	else:
		pos = actor.position + Vector2(-actor.facing * 16.0, -28.0)

	_facing_left = actor.facing < 0
	var sf := _get_wisp_frames()
	cyan_sprite = AnimatedSprite2D.new()
	cyan_sprite.name = "SoulFlameCyan"
	cyan_sprite.sprite_frames = sf
	cyan_sprite.material = stage.art
	cyan_sprite.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	cyan_sprite.offset = Vector2(0.0, -2.0)
	cyan_sprite.position = Vector2(roundf(pos.x), roundf(pos.y))
	cyan_sprite.flip_h = _facing_left
	add_child(cyan_sprite)
	cyan_sprite.play("Idle_Cyan")

	gold_sprite = AnimatedSprite2D.new()
	gold_sprite.name = "SoulFlameGold"
	gold_sprite.sprite_frames = sf
	gold_sprite.material = stage.art
	gold_sprite.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	gold_sprite.offset = Vector2(0.0, -2.0)
	gold_sprite.position = Vector2(roundf(pos.x), roundf(pos.y))
	gold_sprite.flip_h = _facing_left
	gold_sprite.visible = false
	add_child(gold_sprite)
	gold_sprite.play("Idle_Gold")

	aura = stage.dressing.glow(pos.x, pos.y, 38.0, Color("66efe688"), 5)
	if not Events.parry_triggered.is_connected(_on_parry):
		Events.parry_triggered.connect(_on_parry)
	if not Events.enemy_killed.is_connected(_on_enemy_killed):
		Events.enemy_killed.connect(_on_enemy_killed)


func _exit_tree() -> void:
	if Events.parry_triggered.is_connected(_on_parry):
		Events.parry_triggered.disconnect(_on_parry)
	if Events.enemy_killed.is_connected(_on_enemy_killed):
		Events.enemy_killed.disconnect(_on_enemy_killed)


func say_wisp(line: String, duration: float = 3.0) -> void:
	speech_text = line
	speech_timer = duration


func on_seal_collected(total_marks: int) -> void:
	match total_marks:
		1: say_wisp("Còn hai.", 3.4)
		2: say_wisp("Còn một.", 3.4)
		3: say_wisp("Đủ rồi.", 3.6)


func _on_parry(at: Vector2, accurate: bool, unbounded: bool) -> void:
	if not is_inside_tree():
		return
	var count := 4 if (accurate or unbounded) else 2
	_spawn_life_motes(at, count, true)
	if game and not game.wisp_memory.has("tut_parry_done"):
		game.wisp_memory["tut_parry_done"] = true


func _on_enemy_killed(_enemy_id: String, at: Vector2) -> void:
	if not is_inside_tree():
		return
	_spawn_life_motes(at + Vector2(0, -14), 5, false)


func _spawn_life_motes(from_pos: Vector2, count: int, fast: bool) -> void:
	for i in count:
		var spread := Vector2(cos(i * 2.1 + time) * 18.0, -16.0 - (i % 3) * 10.0)
		motes.append({
			"start": from_pos,
			"ctrl": (from_pos + pos) * 0.5 + spread,
			"t": 0.0,
			"speed": (2.5 if fast else 1.85) + float(i % 3) * 0.22,
			"size": 2.2 if fast else 2.6
		})


func _find_secret_target() -> Vector2:
	var hero := actor.position
	var best := Vector2.ZERO
	var best_d := 168.0
	if game.secret:
		for bw in game.secret.breaks:
			if not bw.broken:
				var c: Vector2 = bw.rect.get_center()
				var d := hero.distance_to(c)
				if d < best_d:
					best_d = d
					best = c
		for sc in game.secret.caches:
			if not sc.taken:
				var c2: Vector2 = sc.pos - Vector2(0, 14)
				var d2 := hero.distance_to(c2)
				if d2 < best_d:
					best_d = d2
					best = c2
	if game.jades and game.jades.has_uncollected():
		var jp: Vector2 = game.jades.shrine_pos() - Vector2(0, 18)
		var dj := hero.distance_to(jp)
		if dj < best_d:
			best_d = dj
			best = jp
	# Sense uncollected Truth Seals (1E, 2F, 3D) or unbroken 1B->1E cracked wall entrance
	if game.id in Rooms.SECRETS and game.can_pick():
		var gp := Vector2(float(game.cfg.gift[0]), float(game.cfg.gift[1]) - 16.0)
		var dg := hero.distance_to(gp)
		if dg < best_d:
			best_d = dg
			best = gp
	for p in game.cfg.get("ports", []):
		if p[3] == "crack" and not game.unlocked(p):
			var pp := Vector2(float(p[0]), float(p[1]) - 18.0)
			var dp := hero.distance_to(pp)
			if dp < best_d:
				best_d = dp
				best = pp
	return best


func _find_backtrack_gate() -> Vector2:
	var hero := actor.position
	for p in game.cfg.get("ports", []):
		if game.unlocked(p):
			continue
		var can_open_now := false
		if p[3] in ["seal", "crack"] and game.tell("clear1C"):
			can_open_now = true
		elif p[3] in ["veil", "sky"] and game.tell("clear2D"):
			can_open_now = true
		elif p[3] == "floor" and game.can_break():
			can_open_now = true
		elif p[3] == "bell" and game.tell("gift2C"):
			can_open_now = true
		if can_open_now:
			var gp := Vector2(float(p[0]), float(p[1]) - 24.0)
			if hero.distance_to(gp) < 210.0:
				return gp
	return Vector2.ZERO


func _find_wayfind_target() -> Vector2:
	# Point toward the next meaningful objective in the room when entering or pausing
	if game.ground and game.ground.BRIDGES.has(game.id) and not game.ground.opened:
		var sw: Array = game.ground._switches()
		if not sw.is_empty():
			return sw[0] + Vector2(0, -20)
	if game.trail and not game.trail.done:
		if game.id == "3B":
			return Vector2(1112, 204)
		elif game.id == "2C":
			return Vector2(840, 260)
	if game.can_pick():
		return Vector2(float(game.cfg.gift[0]), float(game.cfg.gift[1]) - 20.0)
	# Default: nudge toward the primary forward progression port
	var best_p := Vector2.ZERO
	var best_x := -1.0
	for p in game.cfg.get("ports", []):
		if p[3] in ["return", "lift", "back"]:
			continue
		if float(p[0]) > best_x:
			best_x = float(p[0])
			best_p = Vector2(float(p[0]), float(p[1]) - 24.0)
	return best_p


func _update_contextual_teaching() -> void:
	if game.testing or game.tour or game.practice:
		micro_hint = ""
		return
	# "Chưa đủ." warning once before the Final Boss if player lacks all 3 Truth Seals
	if not warned_incomplete and game.marks() < 3:
		if (game.id == "3C" and game.tell("clear3C") and actor.position.x > 1620.0) or (game.id == "3E" and not game.tell("clear3E") and game.wave < 0 and actor.position.x > 460.0 and actor.position.x < 635.0):
			warned_incomplete = true
			say_wisp("Chưa đủ.", 3.6)

	# Compact diegetic first-time control prompts beside the Wisp following exact GDD 8.5 teaching sequence!
	if speech_timer > 0.0 or actor.state == YiPlayer.State.DEAD:
		micro_hint = ""
		return
	var desired := ""
	if game.id == "1A":
		if actor.hp < actor.max_hp * 0.82 and actor.qi >= 33 and not game.wisp_memory.has("tut_heal_done"):
			if actor.state == YiPlayer.State.HEAL:
				game.wisp_memory["tut_heal_done"] = true
			else:
				desired = "[Giữ R] Hồi máu"
		elif actor.position.x < 240.0 and not game.wisp_memory.has("tut_run_done"):
			if absf(actor.velocity.x) > 45.0 and actor.position.x > 165.0:
				game.wisp_memory["tut_run_done"] = true
			else:
				desired = "[A / D] Di chuyển"
		elif actor.position.x < 540.0 and not game.wisp_memory.has("tut_jump_done"):
			if not actor.is_on_floor() and actor.velocity.y < -60.0:
				game.wisp_memory["tut_jump_done"] = true
			else:
				desired = "[Space] Nhảy đôi"
		elif actor.position.x >= 560.0 and actor.position.x < 830.0 and not game.wisp_memory.has("tut_slash_done"):
			if actor.state == YiPlayer.State.ATTACK:
				game.wisp_memory["tut_slash_done"] = true
			else:
				desired = "[J / W+J] Chém & Chém lên"
		elif actor.position.x >= 830.0 and actor.position.x < 1200.0 and not game.wisp_memory.has("tut_parry_done"):
			desired = "[L] Đỡ đòn vàng"
		elif actor.position.x >= 1340.0 and actor.position.x < 1660.0 and not game.wisp_memory.has("tut_pogo_1a_done"):
			if game.bounced > 0.0:
				game.wisp_memory["tut_pogo_1a_done"] = true
			else:
				desired = "[S + J] Chém xuống bật nảy"
		elif actor.position.x >= 1680.0 and actor.position.x < 1960.0 and not game.wisp_memory.has("tut_dash_done"):
			if actor.state == YiPlayer.State.DASH:
				game.wisp_memory["tut_dash_done"] = true
			else:
				desired = "[Shift] Lướt né"
	elif game.id == "1B":
		# GDD 8.5: 1B dạy Kiếm Khí (Q), thấy cổng phong ấn & tường nứt trước khi có kỹ năng
		if actor.position.x > 340.0 and actor.qi >= 25 and not game.wisp_memory.has("tut_wave_done"):
			if actor.state == YiPlayer.State.BOW:
				game.wisp_memory["tut_wave_done"] = true
			else:
				desired = "[Q] Kiếm Khí"
	elif game.id == "1C":
		# GDD 8.5: 1C dạy Phản Đòn Đỏ khi gặp Đao Phủ
		if game.wave == 1 and not game.wisp_memory.has("tut_crimson_done"):
			if actor.state in [YiPlayer.State.PARRY_COUNTER_PREP, YiPlayer.State.PARRY_COUNTER_ATK]:
				game.wisp_memory["tut_crimson_done"] = true
			else:
				desired = "[Giữ L] Phản đòn đỏ"
	elif game.id == "2A":
		# GDD 8.5: 2A dùng Phá Ấn phá khiên của Xác Sống Khiên
		if actor.can_seal_break and actor.position.x > 740.0 and actor.position.x < 1140.0 and not game.wisp_memory.has("tut_seal_shield_done"):
			if actor.state == YiPlayer.State.SEAL_BREAK:
				game.wisp_memory["tut_seal_shield_done"] = true
			else:
				desired = "[E] Phá Ấn vỡ khiên"
	elif game.id == "2B" and actor.position.x > 470.0 and actor.position.x < 680.0 and not game.wisp_memory.has("tut_pogo_done"):
		if game.bounced > 0.0:
			game.wisp_memory["tut_pogo_done"] = true
		else:
			desired = "[S + J] Bật đèn"
	elif game.id == "3C":
		# GDD 8.5: 3C Cận Vệ đánh combo 3 nhát, kiểm tra Đỡ đòn liên tiếp
		if game.wave >= 0 and not game.wisp_memory.has("tut_combo_parry_done"):
			if game.deflections >= 3:
				game.wisp_memory["tut_combo_parry_done"] = true
			else:
				desired = "[L · L · L] Đỡ liên tiếp"
	micro_hint = desired


func tick(dt: float) -> void:
	if not is_instance_valid(actor):
		return
	time += dt
	absorb_flash = maxf(0.0, absorb_flash - dt * 2.8)
	speech_timer = maxf(0.0, speech_timer - dt)

	if actor.is_on_floor() and absf(actor.velocity.x) < 8.0 and actor.state == YiPlayer.State.NORMAL and game.wave < 0:
		idle_time += dt
	else:
		idle_time = 0.0

	_update_contextual_teaching()

	# Determine target hover point (in 1A, perch inside Lò Lửa Xanh until swordsman steps close, then visibly split off!)
	var shoulder := actor.position + Vector2(-actor.facing * 17.0, -29.0)
	var bob := Vector2(cos(time * 2.3) * 2.6, sin(time * 3.4) * 3.2)
	var goal := shoulder + bob
	if game.id == "1A" and not game.wisp_memory.has("born"):
		var brazier_flame := Vector2(148.0, float(Rooms.floor_y("1A", 148.0)) - 30.0)
		if actor.position.x < 134.0:
			goal = brazier_flame + Vector2(cos(time * 3.8) * 1.4, sin(time * 5.2) * 1.8)
		else:
			game.wisp_memory["born"] = true
			absorb_flash = 1.0
			_spawn_life_motes(brazier_flame, 4, true)

	# During Death (GDD Mục 3: "Khi người chơi gục, Đốm Lửa Xanh đưa họ về Đèn Trấn Hồn gần nhất") or Heal channel:
	if actor.state == YiPlayer.State.DEAD:
		rescue_t += dt
		absorb_flash = 1.0
		secret_mix = move_toward(secret_mix, 0.0, dt * 5.0)
		var chest := actor.position + Vector2(0.0, -14.0)
		var ang_d := time * 12.5
		var rad_d := maxf(3.0, 16.0 - rescue_t * 11.0)
		var lift_d := maxf(0.0, rescue_t - 0.55) * 32.0
		goal = chest + Vector2(cos(ang_d) * rad_d, sin(ang_d) * rad_d * 0.45 - lift_d)
	elif game.id == "1A" and not game.wisp_memory.has("born"):
		rescue_t = 0.0
	elif actor.state == YiPlayer.State.HEAL:
		rescue_t = 0.0
		var ang := time * 9.5
		goal = actor.position + Vector2(cos(ang) * 15.0, -18.0 + sin(ang) * 6.0)
		absorb_flash = maxf(absorb_flash, 0.55)
	else:
		rescue_t = 0.0
		secret_anchor = _find_secret_target()
		backtrack_anchor = _find_backtrack_gate()
		var target_secret := 1.0 if secret_anchor != Vector2.ZERO else 0.0
		secret_mix = move_toward(secret_mix, target_secret, dt * 2.6)

		if secret_anchor != Vector2.ZERO:
			var to_sec := secret_anchor - shoulder
			var pull := to_sec.normalized() * minf(44.0, to_sec.length() * 0.42)
			var orbit := Vector2(cos(time * 4.6), sin(time * 4.6)) * 5.5
			goal = shoulder + pull + orbit
		elif backtrack_anchor != Vector2.ZERO:
			var ang_b := time * 5.2
			var center_b := shoulder.lerp(backtrack_anchor, 0.52)
			goal = center_b + Vector2(cos(ang_b) * 11.0, sin(ang_b * 2.0) * 5.5)
		elif (game.room_elapsed < 2.4 or idle_time > 3.0) and game.wave < 0:
			wayfind_anchor = _find_wayfind_target()
			if wayfind_anchor != Vector2.ZERO and shoulder.distance_to(wayfind_anchor) > 48.0:
				var dir_w := (wayfind_anchor - shoulder).normalized()
				var nudge := 34.0 * (0.68 + 0.32 * sin(time * 3.0))
				goal = shoulder + dir_w * nudge + Vector2(0, sin(time * 3.8) * 2.2)
				# Hover slightly above head height so the guiding flame never obscures Dark Samurai's face/hair!
				goal.y = minf(goal.y, actor.position.y - 33.0)

	# Smooth spring-damper follow (never teleports harshly unless room-warped)
	if pos.distance_to(goal) > 260.0:
		pos = goal
		vel = Vector2.ZERO
	else:
		var stiffness := 24.0 if actor.state == YiPlayer.State.DEAD else (18.0 if actor.state == YiPlayer.State.HEAL else 11.5)
		var force := (goal - pos) * stiffness - vel * 6.2
		vel += force * dt
		pos += vel * dt

	# Sync pixel-art Hitodama AnimatedSprite2D states: burn upright as a true vertical flame whenever standing, floating, or pointing; bend into Glide comet ONLY during fast run/leap/dash!
	var speed := vel.length()
	var hero_fast := is_instance_valid(actor) and (actor.state in [YiPlayer.State.DASH, YiPlayer.State.TALISMAN_DASH] or actor.velocity.length() > 105.0)
	var want_glide := (hero_fast and speed > 82.0) if not _gliding else (hero_fast and speed > 56.0)
	if want_glide:
		if vel.x < -7.0:
			_facing_left = true
		elif vel.x > 7.0:
			_facing_left = false
	else:
		if absf(vel.x) > 16.0:
			_facing_left = vel.x < 0.0
		elif is_instance_valid(actor):
			_facing_left = actor.facing < 0

	var snapped_pos := Vector2(roundf(pos.x), roundf(pos.y))
	var resolved_dawn: bool = (game != null and game.tell("truth") and (game.closing or game.tell("gift3E")))
	if is_instance_valid(cyan_sprite) and is_instance_valid(gold_sprite):
		if want_glide != _gliding:
			var cur_f := cyan_sprite.frame
			var cur_p := cyan_sprite.frame_progress
			_gliding = want_glide
			cyan_sprite.flip_h = _facing_left
			gold_sprite.flip_h = _facing_left
			cyan_sprite.play("Glide_Cyan" if _gliding else "Idle_Cyan")
			gold_sprite.play("Glide_Gold" if _gliding else "Idle_Gold")
			cyan_sprite.set_frame_and_progress(cur_f, cur_p)
			gold_sprite.set_frame_and_progress(cur_f, cur_p)
		else:
			cyan_sprite.flip_h = _facing_left
			gold_sprite.flip_h = _facing_left
			gold_sprite.set_frame_and_progress(cyan_sprite.frame, cyan_sprite.frame_progress)

		var pulse_s := 1.0 + absorb_flash * 0.16
		cyan_sprite.position = snapped_pos
		gold_sprite.position = snapped_pos
		cyan_sprite.scale = Vector2(pulse_s, pulse_s)
		gold_sprite.scale = Vector2(pulse_s, pulse_s)
		var boost := 1.0 + absorb_flash * 0.38
		cyan_sprite.visible = not resolved_dawn and secret_mix < 0.99
		gold_sprite.visible = not resolved_dawn and secret_mix > 0.01
		cyan_sprite.modulate = Color(boost, boost, boost, clampf(1.0 - secret_mix * 0.9, 0.0, 1.0))
		gold_sprite.modulate = Color(boost, boost, boost, clampf(secret_mix, 0.0, 1.0))

	# Spawn world-space drifting pixel-art spirit embers behind the living flame (local_coords = false feel!)
	if not resolved_dawn:
		var emit_rate := 0.045 if _gliding else 0.14
		_ember_accum += dt
		if _ember_accum >= emit_rate and embers.size() < 18:
			_ember_accum = 0.0
			var tail_off := Vector2((6.0 if _facing_left else -6.0) if _gliding else sin(time * 5.1) * 2.2, 1.0 if _gliding else -4.0)
			embers.append({
				"p": pos + tail_off,
				"v": Vector2(sin(time * 7.3) * 5.0 - vel.x * 0.08, -14.0 - float(embers.size() % 3) * 4.5),
				"age": 0.0,
				"life": 0.44 if _gliding else 0.56,
				"gold": secret_mix,
				"big": _gliding and (embers.size() % 3 == 0)
			})

	var e_idx := embers.size() - 1
	while e_idx >= 0:
		var em: Dictionary = embers[e_idx]
		em.age = float(em.age) + dt
		if float(em.age) >= float(em.life):
			embers.remove_at(e_idx)
		else:
			em.p = (em.p as Vector2) + (em.v as Vector2) * dt
		e_idx -= 1

	# Advance absorbed life-force motes curving into the Wisp
	var idx := motes.size() - 1
	while idx >= 0:
		var m: Dictionary = motes[idx]
		m.t = float(m.t) + dt * float(m.speed)
		if float(m.t) >= 1.0:
			absorb_flash = minf(1.0, absorb_flash + 0.35)
			motes.remove_at(idx)
		idx -= 1

	# Sync ambient shader glow
	if is_instance_valid(aura):
		aura.visible = not resolved_dawn
		var r := 36.0 + absorb_flash * 14.0 + secret_mix * 6.0
		aura.position = pos - Vector2(r, r)
		aura.size = Vector2(r * 2.0, r * 2.0)
		var g_col := Color("62efe68c").lerp(Color("ffcf68a8"), secret_mix)
		if absorb_flash > 0.01:
			g_col = g_col.lightened(absorb_flash * 0.35)
		aura.material.set_shader_parameter("lamp", g_col)

	queue_redraw()


func _draw() -> void:
	if game and game.tell("truth") and (game.closing or game.tell("gift3E")):
		return
	var c_core := CYAN_CORE.lerp(GOLD_CORE, secret_mix)
	var c_mid := CYAN_MID.lerp(GOLD_MID, secret_mix)

	# 1. Absorbed life-force motes flying from deflected/slain enemies into the Soul-Flame Wisp
	for m in motes:
		var t := clampf(float(m.t), 0.0, 1.0)
		var p0: Vector2 = m.start
		var p1: Vector2 = m.ctrl
		var p2: Vector2 = pos
		var q0 := p0.lerp(p1, t)
		var q1 := p1.lerp(p2, t)
		var mp := q0.lerp(q1, t)
		var prev_t := maxf(0.0, t - 0.12)
		var pq := p0.lerp(p1, prev_t).lerp(p1.lerp(p2, prev_t), prev_t)
		draw_line(pq, mp, Color(CYAN_MID, 0.54), 1.2)
		var sp_pt := Vector2(roundf(mp.x), roundf(mp.y))
		draw_rect(Rect2(sp_pt - Vector2.ONE, Vector2(3, 3)), Color(CYAN_MID, 0.42))
		draw_rect(Rect2(sp_pt, Vector2(1, 1)), CYAN_CORE)

	# 1b. Protective Soul-Lamp ward cocoon when carrying the fallen swordsman back to Đèn Trấn Hồn!
	if is_instance_valid(actor) and actor.state == YiPlayer.State.DEAD:
		var heart := actor.position + Vector2(0.0, -14.0)
		var ward_r := 15.0 + sin(time * 9.0) * 2.0
		draw_arc(heart, ward_r, 0.0, TAU, 28, Color(CYAN_MID, 0.58), 1.4)
		draw_circle(heart, ward_r * 0.72, Color(CYAN_MID, 0.15))
		for k in 4:
			var ak := time * 6.5 + float(k) * PI * 0.5
			var pk := heart + Vector2(cos(ak) * ward_r, sin(ak) * ward_r * 0.55)
			var rpk := Vector2(roundf(pk.x), roundf(pk.y))
			draw_rect(Rect2(rpk - Vector2.ONE, Vector2(3, 3)), Color(CYAN_MID, 0.48))
			draw_rect(Rect2(rpk, Vector2(1, 1)), CYAN_CORE)

	# 2. World-space drifting pixel-art spirit-ash embers (1x1 & 2x2 pixel-snapped sparks, ZERO vector diamond!)
	for em in embers:
		var frac := 1.0 - clampf(float(em.age) / maxf(float(em.life), 0.01), 0.0, 1.0)
		var ep: Vector2 = em.p
		var rep := Vector2(roundf(ep.x), roundf(ep.y))
		var e_mid := CYAN_MID.lerp(GOLD_MID, float(em.gold))
		var e_core := CYAN_CORE.lerp(GOLD_CORE, float(em.gold))
		if bool(em.big) and frac > 0.45:
			draw_rect(Rect2(rep, Vector2(2, 2)), Color(e_mid, 0.52 * frac))
			draw_rect(Rect2(rep, Vector2(1, 1)), Color(e_core, 0.78 * frac))
		else:
			draw_rect(Rect2(rep, Vector2(1, 1)), Color(e_mid.lerp(e_core, frac * 0.5), 0.72 * frac))

	# 3. Ultra-minimal spoken line (4 lines total in the entire game) or compact first-time key tag
	var txt := speech_text if speech_timer > 0.0 else micro_hint
	if txt != "":
		var alpha := clampf(speech_timer * 2.2, 0.0, 1.0) if speech_timer > 0.0 else 0.88
		var sz := 10 if speech_timer > 0.0 else 8
		var tw := font.get_string_size(txt, HORIZONTAL_ALIGNMENT_LEFT, -1, sz).x
		var tx := roundf(pos.x - tw * 0.5)
		var ty := roundf(pos.y - 16.0)
		var col := Color(c_core, alpha) if speech_timer > 0.0 else Color("efe6cf", alpha)
		draw_rect(Rect2(tx - 4.0, ty - sz, tw + 8.0, sz + 4.0), Color(0.05, 0.07, 0.12, 0.72 * alpha))
		draw_rect(Rect2(tx - 4.0, ty - sz, tw + 8.0, sz + 4.0), Color(c_mid, 0.42 * alpha), false, 0.8)
		draw_string_outline(font, Vector2(tx, ty), txt, HORIZONTAL_ALIGNMENT_LEFT, -1, sz, 3, Color(0.03, 0.04, 0.08, 0.85 * alpha))
		draw_string(font, Vector2(tx, ty), txt, HORIZONTAL_ALIGNMENT_LEFT, -1, sz, col)
