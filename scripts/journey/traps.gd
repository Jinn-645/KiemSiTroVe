extends Node2D
## Zone-Specific Gothic Traps & Swordsman Interaction Mechanics:
## - Ch1 (Village/House/Cellar): Falling Loose Stones/Timbers (Deflectable / Enemy-Crush) & Pressure-Plate Crossbows (Deflect Bolt!)
## - Ch2 (Monastery/Roofs/Crypt): Swinging Iron Pendulum Blades (Pogoable S+J!) & Rhythmic Floor Spikes (Pogoable S+J!)
## - Ch3 (Citadel/Fortress/Undercroft): Gargoyle Fire-Orb Turrets (Deflect Back to Smash!) & Crushing Iron Portcullis Slammers!
const FX := preload("res://scripts/journey/fx.gd")
const Rooms := preload("res://scripts/journey/rooms.gd")

const TEX_PENDULUM := preload("res://assets/props/trap_pendulum_blade.png")
const TEX_SPIKES := preload("res://assets/props/trap_floor_spikes.png")
const TEX_STONE := preload("res://assets/props/trap_falling_stone.png")
const TEX_PLATE := preload("res://assets/props/trap_pressure_plate.png")
const TEX_SLIT := preload("res://assets/props/trap_dart_slit.png")
const TEX_BOLT := preload("res://assets/props/trap_iron_bolt.png")
const TEX_GARGOYLE := preload("res://assets/props/trap_gargoyle.png")
const TEX_PORTCULLIS := preload("res://assets/props/trap_portcullis.png")

# Curated, purpose-placed hazards per room so EVERY zone feels mechanically distinct!
const LAYOUT := {
	"1A": {
		"crossbows": [{"plate_x": 2984.0, "slit_x": 3184.0, "y": 256.0, "dir": -1}]
	},
	"1B": {
		"crossbows": [{"plate_x": 2736.0, "slit_x": 2984.0, "y": 272.0, "dir": -1}]
	},
	"1C": {
		"crossbows": [
			{"plate_x": 420.0, "slit_x": 512.0, "y": 288.0, "dir": -1},
			{"plate_x": 2048.0, "slit_x": 2216.0, "y": 264.0, "dir": -1}
		]
	},
	"1D": {
		"falling": [
			{"x": 688.0, "ceil_y": 166.0, "floor_y": 288.0},
			{"x": 880.0, "ceil_y": 166.0, "floor_y": 304.0},
			{"x": 1600.0, "ceil_y": 206.0, "floor_y": 320.0}
		]
	},
	"1E": {
		"crossbows": [
			{"plate_x": 360.0, "slit_x": 496.0, "y": 288.0, "dir": -1},
			{"plate_x": 1696.0, "slit_x": 1888.0, "y": 336.0, "dir": -1}
		],
		"falling": [{"x": 1158.0, "ceil_y": 62.0, "floor_y": 240.0}]
	},
	"2A": {
		"spikes": [
			{"x": 700.0, "y": 288.0, "phase": 0.0},
			{"x": 1140.0, "y": 288.0, "phase": 1.6},
			{"x": 1864.0, "y": 320.0, "phase": 0.9}
		]
	},
	"2B": {
		"pendulums": [
			{"x": 664.0, "top_y": 64.0, "len": 148.0, "amp": 0.34, "spd": 2.0, "phase": 0.0},
			{"x": 1412.0, "top_y": 84.0, "len": 124.0, "amp": 0.36, "spd": 2.15, "phase": 1.8}
		],
		"spikes": [
			{"x": 3072.0, "y": 256.0, "phase": 1.1}
		]
	},
	"2C": {
		"spikes": [
			{"x": 368.0, "y": 288.0, "phase": 0.4},
			{"x": 1488.0, "y": 288.0, "phase": 2.0},
			{"x": 2368.0, "y": 304.0, "phase": 1.2}
		],
		"pendulums": [
			{"x": 664.0, "top_y": 38.0, "len": 210.0, "amp": 0.46, "spd": 1.9, "phase": 0.7}
		]
	},
	"2E": {
		"pendulums": [
			{"x": 688.0, "top_y": 20.0, "len": 106.0, "amp": 0.36, "spd": 2.1, "phase": 0.5},
			{"x": 912.0, "top_y": 28.0, "len": 114.0, "amp": 0.35, "spd": 2.25, "phase": 2.4}
		],
		"spikes": [
			{"x": 1968.0, "y": 256.0, "phase": 0.8}
		]
	}
}

