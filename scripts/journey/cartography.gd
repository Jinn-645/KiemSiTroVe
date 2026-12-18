extends RefCounted
## Gothic Metroidvania Cartography Renderer:
## 1) Live Double-Bezel HUD Minimap (top-right corner, real-time room geometry & landmarks)
## 2) Interconnected 16-Room World Atlas (proportional elevation silhouettes, mini terrain cross-sections, stepped corridors)
## 3) Detailed Local Room Blueprint (Tab view with hatched solids, secret cracked walls, wall-jump faces & clickable exits)
const Rooms = preload("res://scripts/journey/rooms.gd")
const Jades = preload("res://scripts/journey/jades.gd")
const Shortcuts = preload("res://scripts/journey/shortcuts.gd")
const Economy = preload("res://scripts/journey/economy.gd")
const TRUTH_SEAL_TEX := preload("res://assets/props/truth_seal.png")
const WHETSTONE_TEX := preload("res://assets/props/whetstone_shard.png")
const JADE_TEX := preload("res://assets/props/jade_talisman.png")
const SHARD_TEX := preload("res://assets/props/soul_shard_coin.png")
const WISP_SHEET := preload("res://assets/sprites/wisp/soul_wisp_sheet.png")

const GOLD := Color("ffda8c")
const BRASS := Color("c89d58")
const BRASS_DIM := Color("6e5536")
const ICE := Color("7cece4")
const JADE_GREEN := Color("56f2b4")
const WHITE := Color("fff4dc")
const PALE := Color("efe0bc")
const MUTED := Color("9eb0b9")
const DARK := Color("0d101aeb")
const PANEL := Color("121726f2")
const CRIMSON := Color("e66376")
const TONES := [Color("f0b46e"), Color("74d8dc"), Color("e87284")]

const MINI_RECT := Rect2(486, 10, 144, 56)
const MINI_INNER := Rect2(490, 14, 136, 48)
const MINI_ZOOM_OUT_RECT := Rect2(514, 91, 18, 12)
const MINI_ZOOM_IN_RECT := Rect2(584, 91, 18, 12)

# Proportional architectural silhouettes positioned by true world geography (West->East) & elevation (Sky->Underground).
const ATLAS_RECTS := {
	# Chapter 1: Làng ven thành (West Sunset Foothills, x: 22..214)
	"1D": Rect2(94, 72, 56, 32),
	"1A": Rect2(22, 128, 62, 32),
	"1B": Rect2(92, 122, 62, 34),
	"1C": Rect2(162, 134, 52, 34),
	"1E": Rect2(58, 194, 68, 30),
	# Chapter 2: Đền cổ (Center Moonlit Waterfall Cliff & Spires, x: 228..412)
	"2A": Rect2(228, 102, 46, 102),
	"2E": Rect2(284, 60, 58, 28),
	"2F": Rect2(354, 56, 58, 34),
	"2B": Rect2(284, 104, 60, 32),
	"2D": Rect2(354, 110, 58, 50),
	"2C": Rect2(286, 194, 68, 30)
}

# Stepped 90-degree architectural corridors (Demo 75% — Ch1 & Ch2)
const CORRIDORS := [
	["1A", "1B", "", [Vector2(84, 143), Vector2(92, 143)], Vector2(88, 143)],
	["1B", "1D", "seal", [Vector2(122, 122), Vector2(122, 104)], Vector2(122, 113)],
	["1B", "1E", "crack", [Vector2(108, 156), Vector2(108, 194)], Vector2(108, 175)],
	["1D", "1E", "latch", [Vector2(94, 88), Vector2(88, 88), Vector2(88, 194)], Vector2(88, 174)],
	["1B", "1C", "", [Vector2(154, 146), Vector2(162, 146)], Vector2(158, 146)],
	["1C", "2A", "seal", [Vector2(214, 151), Vector2(228, 151)], Vector2(221, 151)],
	["2A", "2B", "", [Vector2(274, 118), Vector2(284, 118)], Vector2(279, 118)],
	["2A", "2C", "", [Vector2(274, 200), Vector2(286, 200)], Vector2(280, 200)],
	["2B", "2E", "sky", [Vector2(313, 104), Vector2(313, 88)], Vector2(313, 96)],
	["2E", "2F", "latch", [Vector2(342, 74), Vector2(354, 74)], Vector2(348, 74)],
	["2F", "2D", "bell", [Vector2(383, 90), Vector2(383, 110)], Vector2(383, 100)],
	["2B", "2D", "", [Vector2(344, 122), Vector2(354, 122)], Vector2(349, 122)],
	["2C", "2D", "", [Vector2(354, 208), Vector2(383, 208), Vector2(383, 160)], Vector2(372, 208)]
]

const ROOM_SUBTITLES := {
	"1A": "Đường đồi đa tầng · Lò Lửa Xanh · Cổng tắt đông · Ngọc Phản Chấn",
	"1B": "Đèn trấn hồn 1 · Lính Gác (Rèn Đá Mài) · Gác lò rèn · Ngọc Hồi Huyết",
	"1C": "Đèn trấn hồn 2 · Ranh giới làng–đền cổ · Boss Đao Phủ (Nhận Phá Ấn)",
	"1D": "Nhà gỗ 3 tầng · Kho tập kết xe chở người · Nâng cấp +20 Máu",
	"1E": "Hầm ẩm 2 tầng dưới làng · Bẫy bàn đạp tên · Ấn Ký Sự Thật 1 & Đá Mài",
	"2A": "Đèn trấn hồn 3 · Sư Thầy Mù · Tháp thác trăng & hành lang cánh đông",
	"2B": "Mái đền cổ đa tầng · Vực tinh thể đỏ · Con lắc & Đèn bật nhảy",
	"2C": "Hầm mộ đa tầng · Ba chuông đồng · Hồi Âm Kiếm Khí & Ngọc Tĩnh Tâm",
	"2D": "Đèn trấn hồn 4 · Chính điện & gác hậu cung · Chủ Đền & Ngọc Tàn Ảnh",
	"2E": "Đỉnh mái cao & tháp vọng đông · Nhìn về Kinh thành đỏ · +25 Linh lực",
	"2F": "Tháp chuông trung tâm & hành lang gác chuông · Ấn Ký Sự Thật 2 & Đá Mài",
	"3A": "Đèn trấn hồn 5 · Học Giả · Tượng Quỷ & gác cổng · Ngọc Xuyên Vân",
	"3B": "Phố thành sụp 3 tầng · Bánh tời trấn hỏa · Trọng Kích (Đội trưởng)",
	"3C": "Sân trong & hành lang cận vệ · Đấu trường (Tuyệt Kỹ I) & Ngọc Trấn Quốc",
	"3D": "Hầm dẫn sinh khí đa tầng · Cổng nghiền · Ấn Ký Sự Thật 3 & Đá Mài",
	"3E": "Đèn trấn hồn 6 · Cửa kính hoa hồng, Lõi giam Vua & hành lang hậu điện"
}

static func _diamond(cv: CanvasItem, x: float, y: float, r: float, c: Color) -> void:
	cv.draw_colored_polygon(PackedVector2Array([
		Vector2(x, y - r), Vector2(x + r, y), Vector2(x, y + r), Vector2(x - r, y)
	]), c)

static func _bezel(cv: CanvasItem, rect: Rect2, fill: Color, border: Color = BRASS, rivets: bool = true) -> void:
	# High-craft Gothic Double-Bezel: outer obsidian rim + brass hairline + inner core bevel.
	cv.draw_rect(rect.grow(2.0), Color("070910d8"))
	cv.draw_rect(rect, fill)
	cv.draw_rect(rect, border, false, 1.1)
	var inner := rect.grow(-2.5)
	cv.draw_rect(inner, Color(border.r, border.g, border.b, 0.28), false, 0.75)
	if rivets:
		for pt in [rect.position, Vector2(rect.end.x, rect.position.y), rect.end, Vector2(rect.position.x, rect.end.y)]:
			_diamond(cv, pt.x, pt.y, 2.5, Color("090b14"))
			_diamond(cv, pt.x, pt.y, 1.4, border)

static func draw_pill(cv: Control, rect: Rect2, txt: String, active: bool, hot: bool, font: Font) -> void:
	var bg := Color("1e1a16ec") if active else (Color("1a2130e8") if hot else Color("0f1421c8"))
	var bd := GOLD if (hot or active) else Color(BRASS_DIM, 0.65)
	cv.draw_rect(rect, bg)
	cv.draw_rect(rect, bd, false, 0.95 if (hot or active) else 0.75)
	if active or hot:
		cv.draw_line(Vector2(rect.position.x + 3.0, rect.end.y - 1.2), Vector2(rect.end.x - 3.0, rect.end.y - 1.2), GOLD, 1.4)
	var sz := 9
	while sz > 7 and font.get_string_size(txt, HORIZONTAL_ALIGNMENT_LEFT, -1, sz).x > rect.size.x - 10:
		sz -= 1
	var col := GOLD if active else (WHITE if hot else PALE)
	cv.draw_string(font, Vector2(rect.position.x + 4, rect.position.y + rect.size.y * 0.5 + sz * 0.36), txt, HORIZONTAL_ALIGNMENT_CENTER, rect.size.x - 8, sz, col)

static func _compass_rose(cv: CanvasItem, center: Vector2, radius: float, col: Color) -> void:
	cv.draw_arc(center, radius, 0.0, TAU, 32, Color(col, 0.18), 0.8, true)
	cv.draw_arc(center, radius * 0.62, 0.0, TAU, 24, Color(col, 0.12), 0.7, true)
	for i in 8:
		var ang: float = i * PI * 0.25
		var len_r: float = radius * (1.18 if i % 2 == 0 else 0.78)
		var tip := center + Vector2.from_angle(ang) * len_r
		cv.draw_line(center, tip, Color(col, 0.22 if i % 2 == 0 else 0.12), 1.0 if i % 2 == 0 else 0.7)
	_diamond(cv, center.x, center.y, 3.0, Color(col, 0.28))

static func _draw_room_silhouette(cv: CanvasItem, rect: Rect2, room_id: String, tone: Color, visited: bool, hovered: bool) -> void:
	var cfg: Dictionary = Rooms.CHAPTER[room_id]
	var w: float = float(cfg.w)
	var top_y: float = float(cfg.get("top", 0))
	var bot_y: float = float(Rooms.bottom_y(room_id))
	# Reserve top header band (room code + pips) and bottom 11px label band so terrain contours NEVER strike through Vietnamese room titles!
	var top_pad := 11.0 if room_id != "2A" else 22.0
	var bot_pad := 11.5 if room_id != "2A" else 6.0
	var inner := Rect2(Vector2(rect.position.x + 3.0, rect.position.y + top_pad), Vector2(maxf(8.0, rect.size.x - 6.0), maxf(7.0, rect.size.y - top_pad - bot_pad)))
	var sx: float = inner.size.x / maxf(w, 1.0)
	var sy: float = inner.size.y / maxf(bot_y - top_y, 1.0)
	var alpha: float = 0.50 if (visited or hovered) else 0.28
	# Miniature sculpted ground contour silhouette inside the room card.
	var poly := PackedVector2Array()
	var top_line := PackedVector2Array()
	var samples := 14
	for i in samples + 1:
		var wx: float = w * (float(i) / float(samples))
		var fy: float = float(Rooms.floor_y(room_id, clampf(wx, 0.0, w - 1.0)))
		var pt := Vector2(inner.position.x + wx * sx, inner.position.y + (fy - top_y) * sy)
		top_line.append(pt)
		poly.append(pt)
	poly.append(Vector2(inner.end.x, inner.end.y))
	poly.append(Vector2(inner.position.x, inner.end.y))
	if poly.size() >= 3:
		cv.draw_colored_polygon(poly, Color(tone.r * 0.28, tone.g * 0.28, tone.b * 0.34, alpha * 0.72))
	if top_line.size() >= 2:
		cv.draw_polyline(top_line, Color(tone, alpha * 0.85), 1.0)
	# Miniature solid architecture blocks (2-story floor, vaults, chimney piers).
	for b in cfg.get("solids", []):
		var br := Rect2(
			inner.position.x + float(b[0]) * sx,
			inner.position.y + (float(b[1]) - top_y) * sy,
			maxf(1.5, float(b[2]) * sx),
			maxf(1.5, float(b[3]) * sy)
		).intersection(inner)
		if br.has_area():
			cv.draw_rect(br, Color(tone.r * 0.45, tone.g * 0.45, tone.b * 0.52, alpha * 0.75))
	# Miniature water / magma pools.
	for pool in cfg.get("pools", []):
		if pool[0] in cfg.get("dry", []):
			continue
		var py: float = inner.position.y + (306.0 - top_y) * sy
		var pr := Rect2(inner.position.x + float(pool[0]) * sx, py, maxf(2.0, (float(pool[1]) - float(pool[0])) * sx), maxf(2.0, inner.end.y - py)).intersection(inner)
		if pr.has_area():
			cv.draw_rect(pr, Color("d94e5a88") if cfg.has("hazard") else Color("3da8b880"))

