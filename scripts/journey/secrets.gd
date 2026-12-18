extends Node2D
## Metroidvania exploration layer: breakable cracked walls, wall-jump grip trim, and secret caches.
const FX := preload("res://scripts/journey/fx.gd")
var game
var stage
var actor: YiPlayer
var breaks: Array = []
var caches: Array = []
var wall_marks: Array = []
var hint: String = ""
var _struck := false
var _time := 0.0

static func bonuses(g) -> void:
	var a: YiPlayer = g.actor
	for flag in g.flags:
		if not str(flag).begins_with("cache_"):
			continue
		var kind: String = str(g.flags[flag])
		match kind:
			"blade": a.attack_power_bonus += 2.0
			"vital": a.max_hp += 10.0
			"quiver":
				a.wave_bonus += 5.0
				a.max_arrows += 1
			"flask":
				a.heal_bonus += 5.0
				a.max_pipes += 1
	a.pipes = a.max_pipes
	a.arrows = a.max_arrows

func build(world) -> void:
	game = world
	stage = world.stage
	actor = world.actor
	z_index = -2
	var cfg: Dictionary = game.cfg
	wall_marks = cfg.get("wall_marks", [])

	for b in cfg.get("breaks", []):
		var bx: float = b[0]
		var by: float = b[1]
		var bw: float = b[2]
		var bh: float = b[3]
		var flag_id: String = b[4]
		var style: String = b[5] if b.size() > 5 else "stone"
		# Build an enclosed architectural alcove canopy over the secret wall + cache behind it so it reads as a real sealed shrine/crypt niche!
		var alcove_w := 64.0
		for c in cfg.get("caches", []):
			if c[0] > bx and c[0] - bx < 120.0 and absf(c[1] - (by + bh)) < 12.0:
				alcove_w = maxf(alcove_w, (c[0] - bx) + 20.0)
		for d in cfg.get("decks", []):
			if absf(d[1] - (by + bh)) < 4.0 and bx >= d[0] and bx < d[0] + d[2]:
				alcove_w = minf(alcove_w, float(d[0] + d[2]) - bx)
				break
		# Architectural stone/timber recessed niche behind secret wall (1:1 fortified oak guard-loft for wood — ZERO miniature brick cottage overhang!, dark stone niche for crypts!)
		if style == "wood":
			var loft_w := 76.0
			var loft_cx := bx + alcove_w - loft_w * 0.5
			var shed: Sprite2D = stage.paint("timber_guard_loft", loft_cx, by + bh + 1.0, loft_w, -13)
			shed.modulate = Color("f4e2d8")
			stage.dressing.glow(loft_cx + 15.0, by + 22.0, 22.0, Color("ff9e4866"), -12)
		else:
			var back_stone: Sprite2D = stage.paint("brick", bx + alcove_w * 0.5 + 3.0, by + bh, alcove_w - 6.0, -12)
			back_stone.scale.y = (bh + 2.0) / back_stone.region_rect.size.y
			back_stone.modulate = [Color("1f1b24dc"), Color("18202edc"), Color("241620dc")][stage.chapter]
			var far_wall: Sprite2D = stage.paint("pillar", bx + alcove_w - 4.0, by + bh, 18, -11)
			far_wall.scale.y = (bh + 6.0) / far_wall.region_rect.size.y
			far_wall.modulate = Color("4a5366")
		# Solid top canopy lintel preventing players from hopping over the sealed wall instead of slashing it!
		stage.solid(bx - 2.0, by - 14.0, Vector2(alcove_w + 6.0, 14.0))
		if style != "wood":
			var roof: Sprite2D = stage.paint("ledge", bx + alcove_w * 0.5, by + 2.0, alcove_w + 10.0, -4)
			roof.scale.y = 16.0 / roof.region_rect.size.y
			roof.modulate = [Color("846b60"), Color("6c7e94"), Color("7f5b6d")][stage.chapter]

		var broken: bool = game.tell(flag_id) or game.tour
		if broken:
			continue
		var body: StaticBody2D = stage.solid(bx, by, Vector2(bw, bh))
		var art := Node2D.new()
		stage.add_child(art)
		if style == "wood":
			var barr: Sprite2D = stage.paint("timber_barricade", bx + bw * 0.5, by + bh, 28.0, -4, false, art)
			barr.scale.y = bh / barr.region_rect.size.y
			barr.modulate = Color("f2dfd2")
		else:
			# Authentic pixel-art cracked masonry block (replaces vector yellow draw_polyline!)
			var sp: Sprite2D = stage.paint("cracked_wall", bx + bw * 0.5, by + bh, bw + 6.0, -4, false, art)
			sp.scale.y = bh / sp.region_rect.size.y
			sp.modulate = [Color("bca696"), Color("9ab0c4"), Color("b28b9c")][stage.chapter]
		var shimmer: ColorRect = stage.dressing.glow(bx + bw * 0.5, by + bh * 0.5, maxf(bw, bh) * 0.42, Color("ffbe6238"), -3, art)
		stage.dressing.sparks(Vector2(bx + bw * 0.5, by + bh * 0.5), Vector2(bw * 0.35, bh * 0.32), Color("ffd89678"), Vector2(0, 10), 2.0, 5, -2)
		breaks.append({"rect": Rect2(bx, by, bw, bh), "flag": flag_id, "body": body, "art": art, "shimmer": shimmer, "broken": false})

	for c in cfg.get("caches", []):
		var cx: float = c[0]
		var cy: float = c[1]
		var flag_id: String = c[2]
		var kind: String = c[3]
		var label: String = c[4]
		var taken: bool = game.tell(flag_id)
		var sprite_name := "whetstone_shard" if kind == "blade" else ("sun" if kind == "vital" else "charm_chest")
		var span_w := 26.0 if sprite_name != "charm_chest" else 27.0
		var base_y := cy - 3.0 if sprite_name != "charm_chest" else cy + 1.0
		var icon: Sprite2D = stage.paint(sprite_name, cx, base_y, span_w, -2)
		var glow_col := Color("7ef2ecad") if sprite_name == "whetstone_shard" else (Color("ffe084b5") if sprite_name == "sun" else Color("7cf2e8a8"))
		var aura: ColorRect = stage.dressing.glow(cx, cy - 16, 40, glow_col, -3)
		var dust: CPUParticles2D = stage.dressing.sparks(Vector2(cx, cy - 14), Vector2(11, 5), Color("ffdf8e"), Vector2(1, -15), 1.4, 8, -2)
		if taken:
			icon.hide()
			aura.hide()
			dust.emitting = false
		caches.append({"pos": Vector2(cx, cy), "flag": flag_id, "kind": kind, "label": label, "icon": icon, "aura": aura, "dust": dust, "taken": taken})
	queue_redraw()