var game
var stage
var actor: YiPlayer
var id: String
var time := 0.0
var hint := ""

var pendulums: Array = []
var spikes: Array = []
var fallings: Array = []
var crossbows: Array = []
var gargoyles: Array = []
var portcullises: Array = []
var projectiles: Array = []
var markers: Array[Vector2] = []

func _make_sprite(tex: Texture2D, pos: Vector2, z: int, flip := false) -> Sprite2D:
	var s := Sprite2D.new()
	s.texture = tex
	s.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	s.material = stage.art
	s.position = pos
	s.z_index = z
	s.flip_h = flip
	add_child(s)
	return s

func build(world) -> void:
	game = world
	stage = world.stage
	actor = world.actor
	id = world.id
	z_index = 0
	if not LAYOUT.has(id):
		return
	var spec: Dictionary = LAYOUT[id]

	# 1. Swinging Iron Pendulum Blades (Pogoable S+J!)
	for d in spec.get("pendulums", []):
		var chain := Line2D.new()
		chain.width = 2.0
		chain.default_color = Color("2c2230")
		chain.z_index = -6
		add_child(chain)
		var sp := _make_sprite(TEX_PENDULUM, Vector2(d.x, d.top_y + d.len), -3)
		sp.offset = Vector2(0, 8)
		pendulums.append({
			"anchor": Vector2(d.x, d.top_y), "len": float(d.len),
			"amp": float(d.amp), "spd": float(d.spd), "phase": float(d.phase),
			"chain": chain, "sprite": sp, "tip": Vector2(d.x, d.top_y + d.len)
		})
		markers.append(Vector2(d.x, d.top_y + d.len))

	# 2. Rhythmic Retracting Iron Floor Spikes (Pogoable S+J!)
	for d in spec.get("spikes", []):
		var base_bar := ColorRect.new()
		base_bar.position = Vector2(d.x - 17, d.y - 2)
		base_bar.size = Vector2(34, 4)
		base_bar.color = Color("1f1826")
		base_bar.z_index = -3
		add_child(base_bar)
		var sp := _make_sprite(TEX_SPIKES, Vector2(d.x, d.y), -4)
		sp.region_enabled = true
		sp.region_rect = Rect2(0, 0, 32, 16)
		sp.offset = Vector2(0, -8)
		spikes.append({
			"pos": Vector2(d.x, d.y), "phase": float(d.phase),
			"sprite": sp, "active": false, "warn": false
		})
		markers.append(Vector2(d.x, d.y - 6))

	# 3. Loose Ceiling Falling Stones/Timber (Deflectable / Enemy-Crush + visible rotten ceiling collar, floor rubble & idle dust warning!)
	for d in spec.get("falling", []):
		var rot_collar: Sprite2D = stage.paint("rotten_floor", float(d.x), float(d.ceil_y) + 8.0, 38.0, -4, false, self)
		rot_collar.scale.y = 8.0 / rot_collar.region_rect.size.y
		rot_collar.modulate = Color("8c6c5c") if id == "1D" else Color("7c8494")
		var rubble_pile: Sprite2D = stage.paint("stone", float(d.x), float(d.floor_y) + 1.0, 22.0, -4, false, self)
		rubble_pile.modulate = Color("8a766c") if id == "1D" else Color("6e788a")
		var idle_dust: CPUParticles2D = stage.dressing.sparks(Vector2(d.x, d.ceil_y + 18), Vector2(7, 2), Color("d6c2a8a4"), Vector2(0, 24), 1.4, 5, -2)
		var sp := _make_sprite(TEX_STONE, Vector2(d.x, d.ceil_y + 12), -3)
		fallings.append({
			"x": float(d.x), "ceil_y": float(d.ceil_y), "floor_y": float(d.floor_y),
			"y": float(d.ceil_y + 12.0), "vy": 0.0,
			"state": "idle", "timer": 0.0, "sprite": sp, "dust": idle_dust
		})
		markers.append(Vector2(d.x, d.ceil_y + 16))

	# 4. Pressure-Plate Crossbow Bolt Traps (Deflect Bolt Back at Enemies + visible bronze plate glint, slit glint & spent bolts!)
	for d in spec.get("crossbows", []):
		# Solid carved stone bollard housing the crossbow slit (never floating in mid-air!)
		var post: Sprite2D = stage.paint("plinth", float(d.slit_x), float(d.y) + 1.0, 18.0, -5, false, self)
		post.scale.y = 32.0 / post.region_rect.size.y
		post.modulate = Color("8c8294")
		var cap: Sprite2D = stage.paint("ledge", float(d.slit_x), float(d.y) - 29.0, 20.0, -4, false, self)
		cap.scale.y = 5.0 / cap.region_rect.size.y
		cap.modulate = Color("8c8294")
		# Recessed dark stone floor socket + subtle amber bronze glint around the pressure plate so players can spot it before stepping!
		var plate_socket := ColorRect.new()
		plate_socket.position = Vector2(float(d.plate_x) - 11.0, float(d.y) - 1.0)
		plate_socket.size = Vector2(22.0, 3.0)
		plate_socket.color = Color("18131ce6")
		plate_socket.z_index = -4
		add_child(plate_socket)
		var plate := _make_sprite(TEX_PLATE, Vector2(d.plate_x, d.y - 2), -3)
		plate.modulate = Color("f2d4a6")
		stage.dressing.glow(float(d.plate_x), float(d.y) - 3.0, 16.0, Color("ffba6254"), -4)
		var slit := _make_sprite(TEX_SLIT, Vector2(float(d.slit_x) + float(d.dir) * 2.0, float(d.y) - 16.0), -3, int(d.dir) > 0)
		stage.dressing.glow(float(d.slit_x) + float(d.dir) * 4.0, float(d.y) - 16.0, 14.0, Color("ff784858"), -4)
		# Embedded old iron bolts beyond the plate (diegetic warning of the dart trajectory!)
		var spent := _make_sprite(TEX_BOLT, Vector2(float(d.plate_x) + float(d.dir) * 34.0, float(d.y) - 6.0), -4, int(d.dir) < 0)
		spent.rotation = 0.28 * float(d.dir)
		spent.modulate = Color("b6aebc")
		crossbows.append({
			"plate_x": float(d.plate_x), "slit_pos": Vector2(float(d.slit_x) + float(d.dir) * 6.0, float(d.y) - 16.0),
			"y": float(d.y), "dir": int(d.dir),
			"plate": plate, "slit": slit, "cd": 0.0, "arm": -1.0
		})
		markers.append(Vector2(d.plate_x, d.y - 4))

	# 5. Gargoyle Fire-Orb Deflect Turrets (Anchored on Stone Plinths!)
	for d in spec.get("gargoyles", []):
		var fy: float = float(d.get("floor_y", float(d.y) + 24.0))
		var plinth_h: float = maxf(10.0, fy - (float(d.y) + 13.0))
		var plinth: Sprite2D = stage.paint("plinth", float(d.x), fy + 1.0, 22.0, -5, false, self)
		plinth.scale.y = plinth_h / plinth.region_rect.size.y
		plinth.modulate = Color("8b7d94")
		var plinth_cap: Sprite2D = stage.paint("ledge", float(d.x), float(d.y) + 17.0, 28.0, -4, false, self)
		plinth_cap.scale.y = 5.0 / plinth_cap.region_rect.size.y
		plinth_cap.modulate = Color("8b7d94")
		var sp := _make_sprite(TEX_GARGOYLE, Vector2(d.x, d.y), -3, int(d.dir) > 0)
		var glow_n: ColorRect = stage.dressing.glow(d.x + int(d.dir) * 8, d.y + 2, 24, Color("ff783490"), -2)
		glow_n.hide()
		gargoyles.append({
			"pos": Vector2(d.x, d.y), "dir": int(d.dir),
			"period": float(d.period), "timer": float(d.phase),
			"arena_only": bool(d.arena_only), "stun": 0.0,
			"sprite": sp, "glow": glow_n
		})
		markers.append(Vector2(d.x, d.y))

	# 6. Crushing Spiked Iron Portcullis Gates (Region-clipped cleanly at top_y slot!)
	for d in spec.get("portcullis", []):
		var top_y: float = float(d.top_y)
		var floor_y: float = float(d.floor_y)
		if bool(d.get("frame", false)):
			# Standalone Gothic stone gatehouse frame for outdoor portcullises (e.g. 3B)
			for side in [-21.0, 21.0]:
				var jamb: Sprite2D = stage.paint("pillar", float(d.x) + side, floor_y + 1.0, 15.0, -5, false, self)
				jamb.scale.y = (floor_y - top_y + 10.0) / jamb.region_rect.size.y
				jamb.modulate = Color("7a6d82")
			var header: Sprite2D = stage.paint("ledge", float(d.x), top_y + 2.0, 56.0, -4, false, self)
			header.scale.y = 14.0 / header.region_rect.size.y
			header.modulate = Color("6b5e74")
		# Dark wrought-iron ceiling slot lintel right where the portcullis emerges
		var slot_bar := ColorRect.new()
		slot_bar.position = Vector2(float(d.x) - 20.0, top_y - 2.0)
		slot_bar.size = Vector2(40.0, 4.0)
		slot_bar.color = Color("18121e")
		slot_bar.z_index = -3
		add_child(slot_bar)
		var chain := Line2D.new()
		chain.width = 2.0
		chain.default_color = Color("2a202c")
		chain.z_index = -7
		add_child(chain)
		var sp := _make_sprite(TEX_PORTCULLIS, Vector2(d.x, top_y + 22.0), -6)
		sp.region_enabled = true
		sp.region_rect = Rect2(0, 42, 36, 22)
		sp.offset = Vector2(0, -11.0)
		portcullises.append({
			"x": float(d.x), "top_y": top_y, "floor_y": floor_y,
			"cur_y": top_y + 22.0, "phase": float(d.phase),
			"chain": chain, "sprite": sp, "slammed": false
		})
		markers.append(Vector2(d.x, floor_y - 24.0))

