class_name YiArrow
extends Area2D
## Swordsman Silver-Cyan Crescent Sword Wave (Kiếm Khí tầm xa — tốn 25 Linh lực).
## Khi có Hồi Âm Kiếm Khí (2C): cộng hưởng ánh vàng-lam, chém tan cầu phép của Tế Tư/Chủ Đền và rung chuông đồng từ xa!

const WAVE_SHEET := preload("res://assets/sprites/wisp/kiem_khi_wave.png")
static var _wave_frames: SpriteFrames = null

@export var speed: float = 340.0
@export var damage: float = 28.0
var direction: float = 1.0
var shooter: Node2D
var resonant: bool = false
var _life: float = 1.4
var _hit_bodies: Array = []
var _rung_bells: Dictionary = {}
var _anim: AnimatedSprite2D
var _trail_accum: float = 0.0
var _sparks: Array[Dictionary] = []


static func _get_wave_frames() -> SpriteFrames:
	if _wave_frames != null:
		return _wave_frames
	var sf := SpriteFrames.new()
	if sf.has_animation("default"):
		sf.remove_animation("default")
	for row_i in 2:
		var anim_name := "Echo" if row_i == 1 else "Normal"
		sf.add_animation(anim_name)
		sf.set_animation_loop(anim_name, true)
		sf.set_animation_speed(anim_name, 16.0)
		for col_i in 4:
			var cell := AtlasTexture.new()
			cell.atlas = WAVE_SHEET
			cell.region = Rect2(col_i * 28, row_i * 24, 28, 24)
			cell.filter_clip = true
			sf.add_frame(anim_name, cell)
	_wave_frames = sf
	return sf


func _ready() -> void:
	collision_layer = 8 # PlayerHitbox
	collision_mask = 1 | 4 # World | Enemy
	z_index = 4

	var col := CollisionShape2D.new()
	var sh := RectangleShape2D.new()
	sh.size = Vector2(22, 16) if resonant else Vector2(20, 14)
	col.shape = sh
	add_child(col)

	var mat := CanvasItemMaterial.new()
	mat.light_mode = CanvasItemMaterial.LIGHT_MODE_UNSHADED
	_anim = AnimatedSprite2D.new()
	_anim.sprite_frames = _get_wave_frames()
	_anim.material = mat
	_anim.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_anim.flip_h = direction < 0.0
	add_child(_anim)
	_anim.play("Echo" if resonant else "Normal")

	body_entered.connect(_on_body_entered)
	area_entered.connect(_on_area_entered)


func _draw() -> void:
	for sp in _sparks:
		var frac := 1.0 - clampf(float(sp.age) / 0.18, 0.0, 1.0)
		var local_p := (sp.p as Vector2) - global_position
		var rp := Vector2(roundf(local_p.x), roundf(local_p.y))
		var col := Color("ffe394", 0.72 * frac) if bool(sp.gold) else Color("84f5ec", 0.72 * frac)
		draw_rect(Rect2(rp, Vector2(1, 1)), col)


func _physics_process(delta: float) -> void:
	position.x += direction * speed * delta
	_life -= delta
	if is_instance_valid(_anim):
		_anim.flip_h = direction < 0.0
	_trail_accum += delta
	if _trail_accum >= 0.025 and _sparks.size() < 12:
		_trail_accum = 0.0
		_sparks.append({
			"p": global_position + Vector2(-direction * 6.0, sin(_life * 26.0) * 5.0),
			"age": 0.0,
			"gold": resonant and (_sparks.size() % 2 == 1)
		})
	var idx := _sparks.size() - 1
	while idx >= 0:
		_sparks[idx].age = float(_sparks[idx].age) + delta
		if float(_sparks[idx].age) >= 0.18:
			_sparks.remove_at(idx)
		idx -= 1
	queue_redraw()
	_check_echo_interactions()
	if _life <= 0.0:
		queue_free()


func _check_echo_interactions() -> void:
	var scene := get_tree().current_scene
	if scene == null:
		return
	# 1. Resonant wave slices enemy magic orbs (DarkOrb, AbbotFireball) even if their collision_layer is 0!
	if resonant and "stage" in scene and is_instance_valid(scene.stage):
		for child in scene.stage.get_children():
			if child is Area2D and child != self and "key" in child and "consumed" in child and not child.consumed:
				if str(child.key) in ["DarkOrb", "AbbotFireball", "SonicWave", "ShadowKunai"] and global_position.distance_to(child.global_position) < 22.0:
					child.consumed = true
					HitFeel.spawn_particles(child.global_position, Vector2(direction, 0), Color(1.0, 0.88, 0.55), 10, 85.0)
					child.queue_free()
	# 2. Ring 2C bronze bells & unlock 2D->2F bell door when Kiếm Khí passes through them!
	if "trail" in scene and is_instance_valid(scene.trail) and scene.id == "2C":
		for i in scene.trail.CHIMES.size():
			if _rung_bells.has(i):
				continue
			var bx: float = float(scene.trail.CHIMES[i])
			if absf(global_position.x - bx) < 22.0 and absf(global_position.y - 262.0) < 32.0:
				_rung_bells[i] = true
				scene.trail._ring(i)
	if resonant and "cfg" in scene and scene.cfg is Dictionary and scene.has_method("unlocked"):
		for p in scene.cfg.get("ports", []):
			if p[3] == "bell" and not scene.unlocked(p):
				if absf(global_position.x - float(p[0])) < 38.0 and absf(global_position.y - (float(p[1]) - 36.0)) < 54.0:
					scene._release(p)
					if "sound" in scene and is_instance_valid(scene.sound):
						scene.sound.cue("bell2")
					HitFeel.spawn_particles(Vector2(p[0], p[1] - 36.0), Vector2.UP, Color(1.0, 0.88, 0.55), 12, 90.0)


func _on_area_entered(area: Area2D) -> void:
	if not resonant or area == self:
		return
	if "key" in area and "consumed" in area and not area.consumed and str(area.key) in ["DarkOrb", "AbbotFireball", "SonicWave", "ShadowKunai"]:
		area.consumed = true
		HitFeel.spawn_particles(area.global_position, Vector2(direction, 0), Color(1.0, 0.88, 0.55), 10, 85.0)
		area.queue_free()


func _on_body_entered(body: Node) -> void:
	if body in _hit_bodies:
		return
	if body.has_method("receive_hit") and body != shooter:
		_hit_bodies.append(body)
		var hd := HitData.new()
		hd.attacker = shooter
		hd.damage = damage
		hd.internal_damage = 8.0
		hd.posture_damage = 2.0
		hd.knockback = 14.0
		hd.direction = Vector2(direction, 0.0)
		hd.contact_point = global_position
		hd.is_projectile = true
		body.receive_hit(hd)
		HitFeel.spawn_particles(global_position, Vector2(direction, 0), Color(0.62, 0.94, 0.85), 10, 80.0)
	elif body is TileMapLayer or body is StaticBody2D:
		HitFeel.spawn_spark(global_position, Color(0.62, 0.94, 0.85), 3, 7.0)
		queue_free()
