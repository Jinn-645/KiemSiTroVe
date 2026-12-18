extends Node2D
## Nine Sols-inspired Jade System (Hệ thống 6 Ngọc Bội):
## Hidden in the multi-tier upper galleries & deep wings across the 3 regions.
## Equipped into 3 Jade Slots (4 slots once all 4 Fast-Travel Soul Lamps are lit) while resting at a Đèn Trấn Hồn.

const TEX_JADE := preload("res://assets/props/jade_talisman.png")
const FX := preload("res://scripts/journey/fx.gd")

const CATALOG := [
	{
		"id": "jade_parry",
		"room": "1A",
		"pos": Vector2(3104.0, 48.0),
		"name": "Ngọc Phản Chấn",
		"effect": "Đỡ chuẩn phóng chấn kiếm phản 8 ST + 8 nội thương",
		"lore": "Mảnh ngọc xanh cài chuôi kiếm của đội tuần sơn. Đón đúng lực chém thì trả lại bấy nhiêu."
	},
	{
		"id": "jade_siphon",
		"room": "1B",
		"pos": Vector2(3168.0, 56.0),
		"name": "Ngọc Hồi Huyết",
		"effect": "Chém trúng địch gỡ lại gấp đôi máu vàng nội thương",
		"lore": "Ngọc bội thợ rèn già để lại dưới bệ lò. Lưỡi kiếm còn nóng thì máu chưa kịp lạnh."
	},
	{
		"id": "jade_focus",
		"room": "2C",
		"pos": Vector2(2320.0, 112.0),
		"name": "Ngọc Tĩnh Tâm",
		"effect": "Tụ khí hồi máu (Giữ R) nhanh hơn 35% và hồi thêm +6 máu",
		"lore": "Viên ngọc lạnh như nước giếng sâu, đeo trước ngực giúp nhịp thở không loạn giữa tiếng chuông."
	},
	{
		"id": "jade_shadow",
		"room": "2D",
		"pos": Vector2(2944.0, 0.0),
		"name": "Ngọc Tàn Ảnh",
		"effect": "Lướt né (Shift) xuyên qua địch cắt 6 ST + 10 nội thương",
		"lore": "Ngọc khắc hình bóng trăng dưới thác. Người đã lướt qua, vết kiếm mới hiện."
	}
]

var game
var stage
var actor
var entry: Dictionary = {}
var icon: Sprite2D
var glow: ColorRect
var motes: CPUParticles2D
var hint := ""
var time := 0.0

static func max_slots(g) -> int:
	if g.review_unlocked or (g.tell("fire1B") and g.tell("fire2A") and g.tell("fire2D")):
		return 4
	return 3

static func collected_count(g) -> int:
	var n := 0
	for item in CATALOG:
		if g.tell("jade_" + String(item.id)):
			n += 1
	return n

static func equipped_list(g) -> Array:
	var raw = g.flags.get("jades_eq", [])
	var out := []
	var cap := max_slots(g)
	if raw is Array:
		for k in raw:
			var s := String(k)
			if g.tell("jade_" + s) and not out.has(s):
				out.append(s)
				if out.size() >= cap:
					break
	return out

static func is_equipped(g, jid: String) -> bool:
	return equipped_list(g).has(jid)

static func can_swap(g) -> bool:
	return g.review_unlocked or g.tour or (g.has_method("at_fire") and g.at_fire())

static func toggle_equip(g, jid: String) -> String:
	var meta := {}
	for item in CATALOG:
		if String(item.id) == jid:
			meta = item
			break
	if meta.is_empty() or not g.tell("jade_" + jid):
		return "Chưa thu thập Ngọc Bội này"
	if not can_swap(g):
		return "Chỉ có thể gắn hoặc tháo Ngọc Bội khi đứng tại Đèn Trấn Hồn"
	var eq := equipped_list(g)
	if eq.has(jid):
		eq.erase(jid)
		g.flags["jades_eq"] = eq
		sync_actor(g)
		g.save()
		return "Đã tháo " + String(meta.name)
	var cap := max_slots(g)
	if eq.size() >= cap:
		return "Khay Ngọc đã đầy (%d/%d)   •   Hãy tháo bớt một viên trước" % [eq.size(), cap]
	eq.append(jid)
	g.flags["jades_eq"] = eq
	sync_actor(g)
	g.save()
	return "Đã gắn " + String(meta.name)

const SYNERGIES := [
	{
		"id": "syn_blood_counter",
		"pair": ["jade_parry", "jade_siphon"],
		"name": "Huyết Chấn Liên Hoàn",
		"effect": "Đỡ chuẩn hồi +8 Máu đỏ & gỡ sạch 100% nội thương vàng"
	}
]