static func draw_hud_minimap(cv: Control, game, time: float, font: Font, display: Font, elapsed: float, mini_hot: bool, mini_zoom: float = 1.0) -> void:
	if not is_instance_valid(game.actor) or game.closing:
		return
	var cfg: Dictionary = game.cfg
	var id: String = game.id
	var chapter: int = clampi(int(id.left(1)) - 1, 0, 2)
	var tone: Color = TONES[chapter]

	# Dramatic room arrival banner at top-center (fades cleanly after 3.2s, never overlaps minimap).
	if elapsed < 3.4 and game.wave < 0 and not game.practice:
		var a_in: float = smoothstep(0.0, 0.35, elapsed)
		var a_out: float = smoothstep(3.4, 2.55, elapsed)
		var alpha: float = a_in * a_out
		if alpha > 0.02:
			var title: String = Rooms.NAMES[id]
			var region: String = Rooms.REGIONS[chapter].to_upper()
			var tw: float = display.get_string_size(title, HORIZONTAL_ALIGNMENT_LEFT, -1, 16).x
			var span: float = maxf(68.0, tw * 0.5 + 24.0)
			cv.draw_line(Vector2(320.0 - span, 36.0), Vector2(320.0 + span, 36.0), Color(BRASS, alpha * 0.75), 0.8)
			_diamond(cv, 320.0 - span, 36.0, 2.2, Color(BRASS, alpha))
			_diamond(cv, 320.0 + span, 36.0, 2.2, Color(BRASS, alpha))
			cv._lettering(title, 320.0, 31.0, 16, Color(WHITE, alpha), display, true)
			cv._lettering(region, 320.0, 46.0, 8, Color(tone, alpha * 0.92), font, true)

	# Double-bezel live HUD minimap instrument in top-right corner with CSC13007 Part 4.3 Zoom (+/-) & Layer Radar!
	var border_col: Color = GOLD if mini_hot else BRASS
	_bezel(cv, MINI_RECT, Color("0b0f1ae8"), border_col, true)

	var w: float = float(cfg.w)
	var top_y: float = float(cfg.get("top", 0))
	var bot_y: float = float(Rooms.bottom_y(id))
	var pad_x: float = 2.0
	var pad_y: float = 2.0
	var map_x0: float = MINI_INNER.position.x + pad_x
	var map_y0: float = MINI_INNER.position.y + pad_y
	var map_w: float = MINI_INNER.size.x - pad_x * 2.0
	var map_h: float = MINI_INNER.size.y - pad_y * 2.0
	var z_clamped: float = clampf(mini_zoom, 1.0, 2.5)
	var view_w: float = w / z_clamped
	var hero_pos: Vector2 = game.actor.position
	var view_x0: float = 0.0 if z_clamped <= 1.01 else clampf(hero_pos.x - view_w * 0.5, 0.0, maxf(0.0, w - view_w))
	var view_x1: float = view_x0 + view_w
	var sx: float = map_w / maxf(view_w, 1.0)
	var sy: float = map_h / maxf(bot_y - top_y, 1.0)
	var to_x := func(wx: float) -> float:
		return roundf(map_x0 + clampf(wx - view_x0, 0.0, view_w) * sx)
	var to_y := func(wy: float) -> float:
		return roundf(map_y0 + clampf(wy - top_y, 0.0, bot_y - top_y) * sy)
	var to_mini := func(p: Vector2) -> Vector2:
		return Vector2(to_x.call(p.x), to_y.call(p.y))
	var in_view_x := func(wx: float) -> bool:
		return wx >= view_x0 - 8.0 and wx <= view_x1 + 8.0

	# Subtle static cartographic grid (locked to room frame, never drifts).
	for i in range(1, 5):
		var gx: float = roundf(MINI_INNER.position.x + MINI_INNER.size.x * (float(i) / 5.0))
		cv.draw_line(Vector2(gx, MINI_INNER.position.y), Vector2(gx, MINI_INNER.end.y), Color(tone, 0.06), 1.0)
	for j in range(1, 3):
		var gy: float = roundf(MINI_INNER.position.y + MINI_INNER.size.y * (float(j) / 3.0))
		cv.draw_line(Vector2(MINI_INNER.position.x, gy), Vector2(MINI_INNER.end.x, gy), Color(tone, 0.06), 1.0)

	# 1. Exact deterministic walkable terrain contour (ground + true stair slopes + carved pools — ZERO fake horizontal lines!).
	var pools: Array = cfg.get("pools", [])
	var dry_list: Array = cfg.get("dry", [])
	var stairs: Array = cfg.get("stairs", [])
	var floor_fill := Color("1f283ae8")
	var floor_edge := Color(tone.r, tone.g, tone.b, 0.94)
	var map_bot: float = MINI_INNER.end.y - 1.0

	# Collect sorted exact world X breakpoints from ground segments, pools & ground-connecting stairs.
	var xs: Array[float] = [0.0, w]
	for seg in cfg.get("ground", []):
		xs.append(float(seg[0]))
		xs.append(float(seg[1]))
	for pool in pools:
		xs.append(float(pool[0]))
		xs.append(float(pool[1]))
	for st in stairs:
		xs.append(minf(float(st[0]), float(st[2])))
		xs.append(maxf(float(st[0]), float(st[2])))
	xs.sort()
	var uniq_xs: Array[float] = []
	for xv in xs:
		var cxv := clampf(xv, 0.0, w)
		if uniq_xs.is_empty() or cxv - uniq_xs[-1] > 0.5:
			uniq_xs.append(cxv)

	# Helper returning exact walkable height on span [ax, bx] at either endpoint (respecting sloped stairs!).
	var span_y := func(ax: float, bx: float, at_x: float) -> float:
		var mid_x := (ax + bx) * 0.5
		for st in stairs:
			var x0 := float(st[0])
			var y0 := float(st[1])
			var x1 := float(st[2])
			var y1 := float(st[3])
			var lo := minf(x0, x1)
			var hi := maxf(x0, x1)
			if mid_x >= lo - 0.5 and mid_x <= hi + 0.5 and absf(x1 - x0) > 1.0:
				var t := clampf((at_x - x0) / (x1 - x0), 0.0, 1.0)
				return lerpf(y0, y1, t)
		return float(Rooms.floor_y(id, mid_x))

	# Draw exact solid terrain spans (flat terraces + true sloped stair ramps) with integer pixel snapping.
	for i in range(uniq_xs.size() - 1):
		var ax: float = uniq_xs[i]
		var bx: float = uniq_xs[i + 1]
		var rx0: float = to_x.call(ax)
		var rx1: float = to_x.call(bx)
		if rx1 <= rx0:
			continue
		var ry0: float = to_y.call(span_y.call(ax, bx, ax))
		var ry1: float = to_y.call(span_y.call(ax, bx, bx))
		var poly := PackedVector2Array([
			Vector2(rx0, ry0),
			Vector2(rx1, ry1),
			Vector2(rx1, map_bot),
			Vector2(rx0, map_bot)
		])
		cv.draw_colored_polygon(poly, floor_fill)
		cv.draw_line(Vector2(rx0, ry0), Vector2(rx1, ry1), floor_edge, 1.0)
		if i > 0:
			var prev_ax: float = uniq_xs[i - 1]
			var prev_ry1: float = to_y.call(span_y.call(prev_ax, ax, ax))
			if absf(prev_ry1 - ry0) >= 1.0:
				cv.draw_line(Vector2(rx0, minf(prev_ry1, ry0)), Vector2(rx0, maxf(prev_ry1, ry0)), floor_edge, 1.0)

	# 2. Water / magma hazard basins with crisp high-contrast rim (lava clearly glows orange-red, water stays cool teal).
	for pool in pools:
		if pool[0] in dry_list:
			continue
		var px0: float = to_x.call(float(pool[0]))
		var px1: float = to_x.call(float(pool[1]))
		var bed_y: float = float(pool[2]) if pool.size() > 2 else 328.0
		var surf_y: float = to_y.call(bed_y - 18.0)
		var deep_y: float = to_y.call(bed_y)
		if px1 > px0:
			var is_haz: bool = cfg.has("hazard")
			var p_col := Color("a82438e0") if is_haz else Color("256f88c8")
			var s_col := Color("ff6e48") if is_haz else Color("72daf0")
			cv.draw_rect(Rect2(px0, surf_y, px1 - px0, maxf(3.0, deep_y - surf_y)), p_col)
			cv.draw_line(Vector2(px0, surf_y), Vector2(px1, surf_y), s_col, 1.0)

	# 3. Solid walls, ceilings, 2-story floors & wall-jump piers (pixel-snapped, culled to zoomed minimap window).
	for b in cfg.get("solids", []):
		if float(b[0]) + float(b[2]) < view_x0 or float(b[0]) > view_x1:
			continue
		var bx0: float = to_x.call(float(b[0]))
		var by0: float = to_y.call(float(b[1]))
		var bx1: float = to_x.call(float(b[0]) + float(b[2]))
		var by1: float = to_y.call(float(b[1]) + float(b[3]))
		var bw: float = maxf(2.0, bx1 - bx0)
		var bh: float = maxf(2.0, by1 - by0)
		var br := Rect2(bx0, by0, bw, bh).intersection(MINI_INNER)
		if br.has_area():
			cv.draw_rect(br, Color("2e3a52f0"))
			cv.draw_rect(br, Color(tone, 0.36), false, 1.0)

	# 4. One-way platforms & segmented fragile ember decks (crisp integer-snapped bars).
	for d in game.stage.deck_bounds:
		if float(d[0]) + float(d[2]) < view_x0 or float(d[0]) > view_x1:
			continue
		var dx0: float = to_x.call(float(d[0]))
		var dx1: float = maxf(dx0 + 2.0, to_x.call(float(d[0]) + float(d[2])))
		var dy: float = to_y.call(float(d[1]))
		if int(roundf(float(d[0]))) in cfg.get("fragile", []):
			# Segmented vivid ember dashes distinguish collapsing decks immediately!
			var x_cur := dx0
			while x_cur < dx1:
				var x_end := minf(x_cur + 2.0, dx1)
				cv.draw_line(Vector2(x_cur, dy), Vector2(x_end, dy), Color("ff5c52"), 1.0)
				x_cur += 3.0
		else:
			cv.draw_line(Vector2(dx0, dy), Vector2(dx1, dy), Color(tone.lightened(0.24), 0.94), 1.0)

	# 5. Dynamic deployed bridges only (avoid messy duplicate diagonal stair scribbles over floor steps).
	if game.ground and game.ground.opened and game.ground.BRIDGES.has(id):
		var ends: Array = game.ground.BRIDGES[id]
		var ba: Vector2 = to_mini.call(ends[0])
		var bb: Vector2 = to_mini.call(ends[1])
		cv.draw_line(ba, bb, Color(ICE, 0.9), 1.0)

	# 6. Secret cracked walls & nearby relics (or room-wide when La Bàn Tầm Bảo is owned!).
	var hero: Vector2 = game.actor.position
	var has_compass: bool = game.tell("shop_compass")
	if game.secret:
		for bw_item in game.secret.breaks:
			var b_rect: Rect2 = bw_item.rect
			var b_ctr: Vector2 = b_rect.get_center()
			if not bw_item.broken and (game.tour or has_compass or hero.distance_to(b_ctr) < 260.0):
				var wp: Vector2 = to_mini.call(b_ctr)
				cv.draw_rect(Rect2(wp.x - 1.0, wp.y - 3.0, 2.0, 6.0), GOLD)
		for sc in game.secret.caches:
			if not sc.taken and (game.tour or has_compass or hero.distance_to(sc.pos) < 320.0):
				var sp: Vector2 = to_mini.call(sc.pos - Vector2(0, 8))
				_diamond(cv, sp.x, sp.y, 2.0, GOLD)
	if game.jades and game.jades.has_uncollected():
		var jp: Vector2 = to_mini.call(game.jades.shrine_pos() - Vector2(0, 12.0))
		_diamond(cv, jp.x, jp.y, 3.0, DARK)
		_diamond(cv, jp.x, jp.y, 2.1, JADE_GREEN)
	if game.npcs and is_instance_valid(game.npcs.npc_sprite):
		var np: Vector2 = to_mini.call(game.npcs.npc_pos - Vector2(0, 14.0))
		cv.draw_circle(np, 3.0, DARK)
		cv.draw_circle(np, 1.9, Color("ffe8a8"))
	if Shortcuts.GATES.has(id):
		var g_spec: Array = Shortcuts.GATES[id]
		var gp: Vector2 = to_mini.call(Vector2(float(g_spec[0]), float(g_spec[1]) - float(g_spec[2]) * 0.5))
		var g_open: bool = game.tell("sc_gate_" + id) or game.tour
		cv.draw_rect(Rect2(gp.x - 1.5, gp.y - 3.5, 3.0, 7.0), Color("090c14e8"))
		cv.draw_rect(Rect2(gp.x - 0.8, gp.y - 2.8, 1.6, 5.6), ICE if g_open else Color("ff5a6e"))

	# 7. Checkpoints & balcony flame (dark-outlined cyan diamonds for instant clarity).
	if cfg.has("cp") and in_view_x.call(float(cfg.cp)):
		var cp_pt: Vector2 = to_mini.call(Vector2(float(cfg.cp), float(Rooms.floor_y(id, cfg.cp)) - 14.0))
		_diamond(cv, cp_pt.x, cp_pt.y, 3.2, DARK)
		_diamond(cv, cp_pt.x, cp_pt.y, 2.2, ICE)
	if cfg.has("balcony") and in_view_x.call(float(cfg.balcony[0])):
		var bp: Vector2 = to_mini.call(Vector2(float(cfg.balcony[0]), float(cfg.balcony[1]) - 14.0))
		_diamond(cv, bp.x, bp.y, 3.2, DARK)
		_diamond(cv, bp.x, bp.y, 2.2, ICE)

	# 8. Exits & doors (dark-outlined crisp gate pills: bright cyan = open, bright ruby = locked).
	for p in cfg.ports:
		if not in_view_x.call(float(p[0])):
			continue
		var dp: Vector2 = to_mini.call(Vector2(float(p[0]), float(p[1]) - 12.0))
		var dx: float = clampf(dp.x, MINI_INNER.position.x + 2.0, MINI_INNER.end.x - 2.0)
		var dy: float = clampf(dp.y, MINI_INNER.position.y + 4.0, MINI_INNER.end.y - 5.0)
		var pcol := ICE if game.unlocked(p) else Color("ff4868")
		cv.draw_rect(Rect2(dx - 2.0, dy - 4.0, 4.0, 8.0), Color("090c14e8"))
		cv.draw_rect(Rect2(dx - 1.0, dy - 3.0, 2.0, 6.0), pcol)

	# 9. Active traps (crisp dark-outlined golden-amber warning triangles — distinct from red/lava/doors!).
	if game.traps:
		for tm in game.traps.get_minimap_markers():
			if not in_view_x.call(tm.x):
				continue
			var tp: Vector2 = to_mini.call(tm)
			cv.draw_colored_polygon(PackedVector2Array([
				Vector2(tp.x, tp.y - 3.0), Vector2(tp.x + 3.0, tp.y + 2.0), Vector2(tp.x - 3.0, tp.y + 2.0)
			]), Color("090c14e8"))
			cv.draw_colored_polygon(PackedVector2Array([
				Vector2(tp.x, tp.y - 2.0), Vector2(tp.x + 2.0, tp.y + 1.0), Vector2(tp.x - 2.0, tp.y + 1.0)
			]), Color("ffb84a"))

	# 10. Layer-filtered Enemy & Boss Radar Symbols (Part 4.3 Minimap Layers: Bosses always shown; zoomed radar reveals nearby foes!)
	for e in cv.get_tree().get_nodes_in_group("enemies"):
		if not is_instance_valid(e) or not e.visible or ("hp" in e and float(e.hp) <= 0.0):
			continue
		if not in_view_x.call(e.position.x):
			continue
		var is_boss: bool = (game.wave >= 0 and "max_hp" in e and float(e.max_hp) >= 120.0)
		var ep: Vector2 = to_mini.call(e.position - Vector2(0, 14.0))
		if is_boss:
			_diamond(cv, ep.x, ep.y, 3.6, Color("090c14f0"))
			_diamond(cv, ep.x, ep.y, 2.5, Color("ff4460"))
		elif z_clamped > 1.05:
			cv.draw_circle(ep, 2.3, Color("090c14e8"))
			cv.draw_circle(ep, 1.4, Color("ff5c68"))

	# 11. Crisp pixel-snapped L-bracket live camera viewfinder (clamped cleanly inside MINI_INNER.grow(-1)).
	var cam := cv.get_viewport().get_camera_2d()
	if cam:
		var zf := maxf(0.5, cam.zoom.x)
		var cw := 640.0 / zf
		var ch := 360.0 / zf
		var cc := cam.get_screen_center_position()
		var safe_box := MINI_INNER.grow(-1.0)
		var vx0: float = clampf(roundf(map_x0 + (cc.x - cw * 0.5 - view_x0) * sx), safe_box.position.x, safe_box.end.x - 4.0)
		var vy0: float = clampf(roundf(map_y0 + (cc.y - ch * 0.5 - top_y) * sy), safe_box.position.y, safe_box.end.y - 4.0)
		var vx1: float = clampf(roundf(map_x0 + (cc.x + cw * 0.5 - view_x0) * sx), vx0 + 4.0, safe_box.end.x)
		var vy1: float = clampf(roundf(map_y0 + (cc.y + ch * 0.5 - top_y) * sy), vy0 + 4.0, safe_box.end.y)
		var vr := Rect2(vx0, vy0, vx1 - vx0, vy1 - vy0)
		cv.draw_rect(vr, Color(WHITE, 0.055))
		var bl: float = roundf(minf(5.0, minf(vr.size.x * 0.3, vr.size.y * 0.3)))
		var bc := Color(WHITE, 0.52)
		cv.draw_line(Vector2(vx0, vy0), Vector2(vx0 + bl, vy0), bc, 1.0)
		cv.draw_line(Vector2(vx0, vy0), Vector2(vx0, vy0 + bl), bc, 1.0)
		cv.draw_line(Vector2(vx1, vy0), Vector2(vx1 - bl, vy0), bc, 1.0)
		cv.draw_line(Vector2(vx1, vy0), Vector2(vx1, vy0 + bl), bc, 1.0)
		cv.draw_line(Vector2(vx0, vy1), Vector2(vx0 + bl, vy1), bc, 1.0)
		cv.draw_line(Vector2(vx0, vy1), Vector2(vx0, vy1 - bl), bc, 1.0)
		cv.draw_line(Vector2(vx1, vy1), Vector2(vx1 - bl, vy1), bc, 1.0)
		cv.draw_line(Vector2(vx1, vy1), Vector2(vx1, vy1 - bl), bc, 1.0)
		# Subtle edge chevron when player is holding W/S to peek with the live camera!
		if cam.has_method("get_peek_state"):
			var pk: int = cam.get_peek_state()
			if pk != 0:
				var cy := 13.0 if pk < 0 else 347.0
				var dir_y := -4.0 if pk < 0 else 4.0
				var bob := roundf(sin(time * 5.0) * 1.2)
				var ch_col := Color(GOLD, 0.72)
				cv.draw_line(Vector2(313.0, cy + bob), Vector2(320.0, cy + dir_y + bob), ch_col, 1.2)
				cv.draw_line(Vector2(320.0, cy + dir_y + bob), Vector2(327.0, cy + bob), ch_col, 1.2)

	# 12. Rock-solid player beacon (soft steady breathing halo — zero strobing ring flicker!).
	var hp: Vector2 = to_mini.call(hero - Vector2(0, 12.0))
	hp.x = clampf(hp.x, MINI_INNER.position.x + 3.0, MINI_INNER.end.x - 3.0)
	hp.y = clampf(hp.y, MINI_INNER.position.y + 3.0, MINI_INNER.end.y - 3.0)
	var halo_a: float = 0.22 + 0.10 * sin(time * 2.4)
	cv.draw_circle(hp, 4.0, Color(GOLD, halo_a))
	_diamond(cv, hp.x, hp.y, 3.0, DARK)
	_diamond(cv, hp.x, hp.y, 2.0, WHITE)

	# Compact under-bezel nameplate + M hint + CSC13007 Part 4.3 Zoom [−] / [+] strip.
	var tag := "%s · %s" % [id, Rooms.NAMES[id]]
	cv._lettering(tag, MINI_RECT.position.x + MINI_RECT.size.x * 0.5, MINI_RECT.end.y + 11.0, 9, PALE, font, true)
	var sub := "Click / M Bản đồ" if mini_hot else ("M Bản đồ  ·  N Ẩn" if not game.testing else "M Bản đồ")
	cv._lettering(sub, MINI_RECT.position.x + MINI_RECT.size.x * 0.5, MINI_RECT.end.y + 21.0, 8, Color(GOLD if mini_hot else ICE, 0.88 if mini_hot else 0.72), font, true)
	# Minimap Zoom controls: [−]  1.0×  [+]
	cv.draw_rect(MINI_ZOOM_OUT_RECT, Color("0d1220dc"))
	cv.draw_rect(MINI_ZOOM_OUT_RECT, Color(BRASS, 0.72), false, 0.8)
	cv._lettering("−", MINI_ZOOM_OUT_RECT.get_center().x, MINI_ZOOM_OUT_RECT.end.y - 2.5, 9, PALE, font, true)
	cv.draw_rect(MINI_ZOOM_IN_RECT, Color("0d1220dc"))
	cv.draw_rect(MINI_ZOOM_IN_RECT, Color(BRASS, 0.72), false, 0.8)
	cv._lettering("+", MINI_ZOOM_IN_RECT.get_center().x, MINI_ZOOM_IN_RECT.end.y - 2.5, 9, PALE, font, true)
	cv._lettering("Zoom %.1f×" % z_clamped, 558.0, MINI_ZOOM_OUT_RECT.end.y - 2.5, 7, GOLD if z_clamped > 1.05 else MUTED, font, true)

