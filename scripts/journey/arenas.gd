extends Node2D
## Environmental rules activate only during a real encounter, never in sparring or the tour.
const FX=preload("res://scripts/journey/fx.gd")
const HINTS={
	"1C":"Dụ địch vào bẫy chông trạm gác để phá Thế Đứng",
	"2D":"Đứng yên trên mạch trấn hồn xanh giữa điện để hồi máu",
	"2F":"F gần dây chuông lớn   •   Chấn động làm choáng địch một lần mỗi đợt",
	"3C":"Lướt qua quân kỳ cận vệ để nạp đầy Linh lực (Tuyệt Kỹ I)",
	"3E":"Rời vùng nền rạn đỏ khi Lõi Nghi Lễ trỗi dậy"
}
var game
var stage
var actor:YiPlayer
var id:String
var wave:=-1
var phase:=0.0
const TEX_KING_SILHOUETTE := preload("res://assets/sprites/npcs/npc_royal_scholar.png")
const Catalog = preload("res://scripts/journey/catalog.gd")
var ambient_t:=0.0
var pre_vigil:Node2D
var core_shattered:=false
var core_glow:ColorRect
var rose_glow:ColorRect
var core_node:Node2D
var king_sprite:Sprite2D
var core_halo_sp:Sprite2D
var core_shroud_sp:Sprite2D
var core_crystals:Array[Sprite2D]=[]
var core_seals:Array[Dictionary]=[]
var consumed:=false
var hold:=0.0
var hint:=""
var last_blast:=-1
var safe_side:=1
var zone:=0.0