static func active_synergies(g) -> Array[Dictionary]:
	var eq := equipped_list(g)
	var out: Array[Dictionary] = []
	for s in SYNERGIES:
		var pair: Array = s.pair
		if eq.has(String(pair[0])) and eq.has(String(pair[1])):
			out.append(s)
	return out

static func partner_synergy_for(jid: String) -> Dictionary:
	for s in SYNERGIES:
		var pair: Array = s.pair
		if pair.has(jid):
			return s
	return {}

static func sync_actor(g) -> void:
	var a = g.actor
	if not is_instance_valid(a):
		return
	var eq := equipped_list(g)
	a.jade_parry_shock = eq.has("jade_parry")
	a.jade_blood_siphon = eq.has("jade_siphon")
	a.jade_calm_focus = eq.has("jade_focus")
	a.jade_shadow_cut = eq.has("jade_shadow")
	a.jade_cloud_pierce = eq.has("jade_pierce")
	a.jade_royal_aegis = eq.has("jade_royal")
	a.syn_blood_counter = a.jade_parry_shock and a.jade_blood_siphon
	a.syn_focused_pierce = a.jade_calm_focus and a.jade_cloud_pierce
	a.syn_shadow_aegis = a.jade_shadow_cut and a.jade_royal_aegis

static func unlock_all_for_review(g) -> void:
	for item in CATALOG:
		g.flags["jade_" + String(item.id)] = true
	if equipped_list(g).is_empty():
		g.flags["jades_eq"] = ["jade_parry", "jade_siphon", "jade_focus", "jade_shadow"]
	sync_actor(g)

func build(world) -> void:
	game = world
	stage = world.stage
	actor = world.actor
	z_index = -2
	entry = {}
	for item in CATALOG:
		if String(item.room) == String(game.id):
			entry = item
			break
	if entry.is_empty():
		return
	var p: Vector2 = entry.pos
	var ped_tint: Color = [Color("c8bca8"), Color("a8c4d8"), Color("c4a2b6")][stage.chapter]
	stage.paint("skill_pedestal", p.x, p.y + 2.0, 25.0, -5).modulate = ped_tint
	var taken: bool = game.tell("jade_" + String(entry.id))
	icon = Sprite2D.new()
	icon.texture = TEX_JADE
	icon.material = stage.art
	icon.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	icon.position = Vector2(p.x, p.y - 24.0)
	icon.z_index = -2
	add_child(icon)
	glow = stage.dressing.glow(p.x, p.y - 26.0, 42.0, Color("4ef2b4a8"), -3)
	motes = stage.dressing.sparks(Vector2(p.x, p.y - 20.0), Vector2(12.0, 6.0), Color("88ffd4"), Vector2(0.0, -16.0), 1.6, 10, -2)
	if taken:
		icon.hide()
		glow.hide()
		motes.emitting = false

func has_uncollected() -> bool:
	return not entry.is_empty() and not game.tell("jade_" + String(entry.id))

func shrine_pos() -> Vector2:
	return entry.get("pos", Vector2.ZERO)

func _near_shrine() -> bool:
	if not has_uncollected() or not is_instance_valid(actor):
		return false
	var p: Vector2 = entry.pos
	return absf(actor.position.x - p.x) < 44.0 and absf(actor.position.y - p.y) < 36.0

func interact() -> bool:
	if not _near_shrine():
		return false
	var jid := String(entry.id)
	game.flags["jade_" + jid] = true
	if is_instance_valid(icon):
		icon.hide()
	if is_instance_valid(glow):
		glow.hide()
	if is_instance_valid(motes):
		motes.emitting = false
	var eq := equipped_list(game)
	var cap := max_slots(game)
	var auto_tag := " (Mở Hồ sơ [K] tại Đèn Trấn Hồn để gắn)"
	if eq.size() < cap and not eq.has(jid):
		eq.append(jid)
		game.flags["jades_eq"] = eq
		auto_tag = " (Đã tự gắn vào Khay Ngọc %d/%d)" % [eq.size(), cap]
	sync_actor(game)
	var p: Vector2 = entry.pos
	FX.play(stage, "collect-burst", p - Vector2(0.0, 20.0), 0.80, 0.78)
	game.sound.cue("reward")
	game.say("Nhận %s%s   •   %s" % [String(entry.name), auto_tag, String(entry.effect)], 5.4)
	game.save()
	hint = ""
	return true

func tick(dt: float) -> void:
	time += dt
	hint = ""
	if has_uncollected() and is_instance_valid(icon):
		var p: Vector2 = entry.pos
		icon.position.y = (p.y - 24.0) + sin(time * 2.7) * 2.2
		if _near_shrine():
			hint = "F   Nhặt " + String(entry.name) + "   •   " + String(entry.effect)