static func _corridor_unlocked(game, from_id: String, to_id: String, lock_kind: String) -> bool:
	if lock_kind == "":
		return true
	var cfg: Dictionary = Rooms.CHAPTER[from_id]
	for p in cfg.ports:
		if p[2] == to_id:
			return game.unlocked(p, from_id)
	return true

static func _draw_world_panorama(cv: Control, game, time: float, font: Font) -> void:
	var canvas := Rect2(16, 42, 608, 224)
	var truth_dawn: bool = game.tell("truth") and game.tell("gift3E")

	# 1. Continuous West->East Sky & Time-of-Day Gradient (96 fine columns = silky smooth transition!)
	var cols := 96
	var col_w := canvas.size.x / float(cols)
	for i in cols:
		var t := (float(i) + 0.5) / float(cols)
		var x0 := canvas.position.x + float(i) * col_w
		var top_c: Color
		var bot_c: Color
		if t < 0.36:
			var u := t / 0.36
			top_c = Color("2d1a24").lerp(Color("141d34"), smoothstep(0.30, 1.0, u))
			bot_c = Color("7a4332").lerp(Color("283e5c"), smoothstep(0.25, 1.0, u))
		elif t < 0.68:
			var u2 := (t - 0.36) / 0.32
			var east_top := Color("2b263e") if truth_dawn else Color("280f1c")
			var east_bot := Color("8c5e3c") if truth_dawn else Color("681b2c")
			top_c = Color("141d34").lerp(east_top, smoothstep(0.30, 1.0, u2))
			bot_c = Color("283e5c").lerp(east_bot, smoothstep(0.25, 1.0, u2))
		else:
			var u3 := (t - 0.68) / 0.32
			var east_top2 := Color("2b263e").lerp(Color("3c3042"), u3) if truth_dawn else Color("280f1c").lerp(Color("3b1120"), u3)
			var east_bot2 := Color("8c5e3c").lerp(Color("c9884a"), u3) if truth_dawn else Color("681b2c").lerp(Color("8a1e32"), u3)
			top_c = east_top2
			bot_c = east_bot2
		var bands := 12
		var bh := 142.0 / float(bands)
		for b in bands:
			var bt := float(b) / float(bands - 1)
			cv.draw_rect(Rect2(x0, canvas.position.y + float(b) * bh, col_w + 0.9, bh + 0.8), top_c.lerp(bot_c, bt))

	# 2. Celestial & Core Light Sources in the Sky
	# West: Setting autumn sun sinking behind the village ridge
	cv.draw_circle(Vector2(56, 114), 22.0, Color("ff9e5422"))
	cv.draw_circle(Vector2(56, 114), 11.5, Color("f6a45c44"))
	# Center: Luminous silver-blue Full Moon crowning the Monastery spires
	cv.draw_circle(Vector2(326, 66), 24.0, Color("84d8f01c"))
	cv.draw_circle(Vector2(326, 66), 11.0, Color("dceeff48"))
	cv.draw_circle(Vector2(326, 66), 7.5, Color("f2faff72"))
	# East: Oppressive Crimson Core radiance rising from 3E (or warm Golden Dawn if True Ending!)
	var core_pulse := 0.5 + 0.5 * sin(time * 2.5)
	var east_glow := Color("ffd27a34") if truth_dawn else Color(0.92, 0.18, 0.28, 0.20 + 0.08 * core_pulse)
	cv.draw_circle(Vector2(568, 178), 64.0, east_glow)
	cv.draw_circle(Vector2(568, 178), 34.0, east_glow.lightened(0.18))

	# 3. Distant Mountain Ridge, Monastery Cathedral Spires & Ruined Citadel Skyline Silhouettes
	var far_ridge := PackedVector2Array([
		Vector2(16, 142), Vector2(48, 126), Vector2(88, 118), Vector2(124, 96), Vector2(168, 122),
		Vector2(214, 114), Vector2(226, 86), Vector2(252, 74), Vector2(298, 52), Vector2(314, 46),
		Vector2(334, 62), Vector2(372, 45), Vector2(383, 43), Vector2(404, 66), Vector2(422, 108),
		Vector2(452, 92), Vector2(488, 72), Vector2(524, 60), Vector2(558, 78), Vector2(582, 64),
		Vector2(604, 82), Vector2(624, 96), Vector2(624, 188), Vector2(16, 188)
	])
	cv.draw_colored_polygon(far_ridge, Color("141929b8"))

	# Architectural landmark silhouettes anchored behind each biome so rooms sit INSIDE real scenery!
	# West: Maple trees, stone viaduct arches & pitched village gables
	for arch_x in [68.0, 82.0, 152.0]:
		cv.draw_rect(Rect2(arch_x - 5.0, 144.0, 10.0, 24.0), Color("291b22c0"))
	cv.draw_colored_polygon(PackedVector2Array([Vector2(88, 72), Vector2(122, 56), Vector2(156, 72)]), Color("382228c8"))
	# Center: Towering Gothic Monastery spires behind 2E, 2F, 2D & silver waterfall cascade down 2A's cliff!
	for spire_x in [313.0, 383.0]:
		cv.draw_colored_polygon(PackedVector2Array([
			Vector2(spire_x - 16.0, 96.0), Vector2(spire_x, 43.0), Vector2(spire_x + 16.0, 96.0)
		]), Color("1a2840d8"))
	# Waterfall pouring down the Monastery cliff face at x=222..232
	for wf in 3:
		var wx := 221.0 + float(wf) * 2.5
		var shimmer := 0.22 + 0.10 * sin(time * 4.2 + float(wf))
		cv.draw_line(Vector2(wx, 102), Vector2(wx, 212), Color(ICE, shimmer), 1.3)
	# Ravine chasm between Monastery (x=414) and Citadel Gate (x=432) with stone sanctuary bridge at y=138
	cv.draw_colored_polygon(PackedVector2Array([
		Vector2(413, 142), Vector2(431, 142), Vector2(427, 256), Vector2(417, 256)
	]), Color("080a13e8"))
	cv.draw_rect(Rect2(412, 135, 20, 4), Color("3c3248"))
	# East: Jagged Citadel battlements, magma glow under 3B & Giant Rose-Window Palace facade behind 3E
	for bat_x in range(440, 612, 18):
		cv.draw_rect(Rect2(float(bat_x), 108.0 if bat_x > 550 else 112.0, 8.0, 10.0), Color("2b1524c8"))
	cv.draw_colored_polygon(PackedVector2Array([
		Vector2(520, 166), Vector2(569, 144), Vector2(618, 166)
	]), Color("341626dc"))
	cv.draw_arc(Vector2(569, 160), 7.5, 0.0, TAU, 20, Color(GOLD if truth_dawn else CRIMSON, 0.45), 1.1, true)

	# 4. Continuous Subterranean Bedrock Stratum (y: 176..266) housing 1E, 2C, 3D & 3E's sunken Core!
	var ground_shelf := PackedVector2Array([
		Vector2(16, 164), Vector2(158, 162), Vector2(218, 170), Vector2(276, 176),
		Vector2(414, 174), Vector2(422, 186), Vector2(432, 174), Vector2(624, 174),
		Vector2(624, 266), Vector2(16, 266)
	])
	cv.draw_colored_polygon(ground_shelf, Color("0d111ce8"))
	cv.draw_polyline(PackedVector2Array([
		Vector2(16, 164), Vector2(158, 162), Vector2(218, 170), Vector2(276, 176),
		Vector2(414, 174), Vector2(422, 186), Vector2(432, 174), Vector2(624, 174)
	]), Color(BRASS, 0.26), 1.1)

	# 5. Subterranean Crimson Life-Force Conduit Veins (1E -> 2C/2F -> 3D -> 3E Core!)
	if not truth_dawn:
		var vein_a := 0.22 + 0.10 * sin(time * 3.0)
		var vein_col := Color(0.90, 0.24, 0.34, vein_a)
		cv.draw_polyline(PackedVector2Array([
			Vector2(92, 210), Vector2(204, 218), Vector2(320, 212), Vector2(468, 212), Vector2(568, 196)
		]), vein_col, 1.5)
		cv.draw_polyline(PackedVector2Array([
			Vector2(383, 76), Vector2(398, 140), Vector2(472, 196), Vector2(568, 192)
		]), Color(0.90, 0.24, 0.34, vein_a * 0.75), 1.1)

	# 6. Region Banner Headers floating naturally in the sky above each geographic region (no boxy dividers!)
	var headers := [
		[114.0, TONES[0], "I · " + Rooms.REGIONS[0].to_upper(), "Hoàng hôn"],
		[322.0, TONES[1], "II · " + Rooms.REGIONS[1].to_upper(), "Đêm trăng"],
		[526.0, GOLD if truth_dawn else TONES[2], "III · " + Rooms.REGIONS[2].to_upper(), "Bình minh" if truth_dawn else "Trời đỏ ánh Lõi"]
	]
	for h in headers:
		var hx: float = h[0]
		var hc: Color = h[1]
		cv._lettering(String(h[2]), hx, 53.0, 9, hc, font, true)
		cv.draw_line(Vector2(hx - 48.0, 56.5), Vector2(hx + 48.0, 56.5), Color(hc, 0.38), 0.75)

	cv.draw_rect(canvas, Color(BRASS, 0.36), false, 1.0)