func get_minimap_markers() -> Array[Vector2]:
	return markers

func _can_hurt_player() -> bool:
	return not game.tour and not game.trial and not game.practice and not game.testing and actor._iframes_timer <= 0.0 and actor.state != YiPlayer.State.DASH

func _hurt_player(dmg: float, fx_at: Vector2) -> void:
	if not _can_hurt_player():
		return
	actor.hp = maxf(1.0, actor.hp - dmg)
	actor._iframes_timer = 0.85
	actor._emit_stats()
	FX.play(stage, "hit-spark", fx_at, 0.28, 0.55)
	game.sound.cue("steel")

func _is_deflecting() -> bool:
	return actor.state == YiPlayer.State.PARRY or actor._parry_active_timer > 0.0

func _grant_deflect_reward(at: Vector2, msg: String = "") -> void:
	actor.gain_qi(15)
	FX.play(stage, "parry", at, 0.45, 0.65)
	game.sound.cue("steel")
	if msg != "":
		game.say(msg, 1.5)

func _hit_enemies_near(at: Vector2, rx: float, ry: float, dmg: float, dir_x: float) -> bool:
	var hit_any := false
	for e in get_tree().get_nodes_in_group("enemies"):
		if not is_instance_valid(e) or not e.visible or e.hp <= 0:
			continue
		if absf(e.position.x - at.x) <= rx and absf((e.position.y - 16.0) - at.y) <= ry:
			var hd := HitData.new()
			hd.attacker = actor
			hd.damage = dmg
			hd.internal_damage = 8.0
			hd.posture_damage = 2.4
			hd.knockback = 24.0
			hd.direction = Vector2(dir_x, 0.0)
			hd.contact_point = at
			e.receive_hit(hd)
			FX.play(stage, "PostureBreak_Burst", at, 0.45, 0.72)
			hit_any = true
	return hit_any