func build(world):
	game=world
	actor=game.actor
	id=game.id
	stage=game.stage
	z_index=-2
	match id:
		"1C":
			for s in [-1,1]:
				stage.paint("post",928+s*56,289,16,-9).modulate=Color("c0aa95")
				stage.paint("lantern",928+s*56,260,10,-6)
		"2D":
			stage.dressing.sparks(Vector2(1000,282),Vector2(56,4),Color("91ffed"),Vector2(0,-31),1.6,26,-4)
			stage.dressing.glow(1000,268,81,Color("68ffdf8d"),-5)
			if not game.tell("clear2D"):
				# Pre-battle Sanctuary Sightline (GDD 7 & 8.5): visible purple Rào Nghi Lễ ward at x=772 + Chủ Đền chanting at center altar x=1000 BEFORE crossing x=556 into combat!
				pre_vigil = Node2D.new()
				stage.add_child(pre_vigil)
				var pre_veil: Sprite2D = stage.paint("ritual_barrier", 772.0, 290.0, 22.0, -4, false, pre_vigil)
				pre_veil.scale.y = 86.0 / pre_veil.region_rect.size.y
				pre_veil.modulate = Color("f2ccffe4")
				stage.dressing.glow(772.0, 246.0, 54.0, Color("b45cff9c"), -3, pre_vigil)
				stage.dressing.sparks(Vector2(772.0, 250.0), Vector2(8.0, 32.0), Color("e09effd8"), Vector2(18.0, -8.0), 1.8, 16, -2).reparent(pre_vigil)
				var ab_tex: Texture2D = Catalog.MOBS[9]["IDLE_CAST"]
				var ab_h := ab_tex.get_height()
				var ab_sp := Sprite2D.new()
				ab_sp.texture = ab_tex
				ab_sp.region_enabled = true
				ab_sp.region_rect = Rect2(0, 0, ab_h, ab_h)
				ab_sp.material = stage.art
				ab_sp.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
				ab_sp.position = Vector2(1000.0, 288.0)
				ab_sp.scale = Vector2(1.08, 1.08)
				ab_sp.offset = Vector2(0.0, -49.0)
				ab_sp.flip_h = true
				ab_sp.modulate = Color("dec8f8ee")
				ab_sp.z_index = -3
				pre_vigil.add_child(ab_sp)
				stage.dressing.glow(1000.0, 254.0, 56.0, Color("a852ff78"), -4, pre_vigil)
		"2F":
			# Belfry stone piers & crossbeam live directly in 2F.tscn; add subtle siphon resonance sparks beneath the Great Bell!
			stage.dressing.sparks(Vector2(896,272),Vector2(42,6),Color("ff5874b8"),Vector2(0,-26),2.2,16,-4)
		"3C":
			for x in [688,1120]:
				stage.paint("banner",x,224,52,-8).modulate=Color("5af4fa")
				stage.dressing.glow(x,196,52,Color("3affeed7"),-4)
			if not game.tell("clear3C"):
				# Royal Guard standing watch on the paved forecourt before the mandatory duel ("nơi cận vệ đứng gác")
				pre_vigil = Node2D.new()
				stage.add_child(pre_vigil)
				var rg_tex: Texture2D = Catalog.MOBS[11]["MARCH"]
				var rg_h := rg_tex.get_height()
				var rg_sp := Sprite2D.new()
				rg_sp.texture = rg_tex
				rg_sp.region_enabled = true
				rg_sp.region_rect = Rect2(0, 0, rg_h, rg_h)
				rg_sp.material = stage.art
				rg_sp.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
				rg_sp.position = Vector2(716.0, 288.0)
				rg_sp.offset = Vector2(0.0, -(48.0 - 15.0))
				rg_sp.flip_h = true
				rg_sp.z_index = -3
				pre_vigil.add_child(rg_sp)
		"3E":
			# Keep the central eclipse rose window unobstructed; mount real pixel-art Truth Seal talismans neatly on the stone altar!
			rose_glow = stage.dressing.glow(1224,200,132,Color("e8384844"),-12)
			var ped:Sprite2D=stage.paint("skill_pedestal",512,264,30,-8)
			ped.modulate=Color("be9eb2")
			var collected:int=game.marks()
			for i in 3:
				var seal:Sprite2D=stage.paint("truth_seal",500.0+i*12.0,226.0,9,-7)
				seal.modulate=Color("9ef5f0") if i<collected else Color("58495ce0")
			stage.dressing.glow(512,226,38,Color("7af2e868") if collected==3 else Color("ff8c5252"),-6)
			# Crimson Core (Lõi Nghi Lễ) & Dying King suspended behind the Throne at x=2048 (100% authentic pixel-art composition!)
			core_glow = stage.dressing.glow(2048,214,96,Color("ff264288"),-5)
			core_node = Node2D.new()
			core_node.position = Vector2(2048, 214)
			core_node.z_index = -3
			stage.add_child(core_node)
			# Jagged pixel-art crimson life-force crystals cradling the Core from below
			for cd in [[-22.0, 52.0, 54.0, false], [22.0, 52.0, 54.0, true], [0.0, 55.0, 66.0, false]]:
				var cr: Sprite2D = stage.paint("crystal", cd[0], cd[1], cd[2], -4, cd[3], core_node)
				cr.modulate = Color("ff6e82")
				cr.self_modulate = Color("d82c48ee")
				core_crystals.append(cr)
			# Pixel-art eclipse core aura behind the suspended King
			core_halo_sp = stage.paint("sun", 0.0, 24.0, 54.0, -3, false, core_node)
			core_halo_sp.modulate = Color("ff3b56d8")
			# Pixel-art silhouette of the frail King bound inside the Core (GDD 5: veiled in Phase 1-2, exposed in Phase 3!)
			king_sprite = Sprite2D.new()
			king_sprite.texture = TEX_KING_SILHOUETTE
			king_sprite.material = stage.art
			king_sprite.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
			king_sprite.position = Vector2(0.0, 2.0)
			king_sprite.scale = Vector2(1.08, 1.08)
			king_sprite.modulate = Color(0.09, 0.02, 0.05, 0.42)
			king_sprite.z_index = -2
			core_node.add_child(king_sprite)
			# Outer crimson crystal cocoon shrouding the Core until Phase 3 cracks it open!
			core_shroud_sp = stage.paint("crystal", 0.0, 32.0, 62.0, -1, false, core_node)
			core_shroud_sp.modulate = Color("c8223ee6")
			_build_phase3_seals()
			if not Events.parry_triggered.is_connected(_on_arena_parry):
				Events.parry_triggered.connect(_on_arena_parry)
			if game.tell("clear3E") and game.tell("truth"):
				_expose_core_king(true)
			if game.tell("truth") and game.tell("gift3E"):
				on_core_resolved(true)