static func _room_checklist_text(game, rid: String) -> String:
	var cfg: Dictionary = Rooms.CHAPTER[rid]
	var tags := PackedStringArray()
	if rid in Rooms.CHECKPOINTS:
		tags.append("Đèn ✓" if game.tell("fire" + rid) else "Đèn ○")
	if rid in Rooms.ARENAS or rid == "2D" or rid == "3E":
		var boss_done: bool = game.tell("clear" + rid) or (rid == "3E" and game.tell("truth"))
		tags.append("Boss ✓" if boss_done else "Boss ○")
	if rid in Rooms.SECRETS:
		tags.append("Ấn ✓" if game.tell("gift" + rid) else "Ấn ○")
	for j_item in Jades.CATALOG:
		if String(j_item.room) == rid:
			tags.append("Ngọc ✓" if game.tell("jade_" + String(j_item.id)) else "Ngọc ○")
			break
	if cfg.has("caches"):
		var all_c := true
		for c_arr in cfg.caches:
			if not game.tell(String(c_arr[2])):
				all_c = false
				break
		tags.append("Rương ✓" if all_c else "Rương ○")
	if cfg.has("note"):
		tags.append("Ghi chép ✓" if game.tell("note" + rid) else "Ghi chép ○")
	if Shortcuts.GATES.has(rid):
		tags.append("Cổng tắt ✓" if game.tell("sc_gate_" + rid) else "Cổng tắt ○")
	return "  ·  ".join(tags)


static func draw_world_atlas(cv: Control, game, time: float, font: Font, display: Font, hovered_room: String, hovered_btn: String, btn_tab: Rect2, btn_close: Rect2, btn_tour: Rect2, btn_skills: Rect2, btn_practice: Rect2, btn_codex: Rect2 = Rect2(354, 13, 80, 21), selected_room: String = "", btn_warp: Rect2 = Rect2(486, 320, 130, 19)) -> void:
	# Deep obsidian parchment veil + outer ornate Gothic Double-Bezel frame.
	cv.draw_rect(Rect2(0, 0, 640, 360), Color("090d17f7"))
	_bezel(cv, Rect2(8, 7, 624, 346), Color("0e1320f0"), BRASS_DIM, true)

	# Top Header: Serif Title + Progress + 3 Visual Truth Seals + Action Buttons.
	var seen_n := 0
	var note_n := 0
	for key in ATLAS_RECTS:
		if game.tell("seen" + key): seen_n += 1
		if game.tell("note" + key): note_n += 1
	cv._lettering("BẢN DEMO 75%", 20, 28, 13, GOLD, display, false)
	cv.label("Phòng %d/11 · Ngọc %d/4 · Ghi chép %d/4 · Ấn" % [seen_n, Jades.collected_count(game), note_n], 132, 27, 8, PALE)
	for i in Rooms.SECRETS.size():
		var sx := 326.0 + i * 11.0
		var lit: bool = game.tell("gift" + Rooms.SECRETS[i])
		_diamond(cv, sx, 23.0, 4.2, DARK)
		_diamond(cv, sx, 23.0, 2.9, ICE if lit else Color("3c3f52"))
	draw_pill(cv, btn_codex, "K  Hồ sơ", false, hovered_btn == "codex", font)
	draw_pill(cv, btn_tab, "Tab  Địa hình", false, hovered_btn == "tab", font)
	draw_pill(cv, btn_close, "M  Đóng", false, hovered_btn == "close", font)
	cv.draw_line(Vector2(16, 39), Vector2(624, 39), Color(BRASS, 0.35), 0.8)

	# Continuous Illustrated Panoramic World Landscape (West Sunset Foothills -> Moonlit Waterfall Monastery -> Core-Lit Citadel!)
	_draw_world_panorama(cv, game, time, font)
	_compass_rose(cv, Vector2(42, 86), 16.0, BRASS)

	# Stepped architectural corridors linking the 16 rooms.
	for cor in CORRIDORS:
		var a_id: String = cor[0]
		var b_id: String = cor[1]
		var lock_kind: String = cor[2]
		var pts := PackedVector2Array(cor[3])
		var seal_pt: Vector2 = cor[4]
		var is_open: bool = _corridor_unlocked(game, a_id, b_id, lock_kind)
		var dashed: bool = lock_kind in ["latch", "back"]
		var col: Color = Color(ICE, 0.82) if is_open else Color(CRIMSON, 0.75)
		if dashed:
			for pi in range(pts.size() - 1):
				cv.draw_dashed_line(pts[pi], pts[pi + 1], col, 1.5, 3.5)
		else:
			cv.draw_polyline(pts, Color("070912e8"), 4.2)
			cv.draw_polyline(pts, col, 1.6)
		if lock_kind == "return":
			_diamond(cv, seal_pt.x, seal_pt.y, 3.2, ICE)
		elif not is_open:
			_diamond(cv, seal_pt.x, seal_pt.y, 4.4, DARK)
			_diamond(cv, seal_pt.x, seal_pt.y, 3.0, CRIMSON)
			cv.draw_line(seal_pt - Vector2(1.5, 1.5), seal_pt + Vector2(1.5, 1.5), WHITE, 0.9)
			cv.draw_line(seal_pt - Vector2(-1.5, 1.5), seal_pt + Vector2(-1.5, 1.5), WHITE, 0.9)

	# Draw locked Chapter 3 preview zone on east side of World Atlas (Demo 75%)
	var ch3_box := Rect2(432, 72, 182, 154)
	cv.draw_rect(ch3_box, Color("090c14b8"))
	cv.draw_rect(ch3_box, Color(BRASS_DIM, 0.42), false, 0.9)
	cv._lettering("CHƯƠNG III", 523.0, 136.0, 12, MUTED, display, true)
	cv._lettering("KINH THÀNH ĐỔ NÁT", 523.0, 152.0, 9, Color("a67480"), font, true)
	cv._lettering("Đang phát triển (Bản 100%)", 523.0, 170.0, 8, Color("728094"), font, true)

	# Draw all 11 proportional architectural room silhouettes with embedded miniature terrain profiles!
	for key in ATLAS_RECTS:
		var r: Rect2 = ATLAS_RECTS[key]
		var chapter: int = clampi(int(key.left(1)) - 1, 0, 2)
		var tone: Color = TONES[chapter]
		var visited: bool = game.trial or game.tour or game.tell("seen" + key)
		var is_cur: bool = game.id == key
		var is_hot: bool = hovered_room == key
		var is_sel: bool = (selected_room == key and not is_cur)
		var is_throne: bool = key == "3E"

		var bg := Color("24344ee6") if is_hot else (Color("1e2c42e2") if is_sel else (Color("192335dc") if visited else Color("0f1523cf")))
		if is_cur:
			bg = Color("283852eb")
		if is_hot or is_cur or is_sel:
			cv.draw_rect(r.grow(2.0), Color(GOLD if is_hot else (ICE if is_sel else tone), 0.24))
		cv.draw_rect(r, bg)
		_draw_room_silhouette(cv, r, key, tone, visited, is_hot or is_cur or is_sel)

		var border: Color = Color("fff0a8") if is_hot else (ICE if is_sel else (GOLD if is_cur else (tone.darkened(0.18) if visited else Color("3b4960"))))
		cv.draw_rect(r, border, false, 2.0 if (is_hot or is_cur or is_sel) else 1.0)
		if is_throne:
			cv.draw_rect(r.grow(-2.0), Color(CRIMSON if not is_hot else GOLD, 0.55), false, 0.8)

		# Landmark micro-pips inside top-right / top-left corners of each room card.
		var pip_x: float = r.end.x - 6.0
		var pip_y: float = r.position.y + 6.0
		if key in Rooms.CHECKPOINTS:
			var lit_cp: bool = game.tell("fire" + key)
			_diamond(cv, pip_x, pip_y, 2.5, ICE if lit_cp else Color("4f6478"))
			pip_x -= 7.5
		if key in Rooms.SECRETS:
			var got_seal: bool = game.tell("gift" + key)
			_diamond(cv, pip_x, pip_y, 2.5, GOLD if got_seal else Color("9c7c4a"))
			pip_x -= 7.5
		if key in Rooms.ARENAS or key == "2D" or key == "3E":
			var cleared: bool = game.tell("clear" + key) or (key == "3E" and game.tell("truth"))
			_diamond(cv, pip_x, pip_y, 2.3, Color("5c8c78") if cleared else CRIMSON)
			pip_x -= 7.0
		for j_item in Jades.CATALOG:
			if String(j_item.room) == key:
				var got_jade: bool = game.tell("jade_" + String(j_item.id))
				_diamond(cv, pip_x, pip_y, 2.3, JADE_GREEN if got_jade else Color("2f6a56"))
				break

		# Crisp room code & Vietnamese name (always readable so reviewers can click any room instantly).
		var cx: float = r.position.x + r.size.x * 0.5
		var cy: float = r.position.y + r.size.y * 0.5
		var code_col: Color = Color("fff2b8") if is_hot else (GOLD if is_cur else (tone if visited else MUTED))
		var name_col: Color = WHITE if (is_hot or is_cur or visited) else Color("c4d0d9")
		if key == "2A":
			cv._lettering(key, cx, r.position.y + 18.0, 10, code_col, font, true)
			cv._lettering("Sân", cx, cy + 1.0, 9, name_col, font, true)
			cv._lettering("trước", cx, cy + 12.0, 9, name_col, font, true)
		else:
			cv.draw_rect(Rect2(r.position.x + 1.0, r.end.y - 11.5, r.size.x - 2.0, 10.5), Color(0.05, 0.07, 0.13, 0.62))
			cv._lettering(key, r.position.x + 6.0, r.position.y + 10.5, 9, code_col, font, false)
			var title: String = Rooms.NAMES[key]
			var sz := 9
			while sz > 7 and font.get_string_size(title, HORIZONTAL_ALIGNMENT_LEFT, -1, sz).x > r.size.x - 6.0:
				sz -= 1
			cv._lettering(title, cx, r.end.y - 3.5, sz, name_col, font, true)

		# Live pulsing player position pin INSIDE their current room's architectural silhouette (clamped cleanly above the bottom title band)!
		if is_cur and is_instance_valid(game.actor):
			var cfg: Dictionary = Rooms.CHAPTER[key]
			var top_y: float = float(cfg.get("top", 0))
			var bot_y: float = float(Rooms.bottom_y(key))
			var nx: float = clampf(game.actor.position.x / maxf(float(cfg.w), 1.0), 0.14, 0.86)
			var ny_min := 0.24 if key == "2A" else 0.36
			var ny_max := 0.88 if key == "2A" else 0.56
			var ny: float = lerpf(ny_min, ny_max, clampf((game.actor.position.y - top_y) / maxf(bot_y - top_y, 1.0), 0.0, 1.0))
			var pin := Vector2(r.position.x + r.size.x * nx, r.position.y + r.size.y * ny)
			var pr: float = 4.6 + sin(time * 5.0) * 1.4
			cv.draw_arc(pin, pr, 0.0, TAU, 16, Color(GOLD, 0.72), 1.0, true)
			_diamond(cv, pin.x, pin.y, 3.0, DARK)
			_diamond(cv, pin.x, pin.y, 1.9, WHITE)

	# Clean Legend Strip (y = 272).
	cv.label("◆ Đèn nghỉ (Xanh)  ·  ◆ Boss (Đỏ)  ·  ◆ Ấn Ký (Vàng)  ·  ◆ Ngọc Bội (Lục)  ·  Click để soi  ·  Nhấp đúp / Enter để dịch chuyển", 320, 275, 8, MUTED, 616)

	# 3 Ornate Gothic Review Action Buttons (y = 285..307).
	draw_pill(cv, btn_tour, "G  Ngắm Map (Tắt quái): " + ("BẬT" if game.tour else "TẮT"), game.tour, hovered_btn == "tour", font)
	draw_pill(cv, btn_skills, "U  Mở Full Kỹ Năng + 2 Ấn", game.review_unlocked, hovered_btn == "skills", font)
	draw_pill(cv, btn_practice, "P  Đấu Thử 25 Mob: " + ("BẬT" if game.practice else "TẮT"), game.practice, hovered_btn == "practice", font)

	# Bottom Live Room Inspector Strip (y = 314..345) with full per-room completion checklist & explicit warp button!
	var focus_id: String = hovered_room if hovered_room != "" else (selected_room if selected_room != "" else game.id)
	var fchap: int = clampi(int(focus_id.left(1)) - 1, 0, 2)
	var ftone: Color = TONES[fchap]
	var bar := Rect2(18, 314, 604, 31)
	cv.draw_rect(bar, Color("131a29f0"))
	cv.draw_rect(bar, Color(GOLD if (hovered_room != "" or hovered_btn == "warp") else ftone, 0.55), false, 0.9)
	var head_txt := "%s — %s" % [focus_id, Rooms.NAMES[focus_id]]
	cv._lettering(head_txt, 26, 327, 10, GOLD if hovered_room != "" else WHITE, display, false)
	var head_w := display.get_string_size(head_txt, HORIZONTAL_ALIGNMENT_LEFT, -1, 10).x
	var check_txt := _room_checklist_text(game, focus_id)
	var check_x := 36.0 + head_w
	var check_max_w := maxf(80.0, btn_warp.position.x - check_x - 10.0)
	var c_sz := 8
	while c_sz > 7 and font.get_string_size(check_txt, HORIZONTAL_ALIGNMENT_LEFT, -1, c_sz).x > check_max_w:
		c_sz -= 1
	cv.label(check_txt, check_x, 327, c_sz, ICE)
	var detail_txt: String = ROOM_SUBTITLES.get(focus_id, "")
	var sub_max_w := btn_warp.position.x - 36.0
	var d_sz := 8
	while d_sz > 7 and font.get_string_size(detail_txt, HORIZONTAL_ALIGNMENT_LEFT, -1, d_sz).x > sub_max_w:
		d_sz -= 1
	cv.label(detail_txt, 26, 340, d_sz, MUTED)
	var warp_id: String = selected_room if not selected_room.is_empty() else String(game.id)
	if warp_id != game.id:
		draw_pill(cv, btn_warp, "Enter · Tới %s ▸" % warp_id, true, hovered_btn == "warp", font)
	else:
		var here_txt := "Vị trí hiện tại · N Minimap"
		cv._lettering(here_txt, 612.0 - font.get_string_size(here_txt, HORIZONTAL_ALIGNMENT_LEFT, -1, 8).x, 333, 8, Color(ICE, 0.85), font, false)

