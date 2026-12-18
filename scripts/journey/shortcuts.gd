extends Node2D
## Nine Sols-inspired One-Way Mechanical Shortcut Gates (Cổng chốt sắt mở ngược):
## Connects each room's expanded multi-tier eastern/subterranean wing cleanly back to the main hall / Soul Lamp!
## Approaching from the outer side shows the locked iron bars; looping over the upper gallery to the latch side
## lets the swordsman pull or slash the sliding cyan-brass bolt to permanently raise the gate!

const TEX_GATE := preload("res://assets/props/iron_shortcut_gate.png")
const FX := preload("res://scripts/journey/fx.gd")

# Per-room one-way shortcut gate [gate_x, floor_y, gate_height, latch_side (+1 = east side has latch)]
const GATES := {
	"1A": [2240.0, 256.0, 88.0, 1],
	"1B": [2496.0, 272.0, 96.0, 1],
	"1C": [1920.0, 264.0, 88.0, 1],
	"1D": [1344.0, 304.0, 96.0, 1],
	"1E": [1408.0, 240.0, 88.0, 1],
	"2A": [1536.0, 296.0, 88.0, 1],
	"2B": [2304.0, 272.0, 96.0, 1],
	"2C": [2048.0, 264.0, 88.0, 1],
	"2D": [2112.0, 264.0, 96.0, 1],
	"2E": [1472.0, 272.0, 88.0, 1],
	"2F": [1664.0, 256.0, 88.0, 1]
}

var game
var stage
var actor
var id := ""
var gate_x := 0.0
var gate_y := 0.0
var gate_h := 88.0
var latch_side := 1
var flag_key := ""
var opened := false
var body: StaticBody2D
var gate_sp: Sprite2D
var bolt_glow: ColorRect
var lift_t := 0.0
var hint := ""
var _struck := false

func build(world) -> void:
	game = world
	stage = world.stage
	actor = world.actor
	id = world.id
	z_index = -3
	if not GATES.has(id):
		return
	var spec: Array = GATES[id]
	gate_x = float(spec[0])
	gate_y = float(spec[1])
	gate_h = float(spec[2])
	latch_side = int(spec[3])
	flag_key = "sc_gate_" + id
	opened = game.tell(flag_key) or game.tour
	lift_t = 1.0 if opened else 0.0

	# Build grounded architectural gatehouse frame (twin jambs + overhanging lintel + biome/outdoor-appropriate crown!)
	var area: int = stage.chapter
	var indoor: bool = int(game.cfg.get("art", 0)) >= 3
	var is_wood: bool = (area == 0 and id in ["1A", "1B", "1D"])
	var head_top_y := gate_y - gate_h - 80.0
	if is_wood:
		for side_x in [-13.0, 13.0]:
			var sx: float = gate_x + float(side_x)
			var p_sh: Sprite2D = stage.paint("oak_post_shaft", sx, gate_y + 1.0, 16.0, -6)
			p_sh.region_rect = Rect2(0, 0, 20, minf(160.0, gate_h + 10.0))
			p_sh.offset.y = -p_sh.region_rect.size.y * 0.5
			p_sh.scale = Vector2(0.82, 1.0)
			p_sh.modulate = Color("d8c4b4")
			var pl_sh: Sprite2D = stage.paint("oak_post_plinth", sx, gate_y + 1.0, 18.0, -5)
			pl_sh.modulate = Color("e6d4c6")
		var cap_b: Sprite2D = stage.paint("oak_girder_beam", gate_x, gate_y - gate_h + 5.0, 54.0, -4)
		cap_b.modulate = Color("e0ccb8")
		var top_girder: Sprite2D = stage.paint("oak_girder_beam", gate_x, head_top_y + 10.0, 48.0, -4)
		top_girder.modulate = Color("d4bca8")
		if not indoor:
			# Outdoor village watch-gates wear a pitched clay-tile roof cap; indoor warehouse gates stay clean timber!
			var roof_cap: Sprite2D = stage.paint("pitched_roof", gate_x, head_top_y + 10.0, 62.0, -3)
			roof_cap.scale.y = 0.78
			roof_cap.modulate = Color("ebd8cc")
		var l_arm: Sprite2D = stage.paint("oak_girder_beam", gate_x + float(latch_side) * 18.0, gate_y - gate_h + 14.0, 20.0, -6)
		l_arm.scale.y = 0.7
		l_arm.modulate = Color("cbb4a2")
		stage.paint("hanging_lamp", gate_x + float(latch_side) * 22.0, gate_y - gate_h + 32.0, 15.0, -4).modulate = Color("aef6ee")
	else:
		var pil_col := Color("6a7e98") if area == 1 else (Color("6e6878") if id == "1E" else (Color("7d685e") if id == "1C" else Color("725064")))
		var arch_bg: Sprite2D = stage.paint("arch", gate_x, gate_y + 2.0, 52.0, -7)
		arch_bg.scale.y = (gate_h + 10.0) / arch_bg.region_rect.size.y
		arch_bg.modulate = pil_col.darkened(0.24)
		for side_x in [-13.0, 13.0]:
			var sx: float = gate_x + float(side_x)
			var jamb: Sprite2D = stage.paint("pillar", sx, gate_y + 2.0, 16.0, -6)
			jamb.scale.y = (gate_h + 12.0) / jamb.region_rect.size.y
			jamb.modulate = pil_col
		var cap_s: Sprite2D = stage.paint("ledge", gate_x, gate_y - gate_h + 6.0, 54.0, -4)
		cap_s.scale.y = 12.0 / cap_s.region_rect.size.y
		cap_s.modulate = pil_col.lightened(0.16)
		var top_cornice: Sprite2D = stage.paint("ledge", gate_x, head_top_y + 8.0, 48.0, -4)
		top_cornice.scale.y = 10.0 / top_cornice.region_rect.size.y
		top_cornice.modulate = pil_col.lightened(0.18)
		if not indoor:
			# Outdoor fortress/courtyard stone gates wear battlements; indoor sanctums/crypts keep a clean stone cornice!
			var crown_bat: Sprite2D = stage.paint("battlement", gate_x, head_top_y + 2.0, 46.0, -3)
			crown_bat.region_rect = Rect2(0, 0, 46, 20)
			crown_bat.scale = Vector2.ONE
			crown_bat.offset = Vector2(0, -10.0)
			crown_bat.modulate = pil_col.lightened(0.28)
		stage.paint("soul_lantern", gate_x + float(latch_side) * 20.0, gate_y + 1.0, 14.0, -5).modulate = Color("c6eef4")

	body = stage.solid(gate_x - 9.0, gate_y - gate_h, Vector2(18.0, gate_h))
	if opened:
		body.collision_layer = 0

	gate_sp = Sprite2D.new()
	gate_sp.texture = TEX_GATE
	gate_sp.material = stage.art
	gate_sp.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	gate_sp.flip_h = (latch_side < 0)
	gate_sp.scale = Vector2(1.0, gate_h / 64.0)
	gate_sp.offset = Vector2(0.0, -32.0)
	gate_sp.z_index = -5
	add_child(gate_sp)

	bolt_glow = stage.dressing.glow(gate_x + float(latch_side) * 9.0, gate_y - gate_h * 0.48, 28.0, Color("64ede688"), -4)
	if opened:
		bolt_glow.hide()
	_sync_gate_visual()