func _exit_tree() -> void:
	if Events.parry_triggered.is_connected(_on_arena_parry):
		Events.parry_triggered.disconnect(_on_arena_parry)

func _build_phase3_seals() -> void:
	core_seals.clear()
	# GDD Mục 5 (Boss cuối Pha 3): Phá 3 phong ấn của Lõi bằng Phá Ấn (E), Lướt Tàn Ảnh (Shift trên không), Deflect (L)!
	var specs := [
		{"pos": Vector2(920.0, 262.0), "grounded": true, "kind": "seal_break", "tag": "[E] Phá Ấn", "col": Color("ffb26b")},
		{"pos": Vector2(1224.0, 196.0), "grounded": false, "kind": "air_dash", "tag": "[Nhảy+Shift] Tàn Ảnh", "col": Color("76f0ea")},
		{"pos": Vector2(1528.0, 262.0), "grounded": true, "kind": "deflect", "tag": "[L] Đỡ Đòn", "col": Color("ffe07d")},
	]
	for sp in specs:
		var holder := Node2D.new()
		holder.position = sp.pos
		holder.z_index = -2
		holder.visible = false
		stage.add_child(holder)
		if bool(sp.grounded):
			# Grounded crimson crystal plinth resting flush on the y=288 stone floor!
			var base_cr: Sprite2D = stage.paint("crystal", 0.0, 27.0, 34.0, -3, false, holder)
			base_cr.modulate = Color("d8324ed8")
		else:
			# Airborne rune halo suspended in the Rose Window (NO floating ground rock in mid-air!)
			var halo_air: Sprite2D = stage.paint("sun", 0.0, 12.0, 28.0, -3, false, holder)
			halo_air.modulate = Color(sp.col.r, sp.col.g, sp.col.b, 0.55)
		var tal: Sprite2D = stage.paint("truth_seal", 0.0, 8.0, 14.0, -1, false, holder)
		tal.modulate = sp.col
		var gl: ColorRect = stage.dressing.glow(0.0, -2.0, 34.0, Color(sp.col.r, sp.col.g, sp.col.b, 0.52), -2, holder)
		core_seals.append({
			"pos": sp.pos,
			"kind": sp.kind,
			"tag": sp.tag,
			"col": sp.col,
			"node": holder,
			"talisman": tal,
			"glow": gl,
			"broken": false
		})

func _expose_core_king(exposed: bool) -> void:
	if is_instance_valid(core_shroud_sp):
		core_shroud_sp.visible = not exposed and not core_shattered
	if is_instance_valid(king_sprite) and not core_shattered:
		# Phase 3 cracks the crimson cocoon open, clearly revealing the frail captive King inside!
		king_sprite.modulate = Color(0.88, 0.64, 0.70, 0.96) if exposed else Color(0.09, 0.02, 0.05, 0.42)
	for i in core_crystals.size():
		var cr := core_crystals[i]
		if is_instance_valid(cr):
			var splay := (-0.28 if i == 0 else (0.28 if i == 1 else 0.0)) if exposed else 0.0
			cr.rotation = splay

func _set_phase3_seals_active(active: bool) -> void:
	for s in core_seals:
		if is_instance_valid(s.node):
			s.node.visible = active and not bool(s.broken)