static func draw_detail_blueprint(cv: Control, game, time: float, font: Font, display: Font, hovered_btn: String, hovered_exit: String, btn_tab: Rect2, btn_close: Rect2, exit_rects: Dictionary, btn_codex: Rect2 = Rect2(354, 13, 80, 21)) -> void:
	exit_rects.clear()
	var cfg: Dictionary = game.cfg
	var id: String = game.id
	var head: float = float(cfg.get("top", 0))
	var foot: float = float(Rooms.bottom_y(id))
	var chapter: int = clampi(int(id.left(1)) - 1, 0, 2)
	var tone: Color = TONES[chapter]

	cv.draw_rect(Rect2(0, 0, 640, 360), Color("090d17f7"))
	_bezel(cv, Rect2(8, 7, 624, 346), Color("0e1320f0"), BRASS_DIM, true)

	cv._lettering("%s   —   %s" % [id, Rooms.NAMES[id]], 20, 29, 16, GOLD, display, false)
	cv.label(Rooms.REGIONS[chapter].to_upper(), 238, 27, 9, tone)
	draw_pill(cv, btn_codex, "K  Hồ sơ", false, hovered_btn == "codex", font)
	draw_pill(cv, btn_tab, "Tab  Toàn vùng", false, hovered_btn == "tab", font)
	draw_pill(cv, btn_close, "M  Đóng", false, hovered_btn == "close", font)

	var frame := Rect2(18, 44, 604, 234)
	_bezel(cv, frame, Color("10192ae8"), Color(tone, 0.65), false)
	# Fine architectural drafting grid.
	for i in range(1, 9):
		var gy := frame.position.y + i * 26.0
		cv.draw_line(Vector2(frame.position.x + 2, gy), Vector2(frame.end.x - 2, gy), Color(tone, 0.08), 0.7)
	for j in range(1, 15):
		var gx := frame.position.x + j * 42.0
		cv.draw_line(Vector2(gx, frame.position.y + 2), Vector2(gx, frame.end.y - 2), Color(tone, 0.06), 0.7)

	var geom_top: float = 200.0
	for d in cfg.get("decks", []):
		geom_top = minf(geom_top, float(d[1]) - 36.0)
	for sb in cfg.get("solids", []):
		if float(sb[1]) > head + 16.0:
			geom_top = minf(geom_top, float(sb[1]) - 24.0)
	for p_item in cfg.ports:
		geom_top = minf(geom_top, float(p_item[1]) - 42.0)
	if is_instance_valid(game.actor):
		geom_top = minf(geom_top, game.actor.position.y - 42.0)
	var view_head: float = clampf(geom_top, head, 120.0)
	var zoom := Vector2(548.0 / float(cfg.w), 192.0 / maxf(foot - view_head, 1.0))
	var origin := Vector2(46.0, 66.0 - view_head * zoom.y)
	var bottom_clip: float = frame.end.y - 4.0

	# Sculpted ground elevation & pools.
	var step := 16
	for wx in range(0, int(cfg.w), step):
		var sw := mini(step, int(cfg.w) - wx)
		var fy := float(Rooms.floor_y(id, wx + sw * 0.5))
		var sx := origin.x + wx * zoom.x
		var sy := origin.y + fy * zoom.y
		var in_pool := false
		var dry_pool := false
		for pool in cfg.get("pools", []):
			if wx + sw * 0.5 >= pool[0] and wx + sw * 0.5 < pool[1]:
				in_pool = true
				dry_pool = pool[0] in cfg.get("dry", [])
				break
		if in_pool and not dry_pool:
			var wy := origin.y + (fy - 22.0) * zoom.y
			cv.draw_rect(Rect2(sx, wy, sw * zoom.x + 0.6, maxf(2.0, bottom_clip - wy)), Color("b84458c0") if cfg.get("hazard", false) else Color("2d7c92b0"))
		cv.draw_rect(Rect2(sx, sy, sw * zoom.x + 0.6, maxf(2.0, bottom_clip - sy)), Color("263245"))
		if not in_pool or dry_pool:
			cv.draw_line(Vector2(sx, sy), Vector2(sx + sw * zoom.x, sy), tone, 2.0)

	# Hatched solid architecture blocks (2-story floor, vaults, chimney piers).
	for b in cfg.get("solids", []):
		var bp := origin + Vector2(float(b[0]), float(b[1])) * zoom
		var bs := Vector2(float(b[2]) * zoom.x, float(b[3]) * zoom.y)
		var br := Rect2(bp, bs)
		cv.draw_rect(br, Color("202c40"))
		# Architectural diagonal hatching inside solid masonry.
		var hatch_step := 7.0
		var d_off := 0.0
		while d_off < bs.x + bs.y:
			var x1 := maxf(0.0, d_off - bs.y)
			var y1 := minf(bs.y, d_off)
			var x2 := minf(bs.x, d_off)
			var y2 := maxf(0.0, d_off - bs.x)
			cv.draw_line(bp + Vector2(x1, y1), bp + Vector2(x2, y2), Color(tone, 0.22), 0.7)
			d_off += hatch_step
		cv.draw_rect(br, Color(tone, 0.65), false, 1.0)

	# Wall-jump climbing faces.
	for wm in cfg.get("wall_marks", []):
		var wx: float = origin.x + float(wm[0]) * zoom.x
		var y0: float = origin.y + float(wm[1]) * zoom.y
		var y1: float = origin.y + float(wm[2]) * zoom.y
		cv.draw_line(Vector2(wx, y0), Vector2(wx, y1), Color("fff0c8c0"), 1.8)

	# Breakable secret cracked walls.
	if game.secret:
		for bw in game.secret.breaks:
			var w_rect: Rect2 = bw.rect
			var br := Rect2(origin + w_rect.position * zoom, w_rect.size * zoom)
			if bw.broken:
				cv.draw_rect(br, Color(ICE, 0.35), false, 0.9)
			else:
				cv.draw_rect(br, Color("4d3629"))
				cv.draw_rect(br, GOLD, false, 1.2)
				cv.draw_line(br.position + Vector2(2, 2), br.end - Vector2(2, 2), GOLD, 1.2)

	# Platforms, fragile decks, stairs & dynamic bridges.
	for d in game.stage.deck_bounds:
		var pos := origin + Vector2(float(d[0]), float(d[1])) * zoom
		var col := CRIMSON if d[0] in cfg.get("fragile", []) else tone
		cv.draw_rect(Rect2(pos, Vector2(float(d[2]) * zoom.x, 2.8)), col)
	for route in game.stage.paths:
		cv.draw_line(origin + route[0] * zoom, origin + route[1] * zoom, ICE, 1.8)
	if game.ground:
		for ramp in game.ground.walkways:
			cv.draw_line(origin + ramp[0] * zoom, origin + ramp[1] * zoom, GOLD, 2.2)

	# Arena bounds bracket if room has boss/waves.
	if cfg.has("waves"):
		var ab: Vector2 = Rooms.arena_bounds(id)
		var ax0 := origin.x + ab.x * zoom.x
		var ax1 := origin.x + ab.y * zoom.x
		var ay := origin.y + float(Rooms.floor_y(id, (ab.x + ab.y) * 0.5)) * zoom.y + 4.0
		cv.draw_line(Vector2(ax0, ay), Vector2(ax1, ay), Color(CRIMSON, 0.72), 2.0)

	# Checkpoints, gifts, secret caches.
	if cfg.has("balcony"):
		var landing := origin + Vector2(float(cfg.balcony[0]), float(cfg.balcony[1])) * zoom
		_diamond(cv, landing.x, landing.y - 7.0, 4.2, ICE)
	if id == "1A" and game.trail and not game.trail.done:
		var cache := origin + Vector2(game.trail.CACHE) * zoom
		_diamond(cv, cache.x, cache.y - 10.0, 4.0, GOLD)
	if cfg.has("cp"):
		var cp_y := origin.y + float(Rooms.floor_y(id, cfg.cp)) * zoom.y
		_diamond(cv, origin.x + float(cfg.cp) * zoom.x, cp_y - 7.0, 4.2, ICE)
	if game.can_pick():
		var g := origin + Vector2(float(cfg.gift[0]), float(cfg.gift[1])) * zoom
		_diamond(cv, g.x, g.y - 8.0, 4.5, GOLD)
	if game.secret:
		for c in game.secret.caches:
			if not c.taken:
				var cp_pos: Vector2 = origin + c.pos * zoom
				_diamond(cv, cp_pos.x, cp_pos.y - 7.0, 3.6, GOLD)
	if game.jades and game.jades.has_uncollected():
		var j_pos: Vector2 = origin + game.jades.shrine_pos() * zoom
		cv.draw_arc(j_pos - Vector2(0, 8), 5.6, 0.0, TAU, 16, Color(JADE_GREEN, 0.55), 0.9, true)
		_diamond(cv, j_pos.x, j_pos.y - 8.0, 4.0, JADE_GREEN)
	if cfg.has("note") and not game.tell("note" + id):
		var n_pos: Vector2 = origin + Vector2(float(cfg.note[0]), float(cfg.note[1])) * zoom
		cv.draw_rect(Rect2(n_pos.x - 3.5, n_pos.y - 10.0, 7.0, 5.0), Color("16121ce8"))
		cv.draw_rect(Rect2(n_pos.x - 2.5, n_pos.y - 9.0, 5.0, 3.0), PALE)
	if game.npcs and is_instance_valid(game.npcs.npc_sprite):
		var npc_p: Vector2 = origin + game.npcs.npc_pos * zoom - Vector2(0, 8)
		cv.draw_circle(npc_p, 4.4, Color("0a1222"))
		cv.draw_circle(npc_p, 2.8, Color("ffe8a8"))
		cv.label(game.npcs.npc_name, npc_p.x, npc_p.y - 7.0, 7, Color("ffe8a8"), 64)
	if Shortcuts.GATES.has(id):
		var gs: Array = Shortcuts.GATES[id]
		var g_top: Vector2 = origin + Vector2(float(gs[0]), float(gs[1]) - float(gs[2])) * zoom
		var g_bot: Vector2 = origin + Vector2(float(gs[0]), float(gs[1])) * zoom
		var g_unlocked: bool = game.tell("sc_gate_" + id) or game.tour
		var g_col: Color = ICE if g_unlocked else CRIMSON
		cv.draw_line(g_top, g_bot, g_col, 2.4)
		var bolt_y := lerpf(g_top.y, g_bot.y, 0.52)
		cv.draw_line(Vector2(g_top.x, bolt_y), Vector2(g_top.x + float(gs[3]) * 5.0, bolt_y), JADE_GREEN if not g_unlocked else ICE, 1.6)
		cv.label("Chốt" if not g_unlocked else "Mở", g_top.x, g_top.y - 4.0, 7, g_col, 32)

	# Clickable exit badges right on the blueprint (keyed uniquely per port so dual-port rooms like 1C->1B keep both badges interactive)!
	var dests := PackedStringArray()
	for p_idx in cfg.ports.size():
		var p: Array = cfg.ports[p_idx]
		var target_id: String = p[2]
		var exit_key := "%d:%s" % [p_idx, target_id]
		var at := origin + Vector2(float(p[0]), float(p[1])) * zoom
		var is_open: bool = game.unlocked(p)
		var is_hot: bool = hovered_exit == exit_key
		var col := GOLD if is_hot else (ICE if is_open else CRIMSON)
		cv.draw_line(at, at - Vector2(0, 10), col, 1.6)
		var badge := Rect2(at - Vector2(11.5, 24), Vector2(23, 14))
		cv.draw_rect(badge, Color("26354e") if is_hot else Color("0d1526"))
		cv.draw_rect(badge, col, false, 1.3 if is_hot else 0.9)
		cv.label(target_id, at.x, at.y - 13.5, 9, WHITE if is_hot else col, 22)
		exit_rects[exit_key] = badge
		var entry := "%s %s" % [target_id, Rooms.NAMES[target_id]]
		if not dests.has(entry):
			dests.append(entry)

	# Pulsing hero marker.
	var hero: Vector2 = origin + game.actor.position * zoom - Vector2(0, 5)
	cv.draw_circle(hero, 6.5, Color("0a1222"))
	_diamond(cv, hero.x, hero.y, 4.0, GOLD)
	cv.draw_arc(hero, 8.8 + sin(time * 4.5) * 1.3, 0.0, TAU, 24, Color(GOLD, 0.72), 1.0, true)

	# Bottom legend + clickable neighbor summary.
	cv.label("Lối nối (Click mã phòng trên bản đồ để đi ngay):   " + "   ·   ".join(dests), 320, 300, 10, WHITE, 606)
	cv.label("◆ Vị trí (Vàng)  ·  ◆ Đèn nghỉ (Xanh)  ·  ● NPC (Ngà)  ·  ◆ Ngọc Bội (Lục)  ·  ║ Cổng chốt tắt  ·  ▌ Vách nứt / Leo", 320, 326, 8, MUTED, 606)
	cv.label(ROOM_SUBTITLES.get(id, ""), 320, 342, 9, ICE, 606)