func _sync_gate_visual() -> void:
	if not is_instance_valid(gate_sp):
		return
	var raised := lift_t * (gate_h - 14.0)
	gate_sp.position = Vector2(gate_x, gate_y - raised)
	gate_sp.modulate = Color("9aa6ba") if opened else Color.WHITE

func _on_latch_side() -> bool:
	if not is_instance_valid(actor):
		return false
	return (actor.position.x - gate_x) * float(latch_side) >= -4.0

func _near_gate() -> bool:
	if not GATES.has(id) or opened or not is_instance_valid(actor):
		return false
	return absf(actor.position.x - gate_x) < 46.0 and actor.position.y <= gate_y + 12.0 and actor.position.y >= gate_y - gate_h - 6.0

func _unlock_gate() -> void:
	if opened:
		return
	opened = true
	if is_instance_valid(body):
		body.collision_layer = 0
	if stage != null and "pathfinder" in stage and stage.pathfinder != null:
		stage.pathfinder.open_shortcut_gate()
	if is_instance_valid(bolt_glow):
		bolt_glow.hide()
	game.flags[flag_key] = true
	FX.play(stage, "collect-burst", Vector2(gate_x, gate_y - gate_h * 0.48), 0.72, 0.85)
	game.sound.cue("hoist")
	game.say("Đã mở chốt cổng tắt   •   Nối thông đường về sảnh chính!", 3.2)
	game.save()
	hint = ""

func interact() -> bool:
	if _near_gate() and _on_latch_side():
		_unlock_gate()
		return true
	return false

func tick(dt: float) -> void:
	hint = ""
	if not GATES.has(id):
		return
	if opened and lift_t < 1.0:
		lift_t = minf(1.0, lift_t + dt * 3.4)
		_sync_gate_visual()
		return
	if opened or not is_instance_valid(actor):
		return
	if _near_gate():
		if _on_latch_side():
			hint = "F / J   Gạt chốt mở cổng tắt về sảnh chính"
		else:
			hint = "Cổng cài chốt từ phía sau   •   Hãy leo vòng qua tầng trên để mở"
	# Allow slashing the protruding latch bolt from the latch side just like Nine Sols / Hollow Knight!
	var cutting: bool = (actor.state in [actor.State.ATTACK, actor.State.CHARGE_ATTACK, actor.State.SEAL_BREAK]) and actor._attack_hit_done
	if not cutting:
		_struck = false
	elif not _struck:
		_struck = true
		if absf(actor.position.x - gate_x) < 58.0 and _on_latch_side() and actor.position.y <= gate_y + 12.0 and actor.position.y >= gate_y - gate_h - 8.0:
			_unlock_gate()