func _break_core_seal(idx: int) -> void:
	if idx < 0 or idx >= core_seals.size():
		return
	var s: Dictionary = core_seals[idx]
	if bool(s.broken):
		return
	s.broken = true
	if is_instance_valid(s.node):
		s.node.visible = false
	var p: Vector2 = s.pos
	FX.play(stage, "collect-burst", p, 0.72, 0.92)
	FX.play(stage, "PostureBreak_Burst", Vector2(2048.0, 216.0), 0.52)
	game.sound.cue("bell2")
	var broken_n := 0
	for item in core_seals:
		if bool(item.broken):
			broken_n += 1
	for mob in game.squad:
		if is_instance_valid(mob) and mob.visible and mob.hp > 0.0:
			_stun(mob)
			mob.hp = maxf(0.0, mob.hp - 36.0)
			if mob.hp <= 0.0:
				mob._die()
	if broken_n < 3:
		game.say("Đã phá Phong Ấn Lõi %d/3!   •   Lõi Nghi Lễ lộ sơ hở!" % broken_n, 2.6)
	else:
		game.say("Ba Phong Ấn của Lõi đã vỡ toác   •   Lõi Nghi Lễ sụp đổ!", 3.2)
	queue_redraw()

func _on_arena_parry(_at: Vector2, _accurate: bool, _unbounded: bool) -> void:
	if id == "3E" and wave == 2 and not core_shattered:
		_break_core_seal(2)

func on_core_resolved(is_true_ending: bool) -> void:
	if id != "3E":
		return
	core_shattered = is_true_ending
	_set_phase3_seals_active(false)
	if is_true_ending:
		if is_instance_valid(core_shroud_sp):
			core_shroud_sp.hide()
		if is_instance_valid(core_glow):
			core_glow.material.set_shader_parameter("lamp", Color("ffd888a6"))
		if is_instance_valid(rose_glow):
			rose_glow.material.set_shader_parameter("lamp", Color("ffdf9690"))
		if is_instance_valid(king_sprite):
			king_sprite.hide()
		if is_instance_valid(core_halo_sp):
			core_halo_sp.modulate = Color("ffe6a298")
		for cr in core_crystals:
			if is_instance_valid(cr):
				cr.self_modulate = Color("6e586488")
		stage.dressing.sparks(Vector2(2048, 236), Vector2(26, 12), Color("ffe49c"), Vector2(0, -24), 2.8, 18, -2)
		# Transform the Giant Rose Window & Throne Hall atmosphere from oppressive crimson Core light to radiant Golden Dawn ("True Ending: cửa kính chuyển từ đỏ sang ánh bình minh")!
		if is_instance_valid(stage.panorama):
			stage.panorama.modulate = Color("ffe6b8")
			if stage.panorama.material is ShaderMaterial:
				(stage.panorama.material as ShaderMaterial).set_shader_parameter("fog", Color("f4c47c"))
				(stage.panorama.material as ShaderMaterial).set_shader_parameter("strength", 0.72)
		if is_instance_valid(stage.far_plane):
			stage.far_plane.modulate = Color("ffdca4")
		if is_instance_valid(stage.close_plane):
			stage.close_plane.modulate = Color("ffd89e")
		stage.dressing.glow(1224.0, 136.0, 240.0, Color("ffd27ea8"), -14)
		stage.dressing.glow(1920.0, 138.0, 220.0, Color("ffd8889e"), -14)
		if is_instance_valid(stage.dressing.air_panel) and stage.dressing.air_panel.material is ShaderMaterial:
			(stage.dressing.air_panel.material as ShaderMaterial).set_shader_parameter("tint", Color("ffd896"))
			(stage.dressing.air_panel.material as ShaderMaterial).set_shader_parameter("sun", 0.92)
		if is_instance_valid(stage.dressing.core_sparks_3e):
			stage.dressing.core_sparks_3e.emitting = false
		stage.dressing.sparks(Vector2(1180, 84), Vector2(360, 42), Color("ffe6a8c4"), Vector2(18, 22), 5.4, 48, -2)
	queue_redraw()