const RELIC_META := [
	["1A", "cache_1A", "Đá Mài Cổ", "Sức chém +2 (Rèn thêm tại Lính Gác 1B)", "Đá mài của thợ rèn làng. Vết mòn còn mới, như ai đó mài dao tới tận đêm cuối."],
	["1B", "cache_1B", "Bùa Trấn Hồn", "Thể lực tối đa +10", "Bùa dán cửa nhà. Không ai trong nhà kịp dùng tới."],
	["1C", "cache_1C", "Bình Linh Khí Cổ", "Tụ khí hồi máu +5", "Bình của lính trạm gác. Nắp còn vết răng cắn."],
	["1E", "cache_1E", "Đá Mài Cổ", "Sức chém +2 (Rèn thêm tại Lính Gác 1B)", "Giấu dưới đống rơm trong hầm. Người giấu chắc định quay lại lấy."],
	["2A", "cache_2A", "Thánh Tích Đền Cổ", "Thể lực tối đa +10", "Xương ngón tay của một vị sư đời trước, từng được rước mỗi mùa lễ. Giờ không ai rước nữa."],
	["2C", "cache_2C", "Chuông Cộng Hưởng", "Kiếm Khí mạnh hơn +5", "Chuông nhỏ cỡ lòng bàn tay, đúc cùng mẻ với ba chuông lớn trong hầm."],
	["2D", "cache_2D", "Suối Trấn Hồn", "Hồi đầy Máu & Linh lực", "Nước giếng sau Chính điện, nơi duy nhất chuông không vọng tới."],
	["2F", "cache_2F", "Đá Mài Cổ", "Sức chém +2 (Rèn thêm tại Lính Gác 1B)", "Nằm dưới chân tháp chuông, phủ một lớp bụi đồng."]
]

static func relic_slot_rect(idx: int) -> Rect2:
	var col_i := idx % 2
	var row_i := int(idx / 2)
	return Rect2(331.0 + float(col_i) * 144.0, 73.0 + float(row_i) * 28.0, 140.0, 24.0)

static func jade_slot_rect(idx: int) -> Rect2:
	var col_i := idx % 2
	var row_i := int(idx / 2)
	return Rect2(18.0 + float(col_i) * 306.0, 100.0 + float(row_i) * 64.0, 298.0, 59.0)

static func shop_slot_rect(idx: int) -> Rect2:
	var col_i := idx % 3
	var row_i := int(idx / 3)
	return Rect2(18.0 + float(col_i) * 204.0, 100.0 + float(row_i) * 64.0, 196.0, 59.0)

static func _wrap_text(font: Font, text: String, sz: int, max_w: float) -> PackedStringArray:
	var words := text.split(" ", false)
	var out := PackedStringArray()
	var cur := ""
	for w in words:
		var cand := w if cur.is_empty() else (cur + " " + w)
		if not cur.is_empty() and font.get_string_size(cand, HORIZONTAL_ALIGNMENT_LEFT, -1, sz).x > max_w:
			out.append(cur)
			cur = w
		else:
			cur = cand
	if not cur.is_empty():
		out.append(cur)
	return out

static func draw_codex_panel(cv: Control, game, time: float, font: Font, display: Font, hovered_btn: String, _btn_codex: Rect2, btn_tab: Rect2, btn_close: Rect2, btn_comfort: Rect2, codex_page: int = 0, selected_relic: int = 0, hovered_relic: int = -1, btn_page_martial: Rect2 = Rect2(132, 13, 74, 21), btn_page_journal: Rect2 = Rect2(356, 13, 74, 21), btn_page_jades: Rect2 = Rect2(210, 13, 68, 21), selected_jade: int = 0, hovered_jade: int = -1, jade_notice: String = "", btn_page_shop: Rect2 = Rect2(282, 13, 70, 21), selected_shop: int = 0, hovered_shop: int = -1, shop_notice: String = "") -> void:
	cv.draw_rect(Rect2(0, 0, 640, 360), Color("090d17f7"))
	_bezel(cv, Rect2(8, 7, 624, 346), Color("0e1320f0"), BRASS_DIM, true)

	cv._lettering("HỒ SƠ (DEMO)", 20, 28, 14, GOLD, display, false)
	draw_pill(cv, btn_page_martial, "Võ học", codex_page == 0, hovered_btn == "page_martial", font)
	draw_pill(cv, btn_page_jades, "Ngọc Bội", codex_page == 1, hovered_btn == "page_jades", font)
	draw_pill(cv, btn_page_journal, "Điều tra", codex_page == 3, hovered_btn == "page_journal", font)
	draw_pill(cv, btn_tab, "Tab  Địa hình", false, hovered_btn == "tab", font)
	draw_pill(cv, btn_close, "M / Esc  Đóng", false, hovered_btn == "close", font)
	cv.draw_line(Vector2(16, 39), Vector2(624, 39), Color(BRASS, 0.35), 0.8)

	var a = game.actor
	if codex_page == 1:
		_draw_jades_page(cv, game, time, font, display, selected_jade, hovered_jade, jade_notice)
	elif codex_page == 3:
		_draw_investigation_page(cv, game, time, font, display, selected_relic, hovered_relic)
	else:
		# Left Panel: Swordsmanship & 5 Dual-Purpose Unlockable Skills
		var left_box := Rect2(18, 45, 294, 263)
		_bezel(cv, left_box, Color("111828eb"), BRASS_DIM, false)
		cv._lettering("VÕ HỌC CẬN VỆ HOÀNG GIA", 28, 62, 11, GOLD, display, false)
		cv.draw_line(Vector2(26, 67), Vector2(302, 67), Color(BRASS, 0.32), 0.75)

		var basics := [
			["J / W+J / S+J", "Combo 3 nhát · Chém lên · Pogo bật nảy"],
			["L / Giữ L", "Đỡ đòn chuẩn (+20 LL) · Phản đòn đỏ"],
			["Q  ·  Giữ R", "Kiếm Khí (25 LL) · Tụ khí hồi máu (33 LL)"]
		]
		for bi in basics.size():
			var by := 82.0 + bi * 15.0
			cv.label(basics[bi][0], 28, by, 8, ICE)
			cv.label(basics[bi][1], 106, by, 8, PALE)

		cv.draw_line(Vector2(26, 119), Vector2(302, 119), Color(BRASS, 0.24), 0.7)
		var skills := [
			["E  Phá Ấn", a.can_seal_break, "Đâm vỡ khiên & Cận vệ · Mở cổng phong ấn", "Hạ Đao Phủ tại Trạm gác (1C)"],
			["Q  Hồi Âm Kiếm Khí", a.can_echo_wave, "Chém tan cầu phép · Rung chuông từ xa", "Giải đố ba chuông tại Hầm mộ (2C)"],
			["Shift  Lướt Tàn Ảnh", (a.can_air_dash and not game.tour) or game.tell("clear2D") or game.review_unlocked, "Lướt trên không · Xuyên Rào Nghi Lễ tím", "Hạ Chủ Đền tại Chính điện (2D)"],
			["S+E  Trọng Kích", a.can_heavy_slam, "25 LL nện choáng địch · Phá sàn đá mục", "Di hài Đội trưởng tại Khu thành đổ (3B)"],
			["I  Tuyệt Kỹ Cận Vệ", a.can_ultimate, "100 LL lướt trảm & kích nổ nội thương", "Đấu trường đồng đội tại Sân trong (3C)"]
		]
		for si in skills.size():
			var sy := 134.0 + si * 34.0
			var sk: Array = skills[si]
			var unlocked_sk: bool = bool(sk[1])
			var row_r := Rect2(25, sy - 11, 280, 30)
			cv.draw_rect(row_r, Color("172838d8") if unlocked_sk else Color("121724c0"))
			cv.draw_rect(row_r, Color(ICE if unlocked_sk else Color("3b465c"), 0.55), false, 0.8)
			_diamond(cv, 34, sy + 4, 2.8, ICE if unlocked_sk else Color("485268"))
			cv.label(String(sk[0]), 43, sy + 1, 9, GOLD if unlocked_sk else MUTED)
			var tag_txt := "ĐÃ MỞ" if unlocked_sk else "CHƯA MỞ"
			cv.label(tag_txt, 260, sy + 1, 8, ICE if unlocked_sk else Color("7e8a9c"))
			cv.label(String(sk[2] if unlocked_sk else sk[3]), 43, sy + 13, 8, WHITE if unlocked_sk else Color("8593a6"))

		# Right Panel: Đốm Lửa Xanh + 3 Ấn Ký Sự Thật + Whetstone Forging
		var right_box := Rect2(322, 45, 300, 263)
		_bezel(cv, right_box, Color("111828eb"), BRASS_DIM, false)
		var wf := int(floor(time * 10.5)) % 8
		cv.draw_texture_rect_region(WISP_SHEET, Rect2(Vector2(329, 46), Vector2(20, 23)), Rect2(wf * 24.0, 0.0, 24.0, 28.0))
		cv._lettering("ẤN KÝ SỰ THẬT — DEMO (%d / 2)" % game.marks(), 352, 62, 10, GOLD, display, false)
		cv.draw_line(Vector2(330, 67), Vector2(614, 67), Color(BRASS, 0.32), 0.75)

		var seal_Meta := [
			["1E", "Ấn Ký I · Hầm bí mật (Làng)", "\"Phong tỏa ngoại ô từ đêm nay. Ai hỏi thì nói làng có dịch. Người thì chở lên đền cổ, đủ số mới thôi.\""],
			["2F", "Ấn Ký II · Tháp chuông (Đền cổ)", "\"Chuông phải ngân đủ ba hồi mỗi đêm. Thiếu một hồi, ông tự lên kinh mà giải thích.\""]
		]
		for mi in seal_Meta.size():
			var my := 83.0 + mi * 50.0
			var sm: Array = seal_Meta[mi]
			var got: bool = game.tell("gift" + String(sm[0]))
			var sr := Rect2(330, my - 11, 284, 46)
			cv.draw_rect(sr, Color("1a2436e0") if got else Color("121622c8"))
			cv.draw_rect(sr, Color(GOLD if got else Color("3e465c"), 0.58), false, 0.85)
			cv.draw_texture_rect(TRUTH_SEAL_TEX, Rect2(Vector2(338, my - 1), Vector2(12, 18)), false, Color("b8fff8") if got else Color("383c4e"))
			cv.label(String(sm[1]), 356, my + 1, 9, GOLD if got else MUTED)
			if got:
				var qlines := _wrap_text(font, String(sm[2]), 8, 252.0)
				for qi in mini(2, qlines.size()):
					cv.label(qlines[qi], 356, my + 14 + qi * 12, 8, PALE)
			else:
				cv.label("Chưa thu thập  ·  Đốm Lửa Xanh sẽ cháy vàng khi ở gần.", 356, my + 16, 8, Color("7d8a9e"))

		# Ancient Whetstone & Vitals Summary inside Right Panel bottom (y = 232..302)
		cv.draw_line(Vector2(330, 232), Vector2(614, 232), Color(BRASS, 0.26), 0.7)
		var stones_found := 0
		for wk in ["cache_1A", "cache_1E", "cache_2F"]:
			if game.tell(wk): stones_found += 1
		var forged_n := int(game.flags.get("forged_stones", 0))
		cv.draw_texture_rect(WHETSTONE_TEX, Rect2(Vector2(334, 242), Vector2(22, 14)), false)
		cv.label("Đá Mài Cổ: %d / 3 đã nhặt   ·   Đã rèn tại Lính Gác (1B): %d" % [stones_found, forged_n], 362, 253, 8, WHITE)
		cv.label("Thể lực tối đa: %d   ·   Linh lực tối đa: %d   ·   Sức chém: +%d" % [int(a.max_hp), int(a.max_qi), int(roundf(a.attack_power_bonus))], 334, 273, 8, ICE)
		cv.label("Hạ Chủ Đền Biến Chất (2D) để hoàn thành Bản Demo 75%", 334, 292, 8, GOLD)

	# Bottom Footer Bar + Accessibility Shake/Flash Comfort Toggle ([H])
	var fbar := Rect2(18, 314, 604, 30)
	cv.draw_rect(fbar, Color("131a29f0"))
	cv.draw_rect(fbar, Color(BRASS, 0.48), false, 0.85)
	var foot_hint := "A / D: Chuyển mục   ·   Click Ngọc hoặc nhấn Enter / F để gắn & tháo tại Đèn" if codex_page == 1 else ("A / D: Chuyển mục   ·   Rê chuột vào Di vật để đọc mô tả" if codex_page == 3 else "A / D: Mở Ngọc Bội & Điều tra   ·   Chuột Trái/Phải: Chém/Đỡ")
	cv.label(foot_hint, 28, 332, 8, PALE)
	var hf := cv.get_node_or_null("/root/HitFeel")
	var comfort_txt: String = String(hf.comfort_label()) if (hf != null and hf.has_method("comfort_label")) else "100%"
	var comfort_dim: bool = (hf != null and "shake_scale" in hf and float(hf.shake_scale) < 0.9)
	draw_pill(cv, btn_comfort, "H  Rung & Chớp: " + comfort_txt, comfort_dim, hovered_btn == "comfort", font)