## Called by journey.gd on Down-Slash (S + J): allows pogo bouncing off Spikes & Swinging Pendulums!
func try_pogo(feet: Vector2) -> bool:
	for sp in spikes:
		if not sp.active:
			continue
		var p: Vector2 = sp.pos
		if absf(feet.x - p.x) <= 28.0 and feet.y >= p.y - 36.0 and feet.y <= p.y + 8.0:
			actor.velocity.y = -295.0
			actor._can_double_jump = true
			actor._dash_charges = mini(2, actor._dash_charges + 1)
			FX.play(stage, "hit-spark", Vector2(p.x, p.y - 10), 0.25, 0.65)
			game.sound.cue("steel")
			return true
	for pd in pendulums:
		var tip: Vector2 = pd.tip
		if absf(feet.x - tip.x) <= 30.0 and feet.y >= tip.y - 34.0 and feet.y <= tip.y + 18.0:
			actor.velocity.y = -305.0
			actor._can_double_jump = true
			actor._dash_charges = mini(2, actor._dash_charges + 1)
			FX.play(stage, "hit-spark", tip, 0.28, 0.7)
			game.sound.cue("steel")
			return true
	return false

func _spawn_proj(pos: Vector2, vel: Vector2, kind: String) -> void:
	var sp: Sprite2D
	if kind == "bolt":
		sp = _make_sprite(TEX_BOLT, pos, -2, vel.x < 0.0)
	else:
		sp = _make_sprite(TEX_IRON_ORB_FALLBACK(), pos, -2)
		sp.scale = Vector2.ONE * 0.55
		sp.modulate = Color("ff7c3a")
	var glow_n: ColorRect = stage.dressing.glow(pos.x, pos.y, 18 if kind == "bolt" else 28, Color("ffaa5290") if kind == "bolt" else Color("ff5638b8"), -3)
	projectiles.append({
		"pos": pos, "vel": vel, "kind": kind,
		"reflected": false, "life": 3.0, "sprite": sp, "glow": glow_n
	})