func _stun(foe):
	foe.receive_tai_chi_kick(actor)
	FX.play(stage,"parry",foe.position-Vector2(0,18),0.45,0.58)

func interact()->bool:
	if id!="2F" or game.wave<0 or consumed or absf(actor.position.x-896)>116:return false
	consumed=true
	game.sound.cue("bell0")
	FX.play(stage,"blessing",Vector2(896,226),0.75,1.2)
	for mob in game.squad:
		if is_instance_valid(mob) and mob.visible:_stun(mob)
	queue_redraw()
	return true

func tick(dt:float):
	ambient_t+=dt
	if id in ["2D", "3C"] and is_instance_valid(pre_vigil):
		pre_vigil.visible = (game.wave < 0 and not game.tell("clear" + id))
	if id=="3E":
		if is_instance_valid(core_node) and not core_shattered:
			var beat := 0.5 + 0.5 * sin(ambient_t * (5.0 if wave == 2 else 2.5))
			if is_instance_valid(king_sprite):
				king_sprite.position.y = 2.0 + sin(ambient_t * 2.0) * 2.2
			if is_instance_valid(core_halo_sp):
				var sc := (54.0 / core_halo_sp.region_rect.size.x) * (1.0 + 0.06 * beat)
				core_halo_sp.scale = Vector2(sc, sc)
				core_halo_sp.modulate = Color(1.0, 0.24 + 0.16 * beat, 0.36, 0.78 + 0.18 * beat)
		queue_redraw()
	if game.wave!=wave:
		wave=game.wave
		phase=0.0
		consumed=false
		last_blast=-1
		hold=0.0
		hint=""
		if id == "3E" and not core_shattered:
			if wave == 2:
				_expose_core_king(true)
				for s in core_seals:
					s.broken = false
				_set_phase3_seals_active(true)
				FX.play(stage, "collect-burst", Vector2(2048.0, 214.0), 0.85, 1.1)
				game.say("Pha 3: Lõi lộ ra Nhà vua bên trong! Phá 3 Phong Ấn bằng Phá Ấn (E), Lướt Tàn Ảnh, Đỡ Đòn (L)", 4.2)
			else:
				_set_phase3_seals_active(false)
				_expose_core_king(game.tell("clear3E") and game.tell("truth"))
		queue_redraw()
	if wave<0:return
	phase+=dt
	hint=HINTS[id] if phase<4.5 else ""
	match id:
		"1C":
			if not consumed:
				for mob in game.squad:
					if is_instance_valid(mob) and mob.visible and absf(mob.position.x-928)<56 and mob.position.y>270:
						_stun(mob)
						consumed=true
						break
		"2D":
			if not consumed and actor.hp<actor.max_hp and absf(actor.position.x-1000)<58 and actor.position.y>280 and actor.is_on_floor() and absf(actor.velocity.x)<8:
				hold+=dt
				hint=HINTS[id]
				if hold>=0.88:
					actor.hp=minf(actor.max_hp,actor.hp+24)
					actor._emit_stats()
					game.sound.cue("reward")
					FX.play(stage,"blessing",actor.position,0.85,0.86)
					consumed=true
			else:hold=0.0
		"2F":
			if absf(actor.position.x-896)<116 and not consumed:hint=HINTS[id]
		"3C":
			if not consumed and actor.state==YiPlayer.State.DASH:
				for x in [688,1120]:
					if absf(actor.position.x-x)<24:
						actor.qi=actor.max_qi
						actor._emit_stats()
						game.sound.cue("bell2")
						FX.play(stage,"collect-burst",actor.position-Vector2(0,18),0.48,0.72)
						consumed=true
						break
		"3E":_ritual()
	if consumed:hint=""
	queue_redraw()