static func _draw_investigation_page(cv: Control, game, _time: float, font: Font, display: Font, selected_relic: int, hovered_relic: int) -> void:
	# Left Panel: Sổ Điều Tra 3 Lớp (3 Investigation Questions from cot_truyen_v3.md Section 4)
	var left_box := Rect2(18, 45, 298, 263)
	_bezel(cv, left_box, Color("111828eb"), BRASS_DIM, false)
	cv._lettering("SỔ ĐIỀU TRA BA LỚP", 28, 62, 11, GOLD, display, false)
	cv.draw_line(Vector2(26, 67), Vector2(308, 67), Color(BRASS, 0.32), 0.75)

	var layers := [
		{
			"q": "1. Người trong làng đi đâu?",
			"clues": [
				["Ghi chép 1B", game.tell("note1B")],
				["Ghi chép 1D", game.tell("note1D")],
				["Lính Gác", int(game.flags.get("npc_talk_1B", 0)) > 0],
				["Ấn Ký I", game.tell("gift1E")]
			],
			"ans": "\"Không có dịch nào cả. Họ bị chở lên đền cổ theo lệnh kinh thành.\"",
			"wait": "Chưa rõ  ·  Hãy dò thêm manh mối tại Làng ven thành và hầm sâu."
		},
		{
			"q": "2. Ai đứng sau đền cổ?",
			"clues": [
				["2C", game.tell("note2C")],
				["2D", game.tell("note2D")],
				["Sư Thầy", int(game.flags.get("npc_talk_2A", 0)) > 0],
				["Dấu Chủ Đền", game.tell("clear2D")],
				["Ấn Ký II", game.tell("gift2F")]
			],
			"ans": "\"Chủ Đền chỉ làm theo lệnh. Sinh khí được gửi về kinh thành.\"",
			"wait": "Chưa rõ  ·  Hãy hỏi chuyện, đọc thư từ và kiểm tra Tháp chuông."
		},
		{
			"q": "3. Tất cả để làm gì?  (Bản hoàn chỉnh)",
			"clues": [],
			"ans": "Mở khóa tại Chương III — Kinh Thành Đổ Nát (bản 100%).",
			"wait": "Chương III đang phát triển · Sẽ giải đáp trọn vẹn ở bản hoàn chỉnh."
		}
	]

	for li in layers.size():
		var ld: Dictionary = layers[li]
		var cy := 73.0 + float(li) * 78.0
		var clist: Array = ld.clues
		var found_n := 0
		var parts := PackedStringArray()
		for c_item in clist:
			var ok := bool(c_item[1])
			if ok:
				found_n += 1
			parts.append(("%s %s" % ["◆" if ok else "◇", String(c_item[0])]))
		var solved := (not clist.is_empty() and found_n == clist.size())
		var card := Rect2(25, cy, 284, 72)
		cv.draw_rect(card, Color("1a2738e4") if solved else Color("121724c8"))
		cv.draw_rect(card, Color(GOLD if solved else Color("3e485e"), 0.58), false, 0.85)
		cv.label(String(ld.q), 33, cy + 14, 9, GOLD if solved else WHITE)
		var count_str := "ĐÃ RÕ (%d/%d)" % [found_n, clist.size()] if solved else "%d / %d manh mối" % [found_n, clist.size()]
		var cw := font.get_string_size(count_str, HORIZONTAL_ALIGNMENT_LEFT, -1, 8).x
		cv.label(count_str, 302.0 - cw, cy + 14, 8, ICE if solved else MUTED)
		cv.label("  ·  ".join(parts), 33, cy + 28, 7, ICE if solved else Color("94a5b8"))
		cv.draw_line(Vector2(33, cy + 34), Vector2(301, cy + 34), Color(BRASS, 0.20), 0.6)
		var body_txt := String(ld.ans) if solved else String(ld.wait)
		var wlines := _wrap_text(font, body_txt, 8, 268.0)
		for wi in mini(2, wlines.size()):
			cv.label(wlines[wi], 33, cy + 48 + wi * 13, 8, PALE if solved else Color("7c8b9e"))

	# Right Panel: 10 Secret Relics & Item Lore (cot_truyen_v3.md Section 3 - Vật phẩm bí mật)
	var right_box := Rect2(324, 45, 298, 263)
	_bezel(cv, right_box, Color("111828eb"), BRASS_DIM, false)
	var total_relics := 0
	for rm in RELIC_META:
		if game.tell(String(rm[1])):
			total_relics += 1
	cv._lettering("DI VẬT BÍ MẬT  (%d / 10)" % total_relics, 334, 62, 11, GOLD, display, false)
	cv.draw_line(Vector2(332, 67), Vector2(614, 67), Color(BRASS, 0.32), 0.75)

	var sel_idx := clampi(selected_relic, 0, RELIC_META.size() - 1)
	for ri in RELIC_META.size():
		var rm: Array = RELIC_META[ri]
		var got_r: bool = game.tell(String(rm[1]))
		var is_sel: bool = (ri == sel_idx)
		var is_hot: bool = (ri == hovered_relic)
		var sr := relic_slot_rect(ri)
		var bg := Color("22354ae8") if (is_sel or is_hot) else (Color("172334d8") if got_r else Color("111622c0"))
		var bd := GOLD if (is_sel or is_hot) else (ICE if got_r else Color("384256"))
		cv.draw_rect(sr, bg)
		cv.draw_rect(sr, Color(bd, 0.75 if (is_sel or is_hot or got_r) else 0.45), false, 1.1 if is_sel else 0.8)
		_diamond(cv, sr.position.x + 8.0, sr.position.y + 11.0, 2.5, GOLD if is_sel else (ICE if got_r else Color("4a5468")))
		var slot_txt := "%s · %s" % [String(rm[0]), String(rm[2]) if got_r else "Chưa tìm thấy"]
		cv.label(slot_txt, sr.position.x + 16.0, sr.position.y + 14.0, 8, WHITE if (got_r and is_sel) else (PALE if got_r else Color("6f7c90")))

	# Dedicated Lore Box at bottom of Right Panel (Rect2(331, 201, 284, 100))
	var lore_box := Rect2(331, 201, 284, 100)
	cv.draw_rect(lore_box, Color("0d1320f2"))
	cv.draw_rect(lore_box, Color(BRASS, 0.55), false, 0.9)
	var cur_rm: Array = RELIC_META[sel_idx]
	var cur_room: String = String(cur_rm[0])
	var cur_got: bool = game.tell(String(cur_rm[1]))
	if cur_got:
		cv.label("%s  ·  %s (%s)" % [String(cur_rm[2]), Rooms.NAMES[cur_room], cur_room], 340, 217, 9, GOLD)
		cv.label(String(cur_rm[3]), 340, 231, 8, ICE)
		cv.draw_line(Vector2(339, 237), Vector2(607, 237), Color(BRASS, 0.25), 0.65)
		var llines := _wrap_text(font, "\"" + String(cur_rm[4]) + "\"", 8, 266.0)
		for li2 in mini(3, llines.size()):
			cv.label(llines[li2], 340, 252 + li2 * 14, 8, PALE)
	else:
		cv.label("Dấu vết ẩn tại %s (%s)" % [Rooms.NAMES[cur_room], cur_room], 340, 219, 9, MUTED)
		cv.draw_line(Vector2(339, 227), Vector2(607, 227), Color(BRASS, 0.20), 0.65)
		cv.label("Chưa thu thập di vật này.", 340, 245, 8, Color("8492a6"))
		cv.label("Tìm sau vách nứt, gác canh hoặc ngách khuất trong phòng.", 340, 260, 8, Color("768498"))
		cv.label("Đốm Lửa Xanh sẽ chuyển sắc vàng ấm khi đứng gần.", 340, 275, 8, Color(GOLD, 0.78))