func _near_cache() -> Dictionary:
	for c in caches:
		if c.taken:
			continue
		var p: Vector2 = c.pos
		if absf(actor.position.x - p.x) < 42.0 and absf(actor.position.y - p.y) < 34.0:
			return c
	return {}

func _collect(c: Dictionary) -> void:
	if c.taken:
		return
	c.taken = true
	c.icon.hide()
	c.aura.hide()
	c.dust.emitting = false
	game.flags[c.flag] = c.kind
	match c.kind:
		"blade":
			actor.attack_power_bonus += 2.0
		"vital":
			actor.max_hp += 10.0
			actor.hp = minf(actor.max_hp, actor.hp + 25.0)
		"quiver":
			actor.wave_bonus += 5.0
			actor.qi = actor.max_qi
			actor.max_arrows += 1
			actor.arrows = actor.max_arrows
		"flask":
			actor.heal_bonus += 5.0
			actor.qi = actor.max_qi
			actor.max_pipes += 1
			actor.pipes = actor.max_pipes
		"spirit":
			actor.hp = actor.max_hp
			actor.internal_damage = 0.0
			actor.qi = actor.max_qi
			actor.arrows = actor.max_arrows
	FX.play(stage, "collect-burst", c.pos - Vector2(0, 16), 0.78, 0.72)
	actor._emit_stats()
	game.sound.cue("reward")
	game.say(c.label, 3.2)
	game.save()
	queue_redraw()

func interact() -> bool:
	var c := _near_cache()
	if not c.is_empty():
		_collect(c)
		return true
	return false

func tick(dt: float) -> void:
	_time += dt
	hint = ""
	var near := _near_cache()
	if not near.is_empty():
		hint = "F   " + near.label
	for c in caches:
		if not c.taken and c.icon.visible and c.kind in ["blade", "vital"]:
			c.icon.position.y = (c.pos.y - 3.0) + sin(_time * 2.8 + c.pos.x * 0.05) * 2.0

	var is_seal_thrust: bool = actor.state == YiPlayer.State.SEAL_BREAK and actor._attack_hit_done
	var cutting: bool = (actor.state == YiPlayer.State.ATTACK or actor.state == YiPlayer.State.CHARGE_ATTACK or actor.state == YiPlayer.State.SEAL_BREAK) and actor._attack_hit_done
	if not cutting:
		_struck = false
	elif not _struck:
		_struck = true
		var extra_reach := 64.0 if is_seal_thrust else 48.0
		for b in breaks:
			if b.broken:
				continue
			var r: Rect2 = b.rect
			var center := r.get_center()
			var dx := center.x - actor.position.x
			var vert_ok := actor.position.y >= r.position.y - 8.0 and actor.position.y - 26.0 <= r.end.y + 8.0
			if absf(dx) < r.size.x * 0.5 + extra_reach and dx * actor.facing >= -8.0 and vert_ok:
				b.broken = true
				b.body.collision_layer = 0
				b.art.hide()
				game.flags[b.flag] = true
				FX.play(stage, "hit-spark", center, 0.42, 0.95)
				game.sound.cue("hoist")
				game.say("Đã phá vách nứt — mở lối bí mật!", 2.2)
				game.save()
				queue_redraw()
				break
	# Subtle proximity cue only when standing right next to a cracked wall
	if hint == "":
		for b in breaks:
			if b.broken:
				continue
			var r: Rect2 = b.rect
			if absf(actor.position.x - r.get_center().x) < r.size.x * 0.5 + 42.0 and actor.position.y >= r.position.y - 4.0 and actor.position.y <= r.end.y + 12.0:
				hint = "E / J   Phá vách nứt" if actor.can_seal_break else "J   Chém vỡ vách nứt"
				break

func _draw() -> void:
	# Cracked walls use authentic cracked_wall.png pixel art & wall-jump grips are painted onto TrimDeco TileMapLayer!
	pass