func _ritual():
	if wave == 2:
		# GDD Mục 5 Pha 3: Kiểm tra phá 3 Phong Ấn của Lõi bằng Phá Ấn (E), Lướt Tàn Ảnh (Shift trên không), Deflect (L)!
		if not bool(core_seals[0].broken) and actor.state == YiPlayer.State.SEAL_BREAK and absf(actor.position.x - 920.0) < 76.0:
			_break_core_seal(0)
		if not bool(core_seals[1].broken) and actor.state == YiPlayer.State.DASH and not actor.is_on_floor() and actor.position.distance_to(Vector2(1224.0, 204.0)) < 82.0:
			_break_core_seal(1)
		for i in core_seals.size():
			var s: Dictionary = core_seals[i]
			if not bool(s.broken) and is_instance_valid(s.talisman):
				s.talisman.position.y = sin(ambient_t * 3.4 + float(i) * 1.7) * 3.2
		var tags := PackedStringArray()
		for s in core_seals:
			if not bool(s.broken):
				tags.append(str(s.tag))
		if not tags.is_empty():
			hint = "Phong Ấn Lõi:   " + "   •   ".join(tags)
	var period:=6.5-wave*0.65
	var index:=int(phase/period)
	zone=fmod(phase,period)
	safe_side=1 if (index+wave)%2==0 else -1
	if zone>period-2.1:hint=HINTS[id]
	if zone>=period-0.37 and last_blast!=index:
		last_blast=index
		game.sound.cue("vent")
		for i in 6:
			FX.play(stage,"BossRitualPillar",Vector2(1224-safe_side*(48+i*96),288),0.55,0.53)
		if (actor.position.x-1224)*safe_side<0 and actor.position.y>245 and actor._iframes_timer<=0:
			actor.hp=maxf(1,actor.hp-8)
			actor._iframes_timer=0.7
			actor._emit_stats()