static func _draw_jades_page(cv: Control, game, time: float, font: Font, display: Font, selected_jade: int, hovered_jade: int, jade_notice: String) -> void:
	var cap := Jades.max_slots(game)
	var eq := Jades.equipped_list(game)
	var found_n := Jades.collected_count(game)
	var swappable := Jades.can_swap(game)

	# 1. Top Soul-Lamp Jade Socket Tray (Rect2(18, 44, 604, 50))
	var tray_box := Rect2(18, 44, 604, 50)
	_bezel(cv, tray_box, Color("101926f0"), Color(JADE_GREEN if swappable else BRASS, 0.55), false)
	cv._lettering("KHAY NGỌC ĐÈN TRẤN HỒN", 28, 61, 11, GOLD, display, false)
	cv.label("Đã gắn: %d / %d ô   ·   Đã tìm: %d / 4 Ngọc Bội" % [eq.size(), cap, found_n], 28, 75, 8, WHITE)
	var slot_sub := "Đã mở tối đa 4 ô Ngọc Bội" if cap >= 4 else "Thắp đủ 3 Đèn Trấn Hồn (1B, 2A, 2D) để mở ô thứ 4"
	cv.label(slot_sub, 28, 87, 8, JADE_GREEN if cap >= 4 else MUTED)

	for si in 4:
		var sr := Rect2(284.0 + float(si) * 40.0, 50.0, 34.0, 38.0)
		var unlocked_slot := (si < cap)
		var has_j := (si < eq.size())
		cv.draw_rect(sr, Color("152c2be8") if has_j else (Color("111827e0") if unlocked_slot else Color("0d111bc8")))
		cv.draw_rect(sr, JADE_GREEN if has_j else (BRASS_DIM if unlocked_slot else Color("343c4e")), false, 1.2 if has_j else 0.8)
		if has_j:
			var pulse := 0.88 + 0.12 * sin(time * 3.2 + float(si))
			cv.draw_texture_rect(JADE_TEX, Rect2(sr.position + Vector2(7.0, 7.0), Vector2(20.0, 24.0)), false, Color(pulse, 1.0, pulse, 1.0))
		elif unlocked_slot:
			_diamond(cv, sr.position.x + 17.0, sr.position.y + 19.0, 4.0, Color(JADE_GREEN, 0.25))
		else:
			var c := sr.get_center()
			cv.draw_line(c - Vector2(4, 4), c + Vector2(4, 4), Color("525c72"), 1.0)
			cv.draw_line(c - Vector2(-4, 4), c + Vector2(-4, 4), Color("525c72"), 1.0)

	var state_box := Rect2(452, 50, 162, 38)
	cv.draw_rect(state_box, Color("142b29e0") if swappable else Color("1c1824e0"))
	cv.draw_rect(state_box, Color(JADE_GREEN if swappable else BRASS, 0.65), false, 0.9)
	if not jade_notice.is_empty():
		var nlines := _wrap_text(font, jade_notice, 8, 150.0)
		for ni in mini(2, nlines.size()):
			cv.label(nlines[ni], 533, 64 + ni * 13, 8, GOLD, 152)
	elif swappable:
		cv.label("ĐANG Ở ĐÈN TRẤN HỒN", 533, 64, 8, JADE_GREEN, 152)
		cv.label("Click Ngọc để gắn / tháo", 533, 78, 8, WHITE, 152)
	else:
		cv.label("NGOÀI ĐÈN TRẤN HỒN", 533, 64, 8, GOLD, 152)
		cv.label("Nghỉ tại Đèn để đổi Ngọc", 533, 78, 8, MUTED, 152)

	# 2. 3 x 2 Interactive Jade Cards (y = 100..223)
	var sel_idx := clampi(selected_jade, 0, Jades.CATALOG.size() - 1)
	for ji in Jades.CATALOG.size():
		var item: Dictionary = Jades.CATALOG[ji]
		var jid := String(item.id)
		var got: bool = game.tell("jade_" + jid)
		var is_eq: bool = eq.has(jid)
		var is_sel := (ji == sel_idx)
		var is_hot := (ji == hovered_jade)
		var cr := jade_slot_rect(ji)
		var bg := Color("193635eb") if is_eq else (Color("1a293de8") if (got and (is_sel or is_hot)) else (Color("141f30dc") if got else Color("101521c8")))
		var bd := GOLD if (is_sel or is_hot) else (JADE_GREEN if is_eq else (ICE if got else Color("384256")))
		cv.draw_rect(cr, bg)
		cv.draw_rect(cr, Color(bd, 0.88 if (is_sel or is_hot or is_eq) else 0.52), false, 1.3 if (is_sel or is_hot or is_eq) else 0.85)
		var icon_tint := Color.WHITE if got else Color(0.14, 0.18, 0.25, 0.85)
		cv.draw_texture_rect(JADE_TEX, Rect2(cr.position + Vector2(8.0, 9.0), Vector2(20.0, 24.0)), false, icon_tint)
		var title_txt := String(item.name) if got else "Ngọc Bội Bí Ẩn"
		cv.label(title_txt, cr.position.x + 34.0, cr.position.y + 16.0, 9, GOLD if (got and is_sel) else (WHITE if got else Color("77849a")))
		var badge_txt := "ĐANG GẮN" if is_eq else ("ĐÃ NHẶT" if got else String(item.room))
		var badge_col := JADE_GREEN if is_eq else (ICE if got else MUTED)
		var bw := font.get_string_size(badge_txt, HORIZONTAL_ALIGNMENT_LEFT, -1, 7).x
		cv.label(badge_txt, cr.end.x - bw - 7.0, cr.position.y + 15.0, 7, badge_col)
		var sub_txt := String(item.effect) if got else ("Ẩn tại tầng cao / cánh sâu %s (%s)" % [Rooms.NAMES[String(item.room)], String(item.room)])
		var slines := _wrap_text(font, sub_txt, 8, 152.0)
		for li in mini(2, slines.size()):
			cv.label(slines[li], cr.position.x + 34.0, cr.position.y + 31.0 + float(li) * 12.5, 8, PALE if got else Color("6c7a8e"))

	# 3. Bottom Detailed Jade Lore & Effect Box (Rect2(18, 231, 604, 77))
	var lore_box := Rect2(18, 231, 604, 77)
	_bezel(cv, lore_box, Color("0e1522f2"), Color(BRASS, 0.52), false)
	var cur: Dictionary = Jades.CATALOG[sel_idx]
	var cur_id := String(cur.id)
	var cur_room := String(cur.room)
	var cur_got: bool = game.tell("jade_" + cur_id)
	var cur_eq: bool = eq.has(cur_id)
	cv.draw_texture_rect(JADE_TEX, Rect2(Vector2(30.0, 245.0), Vector2(25.0, 30.0)), false, Color.WHITE if cur_got else Color(0.16, 0.20, 0.28, 0.9))
	if cur_got:
		cv.label("%s   ·   %s (%s)" % [String(cur.name), Rooms.NAMES[cur_room], cur_room], 66, 249, 10, GOLD)
		var act_hint := "[Click / Enter: Tháo khỏi Khay]" if (cur_eq and swappable) else ("[Click / Enter: Gắn vào Khay]" if swappable else ("Đang phát huy hiệu lực" if cur_eq else "Đến Đèn Trấn Hồn để gắn"))
		var aw := font.get_string_size(act_hint, HORIZONTAL_ALIGNMENT_LEFT, -1, 8).x
		cv.label(act_hint, 610.0 - aw, 249, 8, JADE_GREEN if (cur_eq or swappable) else MUTED)
		cv.label("Hiệu ứng:  " + String(cur.effect), 66, 266, 8, JADE_GREEN)
		cv.draw_line(Vector2(66, 273), Vector2(610, 273), Color(BRASS, 0.24), 0.65)
		var syn_info := Jades.partner_synergy_for(cur_id)
		var active_syns := Jades.active_synergies(game)
		if not syn_info.is_empty():
			var syn_on := active_syns.any(func(s): return String(s.id) == String(syn_info.id))
			var syn_col := GOLD if syn_on else MUTED
			var syn_tag := "❖ CỘNG HƯỞNG ĐANG BẬT: " if syn_on else "◇ Cộng hưởng cặp Ngọc: "
			cv.label("%s%s  —  %s" % [syn_tag, String(syn_info.name), String(syn_info.effect)], 66, 286, 8, syn_col)
			cv.label("\"" + String(cur.lore) + "\"", 66, 300, 7, PALE)
		else:
			cv.label("\"" + String(cur.lore) + "\"", 66, 290, 8, PALE)
	else:
		cv.label("Ngọc Bội chưa thu thập   ·   Khu vực %s (%s)" % [Rooms.NAMES[cur_room], cur_room], 66, 250, 10, MUTED)
		cv.draw_line(Vector2(66, 258), Vector2(610, 258), Color(BRASS, 0.20), 0.65)
		cv.label("Tìm trên hành lang tầng cao hoặc cánh sâu phía đông của phòng — Đốm Lửa Xanh sẽ cháy vàng khi đến gần.", 66, 276, 8, Color("8896aa"))
		cv.label("Mở chốt cổng sắt một chiều sau lưng để tạo đường tắt quay nhanh về Đèn Trấn Hồn gắn Ngọc.", 66, 293, 8, Color(GOLD, 0.80))


static func _draw_shop_page(cv: Control, game, _time: float, font: Font, display: Font, selected_shop: int, hovered_shop: int, shop_notice: String) -> void:
	var bal: int = Economy.shards(game)
	var pot_n: int = Economy.potions(game)
	var inc_n: int = Economy.incense(game)
	var aeg_n: int = Economy.aegis(game)
	var stl_n: int = Economy.item_count(game, "steel")

	# 1. Top Merchant & Treasury Header (Rect2(18, 44, 604, 50))
	var top_box := Rect2(18, 44, 604, 50)
	_bezel(cv, top_box, Color("111928f0"), Color(GOLD, 0.55), false)
	cv._lettering("TIỆM RÈN & LINH VẬT TRẤN HỒN", 28, 61, 11, GOLD, display, false)
	cv.label("Hành trang:  Linh Dược %d/5  ·  Trầm Hương %d/3  ·  Hộ Tâm Phù %d/2  ·  Rèn Kiếm +%d" % [pot_n, inc_n, aeg_n, stl_n * 2], 28, 76, 8, PALE)
	var note_line := shop_notice if not shop_notice.is_empty() else "Hạ quái vật & phá rương bí mật trên đường đi để thu thập Linh Thạch trao đổi vật phẩm."
	cv.label(note_line, 28, 88, 8, JADE_GREEN if shop_notice.begins_with("Đã mua") else (CRIMSON if shop_notice.begins_with("Cần") else MUTED))

	var purse := Rect2(464, 50, 148, 38)
	cv.draw_rect(purse, Color("172334eb"))
	cv.draw_rect(purse, GOLD, false, 1.1)
	cv.draw_texture_rect(SHARD_TEX, Rect2(Vector2(476, 58), Vector2(16, 20)), false)
	cv.label("LINH THẠCH", 500, 64, 8, MUTED)
	cv._lettering(str(bal), 500, 81, 13, GOLD, display, false)

	# 2. 3 x 2 Store Item Grid (y = 100..223)
	var sel_idx := clampi(selected_shop, 0, Economy.ITEMS.size() - 1)
	for idx in Economy.ITEMS.size():
		var item: Dictionary = Economy.ITEMS[idx]
		var iid := String(item.id)
		var cur: int = Economy.item_count(game, iid)
		var cap: int = int(item.max)
		var cost: int = Economy.item_cost(game, item)
		var maxed := (cur >= cap)
		var afford := (bal >= cost) and not maxed
		var is_sel := (idx == sel_idx)
		var is_hot := (idx == hovered_shop)
		var cr := shop_slot_rect(idx)
		var bg := Color("192f36eb") if maxed else (Color("1e2b42eb") if (is_sel or is_hot) else Color("131c2cdc"))
		var bd := GOLD if (is_sel or is_hot) else (JADE_GREEN if maxed else (ICE if afford else Color("464e62")))
		cv.draw_rect(cr, bg)
		cv.draw_rect(cr, Color(bd, 0.90 if (is_sel or is_hot) else 0.58), false, 1.3 if (is_sel or is_hot) else 0.85)
		var tex: Texture2D = item.icon
		cv.draw_texture_rect(tex, Rect2(cr.position + Vector2(9.0, 10.0), Vector2(20.0, 24.0)), false)
		cv.label(String(item.name), cr.position.x + 35.0, cr.position.y + 16.0, 9, GOLD if is_sel else WHITE)
		var price_txt := "TỐI ĐA" if maxed else ("%d LT" % cost)
		var price_col := JADE_GREEN if maxed else (GOLD if afford else CRIMSON)
		var pw := font.get_string_size(price_txt, HORIZONTAL_ALIGNMENT_LEFT, -1, 8).x
		cv.label(price_txt, cr.end.x - pw - 7.0, cr.position.y + 16.0, 8, price_col)
		cv.label("%s  (%d/%d)" % [String(item.tag), cur, cap], cr.position.x + 35.0, cr.position.y + 30.0, 7, ICE if not maxed else JADE_GREEN)
		var dlines := _wrap_text(font, String(item.desc), 7, 152.0)
		if not dlines.is_empty():
			cv.label(dlines[0], cr.position.x + 35.0, cr.position.y + 44.0, 7, PALE)
		if dlines.size() > 1:
			cv.label(dlines[1], cr.position.x + 35.0, cr.position.y + 54.0, 7, PALE)

	# 3. Bottom Item Inspector & Purchase Action Box (Rect2(18, 231, 604, 77))
	var box := Rect2(18, 231, 604, 77)
	_bezel(cv, box, Color("0e1522f2"), Color(BRASS, 0.55), false)
	var cur_it: Dictionary = Economy.ITEMS[sel_idx]
	var c_id := String(cur_it.id)
	var c_owned: int = Economy.item_count(game, c_id)
	var c_max: int = int(cur_it.max)
	var c_cost: int = Economy.item_cost(game, cur_it)
	var c_maxed := (c_owned >= c_max)
	var c_afford := (bal >= c_cost) and not c_maxed
	cv.draw_texture_rect(cur_it.icon, Rect2(Vector2(30, 245), Vector2(24, 30)), false)
	cv.label("%s   ·   Đang có: %d / %d" % [String(cur_it.name), c_owned, c_max], 66, 250, 10, GOLD)
	var buy_lbl := "ĐÃ ĐẠT TỐI ĐA" if c_maxed else ("[Click / Enter: Mua — %d Linh Thạch]" % c_cost if c_afford else "Thiếu %d Linh Thạch" % (c_cost - bal))
	var bw2 := font.get_string_size(buy_lbl, HORIZONTAL_ALIGNMENT_LEFT, -1, 9).x
	cv.label(buy_lbl, 610.0 - bw2, 250, 9, JADE_GREEN if c_maxed else (GOLD if c_afford else CRIMSON))
	cv.label(String(cur_it.tag), 66, 267, 8, ICE)
	cv.draw_line(Vector2(66, 274), Vector2(610, 274), Color(BRASS, 0.24), 0.65)
	cv.label(String(cur_it.desc), 66, 291, 8, WHITE)