var _orb_tex: Texture2D
func TEX_IRON_ORB_FALLBACK() -> Texture2D:
	if _orb_tex == null:
		var img := Image.create(16, 16, false, Image.FORMAT_RGBA8)
		for y in 16:
			for x in 16:
				var d := Vector2(x - 7.5, y - 7.5).length()
				if d <= 7.0:
					var c := Color("fff2c4") if d < 2.8 else (Color("ff7e38") if d < 5.2 else Color("7c1d28"))
					img.set_pixel(x, y, c)
		_orb_tex = ImageTexture.create_from_image(img)
	return _orb_tex

func tick(dt: float) -> void:
	time += dt
	hint = ""
	var p_pos := actor.position
	var p_mid := p_pos - Vector2(0, 14.0)

	# 1. Tick Swinging Pendulums
	for pd in pendulums:
		var ang: float = sin(time * pd.spd + pd.phase) * pd.amp
		var anchor: Vector2 = pd.anchor
		var tip: Vector2 = anchor + Vector2(sin(ang), cos(ang)) * float(pd.len)
		pd.tip = tip
		pd.sprite.position = tip
		pd.sprite.rotation = -ang
		pd.chain.points = PackedVector2Array([anchor, tip])
		if p_mid.distance_to(tip + Vector2(0, 8)) < 17.0:
			_hurt_player(10.0, p_mid)

	# 2. Tick Rhythmic Floor Spikes (cycle = 4.0s: 0..2.0 retracted, 2.0..2.65 warn peek, 2.65..4.0 active!)
	for sp in spikes:
		var cyc := fposmod(time + sp.phase, 4.0)
		var p: Vector2 = sp.pos
		if cyc < 2.0:
			sp.active = false; sp.warn = false
			sp.sprite.visible = false
		elif cyc < 2.65:
			sp.active = false; sp.warn = true
			sp.sprite.visible = true
			var shake := sin(time * 55.0) * 1.1
			sp.sprite.region_rect = Rect2(0, 0, 32, 6)
			sp.sprite.offset = Vector2(0, -3)
			sp.sprite.position = Vector2(p.x + shake, p.y)
			sp.sprite.modulate = Color("d8a484")
		else:
			sp.active = true; sp.warn = false
			sp.sprite.visible = true
			sp.sprite.region_rect = Rect2(0, 0, 32, 16)
			sp.sprite.offset = Vector2(0, -8)
			sp.sprite.position = Vector2(p.x, p.y)
			sp.sprite.modulate = Color("e8edf6")
			if absf(p_pos.x - p.x) < 16.0 and p_pos.y > p.y - 14.0 and p_pos.y <= p.y + 6.0:
				_hurt_player(9.0, p_pos - Vector2(0, 8))

	# 3. Tick Falling Ceiling Stones
	for f in fallings:
		if is_instance_valid(f.get("dust")):
			(f.dust as CPUParticles2D).emitting = f.state in ["idle", "warn"]
		match f.state:
			"idle":
				f.sprite.visible = true
				f.sprite.position = Vector2(f.x, f.ceil_y + 12.0)
				var triggered: bool = absf(p_pos.x - float(f.x)) < 42.0 and p_pos.y > float(f.ceil_y) and p_pos.y <= float(f.floor_y) + 12.0
				if not triggered:
					for e in get_tree().get_nodes_in_group("enemies"):
						if is_instance_valid(e) and e.visible and e.hp > 0 and absf(e.position.x - f.x) < 34.0 and e.position.y > f.ceil_y:
							triggered = true
							break
				if triggered:
					f.state = "warn"
					f.timer = 0.55
					stage.dressing.sparks(Vector2(f.x, f.ceil_y + 16), Vector2(10, 3), Color("c4b49a"), Vector2(0, 32), 0.55, 8, -2)
			"warn":
				f.timer -= dt
				f.sprite.position = Vector2(f.x + sin(time * 60.0) * 1.8, f.ceil_y + 12.0)
				if f.timer <= 0.0:
					f.state = "fall"
					f.y = f.ceil_y + 12.0
					f.vy = 70.0
			"fall":
				f.vy = minf(420.0, f.vy + 980.0 * dt)
				f.y += f.vy * dt
				f.sprite.position = Vector2(f.x, f.y)
				# Deflect falling stone mid-air!
				if _is_deflecting() and p_mid.distance_to(Vector2(f.x, f.y)) < 28.0:
					f.state = "reset"
					f.timer = 5.5
					f.sprite.visible = false
					_grant_deflect_reward(Vector2(f.x, f.y), "Đỡ vỡ đá rơi   •   +15 Linh lực")
					continue
				if _hit_enemies_near(Vector2(f.x, f.y), 24.0, 24.0, 35.0, 0.0):
					f.state = "reset"; f.timer = 5.5; f.sprite.visible = false
					FX.play(stage, "hit-spark", Vector2(f.x, f.y), 0.35, 0.78)
					continue
				if p_mid.distance_to(Vector2(f.x, f.y)) < 18.0:
					_hurt_player(11.0, p_mid)
					f.state = "reset"; f.timer = 5.5; f.sprite.visible = false
					FX.play(stage, "hit-spark", Vector2(f.x, f.y), 0.35, 0.78)
					continue
				if f.y >= f.floor_y - 8.0:
					f.state = "reset"; f.timer = 5.5; f.sprite.visible = false
					FX.play(stage, "hit-spark", Vector2(f.x, f.floor_y - 8.0), 0.32, 0.7)
					game.sound.cue("hoist")
			"reset":
				f.timer -= dt
				if f.timer <= 0.0:
					f.state = "idle"

	# 4. Tick Pressure-Plate Crossbows
	for cb in crossbows:
		cb.cd = maxf(0.0, cb.cd - dt)
		var stepped: bool = absf(p_pos.x - float(cb.plate_x)) < 16.0 and absf(p_pos.y - float(cb.y)) < 10.0
		if not stepped:
			for e in get_tree().get_nodes_in_group("enemies"):
				if is_instance_valid(e) and e.visible and e.hp > 0 and absf(e.position.x - cb.plate_x) < 16.0 and absf(e.position.y - cb.y) < 12.0:
					stepped = true
					break
		cb.plate.position.y = cb.y + (1.0 if (stepped or cb.arm >= 0.0) else -1.0)
		if stepped and cb.cd <= 0.0 and cb.arm < 0.0:
			cb.arm = 0.28
			game.sound.cue("hoist")
			FX.play(stage, "hit-spark", cb.slit_pos, 0.16, 0.4)
		if cb.arm >= 0.0:
			cb.arm -= dt
			if cb.arm <= 0.0:
				cb.arm = -1.0
				cb.cd = 2.4
				_spawn_proj(cb.slit_pos, Vector2(float(cb.dir) * 235.0, 0.0), "bolt")

	# 5. Tick Gargoyle Fire-Orb Turrets
	for g in gargoyles:
		if g.stun > 0.0:
			g.stun -= dt
			g.sprite.modulate = Color("5a5868")
			g.glow.hide()
			continue
		g.sprite.modulate = Color("e8d6df")
		if g.arena_only and game.wave < 0:
			g.glow.hide()
			continue
		if absf(p_pos.x - g.pos.x) > 420.0:
			g.glow.hide()
			continue
		g.timer += dt
		if g.timer >= g.period - 0.72:
			g.glow.show()
		if g.timer >= g.period:
			g.timer = 0.0
			g.glow.hide()
			var mouth: Vector2 = g.pos + Vector2(float(g.dir) * 12.0, 2.0)
			_spawn_proj(mouth, Vector2(float(g.dir) * 162.0, 0.0), "orb")
			game.sound.cue("vent")

	# 6. Tick Crushing Iron Portcullises (cycle = 4.2s: 0..2.0 open, 2.0..2.65 rattle warn, 2.65..3.55 slammed, 3.55..4.2 raise)
	for pc in portcullises:
		var cyc := fposmod(time + pc.phase, 4.2)
		var open_y: float = pc.top_y + 22.0
		var shut_y: float = pc.floor_y
		var jitter := 0.0
		if cyc < 2.0:
			pc.cur_y = open_y
			pc.slammed = false
		elif cyc < 2.65:
			pc.cur_y = open_y + 4.0
			jitter = sin(time * 58.0) * 1.4
		elif cyc < 3.55:
			var t_slam := clampf((cyc - 2.65) / 0.16, 0.0, 1.0)
			pc.cur_y = lerpf(open_y + 4.0, shut_y, t_slam * t_slam)
			if t_slam >= 1.0 and not pc.slammed:
				pc.slammed = true
				FX.play(stage, "hit-spark", Vector2(pc.x, pc.floor_y - 4), 0.35, 0.85)
				if absf(p_pos.x - pc.x) < 280.0:
					game.sound.cue("hoist")
			if t_slam < 0.98 and absf(p_pos.x - pc.x) < 18.0 and p_pos.y > pc.cur_y - 26.0 and p_pos.y <= pc.floor_y + 4.0:
				_hurt_player(12.0, p_mid)
		else:
			var t_up := (cyc - 3.55) / 0.65
			pc.cur_y = lerpf(shut_y, open_y, t_up)
		# Clip portcullis region cleanly at top_y so it NEVER pokes through the ceiling wall above!
		var vis_h: float = clampf(pc.cur_y - pc.top_y, 8.0, 64.0)
		pc.sprite.region_rect = Rect2(0.0, 64.0 - vis_h, 36.0, vis_h)
		pc.sprite.offset = Vector2(0.0, -vis_h * 0.5)
		pc.sprite.position = Vector2(pc.x + jitter, pc.cur_y)
		var top_edge: float = pc.cur_y - vis_h
		if top_edge > pc.top_y + 1.0:
			pc.chain.visible = true
			pc.chain.points = PackedVector2Array([Vector2(pc.x, pc.top_y), Vector2(pc.x, top_edge + 2.0)])
		else:
			pc.chain.visible = false

	# 7. Tick Active Trap Projectiles (Deflectable Bolts & Fire Orbs!)
	var kept: Array = []
	for pr in projectiles:
		pr.life -= dt
		pr.pos += pr.vel * dt
		pr.sprite.position = pr.pos
		pr.glow.position = pr.pos - pr.glow.size * 0.5
		var dead: bool = float(pr.life) <= 0.0 or pr.pos.x < 0.0 or pr.pos.x > float(stage.width)
		if not dead and not pr.reflected:
			# Swordsman Deflect (L) or timed Attack Parry reflects trap bolts & orbs back!
			if (_is_deflecting() or (actor.state == YiPlayer.State.ATTACK and not actor._attack_hit_done)) and p_mid.distance_to(pr.pos) < 28.0:
				pr.reflected = true
				pr.vel = -pr.vel * 1.85
				pr.life = 2.2
				pr.sprite.flip_h = pr.vel.x < 0.0
				pr.sprite.modulate = Color("7ef7f2")
				pr.glow.material.set_shader_parameter("lamp", Color("6cf5f0c8"))
				_grant_deflect_reward(pr.pos, "Phản đòn bẫy   •   +15 Linh lực")
			elif p_mid.distance_to(pr.pos) < 15.0:
				_hurt_player(8.0 if pr.kind == "bolt" else 10.0, pr.pos)
				dead = true
		elif not dead and pr.reflected:
			if _hit_enemies_near(pr.pos, 22.0, 24.0, 34.0, signf(pr.vel.x)):
				dead = true
			for g in gargoyles:
				if g.stun <= 0.0 and pr.pos.distance_to(g.pos) < 22.0:
					g.stun = 9.0
					FX.play(stage, "PostureBreak_Burst", g.pos, 0.5, 0.85)
					game.sound.cue("bell2")
					game.say("Đã phản cầu lửa làm tê liệt Tượng Quỷ!", 1.8)
					dead = true
					break
		if dead:
			pr.sprite.queue_free()
			pr.glow.queue_free()
		else:
			kept.append(pr)
	projectiles = kept