func _draw():
	if id=="3E":
		var seam_col := Color("e6c27870") if core_shattered else Color("a83e4484")
		draw_line(Vector2(1152,287),Vector2(1296,287),seam_col,1.8)
		if not core_shattered:
			# Subtle dark organic crimson root-veins feeding from the stone altar into the pixel-art Core
			var beat := 0.5 + 0.5 * sin(ambient_t * (5.0 if wave == 2 else 2.5))
			var vc := Color(0.78, 0.16, 0.26, 0.34 + 0.20 * beat)
			for side in [-1.0, 1.0]:
				draw_polyline(PackedVector2Array([
					Vector2(2048.0 + side * 26.0, 263.0),
					Vector2(2048.0 + side * 15.0, 240.0),
					Vector2(2048.0 + side * 6.0, 224.0)
				]), vc, 1.4)
			# Pha 2 (GDD 5): Lõi phóng mạch sinh khí đỏ trực tiếp tiếp sức cho Chủ Trì!
			if wave == 1:
				for mob in game.squad:
					if is_instance_valid(mob) and mob.visible and mob.hp > 0.0:
						var p0 := Vector2(2048.0, 214.0)
						var p2: Vector2 = mob.position + Vector2(0.0, -38.0)
						var p1 := Vector2((p0.x + p2.x) * 0.5, minf(p0.y, p2.y) - 42.0 + sin(ambient_t * 4.2) * 6.0)
						var pts := PackedVector2Array()
						for k in 15:
							var t := float(k) / 14.0
							pts.append(p0.lerp(p1, t).lerp(p1.lerp(p2, t), t))
						draw_polyline(pts, Color(0.96, 0.20, 0.32, 0.34 + 0.24 * beat), 3.0)
						draw_polyline(pts, Color(1.0, 0.72, 0.76, 0.55 + 0.25 * beat), 1.2)
						var pulse_t := fposmod(ambient_t * 1.45, 1.0)
						var mp := p0.lerp(p1, pulse_t).lerp(p1.lerp(p2, pulse_t), pulse_t)
						draw_circle(mp, 3.6, Color(1.0, 0.36, 0.48, 0.78))
						draw_circle(mp, 1.8, Color("fff0f2"))
			# Pha 3 (GDD 5): Dây xích sinh khí nối từ 3 Phong Ấn giữa điện về Lõi giam Nhà vua!
			elif wave == 2:
				for i in core_seals.size():
					var s: Dictionary = core_seals[i]
					if bool(s.broken):
						continue
					var sp: Vector2 = s.pos + Vector2(0.0, -4.0)
					var cp := Vector2(2048.0, 214.0)
					var mid := Vector2((sp.x + cp.x) * 0.5, minf(sp.y, cp.y) - 26.0 - float(i) * 8.0)
					var cpts := PackedVector2Array()
					for k in 13:
						var t := float(k) / 12.0
						cpts.append(sp.lerp(mid, t).lerp(mid.lerp(cp, t), t))
					var scol: Color = s.col
					draw_polyline(cpts, Color(0.92, 0.20, 0.32, 0.38 + 0.18 * beat), 2.2)
					draw_polyline(cpts, Color(scol.r, scol.g, scol.b, 0.52), 1.0)
					draw_arc(sp, 13.0 + 1.8 * beat, 0.0, TAU, 24, Color(scol.r, scol.g, scol.b, 0.65), 1.2)
	if wave<0 or consumed:return
	match id:
		"1C":
			# Grounded dark forged-iron guardhouse snare bar & tripwire (replaces cartoon yellow triangles!)
			draw_rect(Rect2(873,285,110,3),Color("1e1820e6"))
			draw_line(Vector2(873,286),Vector2(983,286),Color("6e6268"),1.4)
			for i in 9:
				var sx:=880+i*12
				draw_line(Vector2(sx,285),Vector2(sx+2,281),Color("463d44"),1.6)
				draw_line(Vector2(sx+4,285),Vector2(sx+2,281),Color("968882"),1.2)
			draw_line(Vector2(876,280),Vector2(980,280),Color("c49c5a72"),1.0)
		"2D":
			# Grounded luminous sanctuary spring rim (NO giant translucent cyan ColorRect wall!)
			var pulse:=0.45+0.25*sin(phase*3.2)
			draw_rect(Rect2(944,284,112,4),Color("152432d0"))
			draw_line(Vector2(946,286),Vector2(1054,286),Color(0.32,0.86,0.88,pulse),2.2)
			if hold>0.01:
				draw_line(Vector2(946,286),Vector2(946+108*clampf(hold/0.88,0.0,1.0),286),Color("e8ffff"),2.4)
		"2F":
			# Weathered dark braided hemp bell pull-rope (replaces glaring neon yellow line & static circle!)
			var sway:=sin(phase*2.4)*2.2
			draw_line(Vector2(896,154),Vector2(896+sway,262),Color("1c161c"),3.2)
			draw_line(Vector2(896,154),Vector2(896+sway,262),Color("856846"),1.4)
			draw_circle(Vector2(896+sway,263),2.6,Color("b8925a"))
		"3C":
			# The glowing emerald banners & aura already communicate cleanly — no floating neon vector diamond/ring!
			pass
		"3E":
			var warn:=zone-(6.5-wave*0.65-2.1)
			if warn<0:return
			var frac:=clampf(warn/2.1,0.0,1.0)
			var x:=640 if safe_side>0 else 1224
			# Floor crimson ritual fissures & rising heat threads (NO giant red ColorRect block!)
			draw_line(Vector2(x,287),Vector2(x+584,287),Color(0.95,0.28,0.22,0.45+0.50*frac),2.6)
			for i in 14:
				var p:=Vector2(x+20+i*42,286)
				var h:=6.0+18.0*frac
				draw_line(p,p-Vector2(0,h),Color(1.0,0.52+0.3*frac,0.24,0.32+0.48*frac),1.4)
