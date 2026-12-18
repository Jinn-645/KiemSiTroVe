class_name YiPlayer
extends CharacterBody2D
## Playable Yi (Nine Sols) Character Controller
## Implements Nine Sols movement constants, input buffers, anti-spam Parry + Unbounded Counter,
## Internal Damage, 3-hit Combo + Cross-State Charge, Talisman Qi Blast, Azure Bow, Wall Stick/Jump,
## Double Jump, Dash Roll, Tai-Chi Jump Kick, and Medicine Pipe healing.

const PIXEL_LIT_SHADER := preload("res://shaders/pixel_lit_hitflash.gdshader")
const ARROW_SCRIPT := preload("res://scripts/player/yi_arrow.gd")
const DARK_SAMURAI_FRAMES := preload("res://assets/sprites/dark_samurai/dark_samurai.tres")

@export_group("Dark Samurai Visuals")
## true = Wide Lunge with baked VFX in sprite (Attack1..4); false = clean body without VFX (AttackClean1..4)
@export var use_baked_attack_vfx: bool = true
@export var dark_samurai_scale: float = 0.46

enum State {
	NORMAL,
	DASH,
	ATTACK,
	CHARGE_ATTACK,
	PARRY,
	PARRY_COUNTER_PREP,
	PARRY_COUNTER_ATK,
	TALISMAN_DASH,
	TALISMAN_DETONATE,
	BOW,
	HEAL,
	WALL_STICK,
	SEAL_BREAK,
	HEAVY_SLAM,
	HURT,
	DEAD,
}

# --- Movement Constants (scaled to 48x48 pixel art, preserving Nine Sols ratios) ---
@export_group("Movement")
@export var run_speed: float = 138.0
@export var ground_accel: float = 1650.0
@export var ground_friction: float = 1350.0
@export var turn_friction: float = 2400.0
@export var air_accel: float = 520.0
@export var air_friction: float = 180.0

@export_group("Jump & Gravity")
@export var jump_speed: float = -242.0
@export var air_jump_speed: float = -222.0
@export var jump_cut_mult: float = 0.35
@export var gravity_up: float = 640.0
@export var gravity_down: float = 1020.0
@export var attack_flow_gravity: float = 340.0
@export var apex_threshold: float = 38.0
@export var max_fall_speed: float = 320.0
@export var fast_fall_gravity: float = 1650.0
@export var fast_fall_max: float = 420.0

@export_group("Dash & Wall")
@export var dash_speed: float = 265.0
@export var dash_duration: float = 0.19
@export var wall_slide_max: float = 95.0
@export var wall_jump_vx: float = 185.0
@export var wall_jump_vy: float = -232.0

# --- Combat & Unified Linh lực Resource (0..100, +25 -> 125 at 2E) ---
var max_hp: float = 100.0
var hp: float = 100.0
var internal_damage: float = 0.0
var max_qi: int = 100
var qi: int = 50
var max_pipes: int = 3
var pipes: int = 3
var max_arrows: int = 3
var arrows: int = 3
var attack_power_bonus: float = 0.0
var heal_bonus: float = 0.0
var wave_bonus: float = 0.0

# --- Dual-Purpose Skill Unlocks (synced by journey.gd; true in standalone test scenes) ---
var can_air_dash: bool = true
var can_seal_break: bool = true
var can_echo_wave: bool = true
var can_heavy_slam: bool = true
var can_ultimate: bool = true

# --- Nine Sols-inspired Equipped Jade Modifiers (synced by Jades.sync_actor; false by default) ---
var jade_parry_shock: bool = false
var jade_blood_siphon: bool = false
var jade_calm_focus: bool = false
var jade_shadow_cut: bool = false
var jade_cloud_pierce: bool = false
var jade_royal_aegis: bool = false
# CSC13007 w04 Gameplay Synergies (paired Jade bonuses)
var syn_blood_counter: bool = false
var syn_focused_pierce: bool = false
var syn_shadow_aegis: bool = false
var _dash_hit_ids: Dictionary = {}

func bow_qi_cost() -> int:
	if syn_focused_pierce:
		return 15
	return 18 if jade_cloud_pierce else 25

signal seal_break_thrust(origin: Vector2, facing_dir: int)
signal heavy_slam_landed(origin: Vector2)

var state: State = State.NORMAL
var facing: int = 1
var respawn_point: Vector2 = Vector2.ZERO

# --- Input Buffers (SecondBrain [[nine-sols-input-buffer-values]]) ---
var _jump_buf: float = 0.0
var _attack_buf: float = 0.0
var _parry_buf: float = 0.0
var _dash_buf: float = 0.0
var _talisman_buf: float = 0.0
var _coyote: float = 0.0
var _wall_coyote: float = 0.0
var _last_wall_normal: float = 0.0

# --- State Timers & Flags ---
var _state_timer: float = 0.0
var _can_double_jump: bool = true
var _dash_charges: int = 2
var _dash_regen_timer: float = 0.0
var _dash_cd: float = 0.0
var _combo_step: int = 0
var _combo_reset_timer: float = 0.0
var _attack_hit_done: bool = false
var _up_slash: bool = false
var _can_parry_cancel: bool = false
var _can_move_cancel: bool = false
var _charge_hold_time: float = 0.0
var _is_charged: bool = false
var _fast_falling: bool = false
var _last_attack_from_mouse: bool = false
var _last_parry_from_mouse: bool = false
var _last_skill_from_mouse: bool = false
var _mouse_down_slash: bool = false

# --- Parry Anti-Spam Queue (Nine Sols PlayerInputCommandQueue) ---
var _parry_timestamps: Array[float] = []
var _parry_accurate_timer: float = 0.0
var _parry_active_timer: float = 0.0
var _parry_cd: float = 0.0
var _seal_cd: float = 0.0
var _parry_hold_time: float = 0.0
var _parry_succeeded: bool = false
var _air_dashed: bool = false
var _afterimage_timer: float = 0.0
var _heal_done: bool = false

# --- Talisman State ---
var _talisman_target: Node2D = null
var _iframes_timer: float = 0.0
var _spawn_grace_timer: float = 0.0
var _spawn_settle_ticks: int = 0
var _internal_regen_delay: float = 0.0
var _current_anim: String = ""
var _was_on_floor: bool = true
var _prev_fall_vy: float = 0.0
var _land_squash: float = 0.0

@onready var sprite: AnimatedSprite2D = $AnimatedSprite2D
@onready var attack_area: Area2D = $AttackArea
@onready var attack_shape: CollisionShape2D = $AttackArea/CollisionShape2D
@onready var player_light: PointLight2D = $PlayerLight


func _ready() -> void:
	add_to_group("player")
	respawn_point = global_position
	_setup_animations_and_shader()
	if not Events.enemy_killed.is_connected(_on_enemy_killed):
		Events.enemy_killed.connect(_on_enemy_killed)
	_emit_stats()


func gain_qi(amount: int) -> void:
	if amount <= 0:
		return
	qi = clampi(qi + amount, 0, max_qi)
	_emit_stats()


func _on_enemy_killed(_enemy_id: String, _pos: Vector2) -> void:
	if state != State.DEAD:
		gain_qi(25)


func _setup_animations_and_shader() -> void:
	sprite.sprite_frames = DARK_SAMURAI_FRAMES
	sprite.scale = Vector2(dark_samurai_scale, dark_samurai_scale)
	# FOOT_Y = 101 in 104px cell -> center offset = -49px at 1x scale (exact 0.0px floor contact!)
	sprite.position = Vector2(0.0, -49.0 * dark_samurai_scale)
	var sm := ShaderMaterial.new()
	sm.shader = PIXEL_LIT_SHADER
	sm.set_shader_parameter("light_radius", 210.0)
	sm.set_shader_parameter("light_bands", 6)
	sprite.material = sm
	sprite.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_play_anim("Idle")


func _sfx(cue_key: String) -> void:
	var tree := get_tree()
	if tree == null or tree.current_scene == null:
		return
	var sc := tree.current_scene
	if "sound" in sc and is_instance_valid(sc.sound) and sc.sound.has_method("cue"):
		sc.sound.cue(cue_key)


func _emit_stats() -> void:
	Events.player_stats_changed.emit(hp, internal_damage, max_hp, qi, max_qi, pipes, max_pipes, arrows, max_arrows)


func _play_anim(anim_name: String, force: bool = false) -> void:
	if sprite == null or sprite.sprite_frames == null:
		return
	if not sprite.sprite_frames.has_animation(anim_name):
		return
	if force or _current_anim != anim_name:
		_current_anim = anim_name
		sprite.play(anim_name)


func _physics_process(delta: float) -> void:
	if state == State.DEAD:
		velocity.x = move_toward(velocity.x, 0.0, 400.0 * delta)
		velocity.y = minf(velocity.y + gravity_down * delta, max_fall_speed)
		move_and_slide()
		return

	if _spawn_settle_ticks > 0:
		_spawn_settle_ticks -= 1
		if is_on_floor():
			_spawn_settle_ticks = 0
		elif velocity.y >= 0.0:
			var hit := move_and_collide(Vector2(0.0, 4.0), true)
			if hit != null:
				position += hit.get_travel()
				velocity.y = 12.0
				move_and_slide()
				velocity.y = 0.0
				_spawn_settle_ticks = 0

	_update_buffers_and_timers(delta)
	_update_cross_state_charge(delta)

	match state:
		State.NORMAL:
			_tick_normal(delta)
		State.WALL_STICK:
			_tick_wall_stick(delta)
		State.DASH:
			_tick_dash(delta)
		State.ATTACK:
			_tick_attack(delta)
		State.CHARGE_ATTACK:
			_tick_charge_attack(delta)
		State.PARRY:
			_tick_parry(delta)
		State.PARRY_COUNTER_PREP:
			_tick_parry_counter_prep(delta)
		State.PARRY_COUNTER_ATK:
			_tick_parry_counter_atk(delta)
		State.TALISMAN_DASH:
			_tick_talisman_dash(delta)
		State.TALISMAN_DETONATE:
			_tick_talisman_detonate(delta)
		State.BOW:
			_tick_bow(delta)
		State.HEAL:
			_tick_heal(delta)
		State.SEAL_BREAK:
			_tick_seal_break(delta)
		State.HEAVY_SLAM:
			_tick_heavy_slam(delta)
		State.HURT:
			_tick_hurt(delta)

	var pre_vy := velocity.y
	var was_grounded := is_on_floor()
	move_and_slide()
	if not was_grounded and is_on_floor() and _spawn_settle_ticks <= 0 and pre_vy > 195.0:
		var impact := clampf((pre_vy - 195.0) / 215.0, 0.25, 1.0)
		_land_squash = maxf(_land_squash, impact)
		HitFeel.spawn_particles(global_position, Vector2.UP, Color(0.82, 0.78, 0.72, 0.78), 5, 82.0)
	_land_squash = move_toward(_land_squash, 0.0, delta * 9.5)
	_update_visuals()


func _update_buffers_and_timers(delta: float) -> void:
	# Input buffers (Nine Sols windows)
	if Input.is_action_just_pressed("jump"):
		_jump_buf = 0.20 if not is_on_floor() else 0.15
	else:
		_jump_buf = maxf(0.0, _jump_buf - delta)

	if Input.is_action_just_pressed("attack"):
		_attack_buf = 0.15
	else:
		_attack_buf = maxf(0.0, _attack_buf - delta)

	if Input.is_action_just_pressed("parry"):
		_parry_buf = 0.20
	else:
		_parry_buf = maxf(0.0, _parry_buf - delta)

	if Input.is_action_just_pressed("dash"):
		_dash_buf = 0.25
	else:
		_dash_buf = maxf(0.0, _dash_buf - delta)

	if Input.is_action_just_pressed("talisman"):
		_talisman_buf = 0.25
	else:
		_talisman_buf = maxf(0.0, _talisman_buf - delta)

	# Coyote timers
	if is_on_floor():
		_coyote = 0.06
		_can_double_jump = true
		_fast_falling = false
	else:
		_coyote = maxf(0.0, _coyote - delta)

	if is_on_wall_only():
		_wall_coyote = 0.16
		_last_wall_normal = get_wall_normal().x
	else:
		_wall_coyote = maxf(0.0, _wall_coyote - delta)

	# Cooldowns & regen
	_parry_cd = maxf(0.0, _parry_cd - delta)
	_dash_cd = maxf(0.0, _dash_cd - delta)
	_seal_cd = maxf(0.0, _seal_cd - delta)
	_combo_reset_timer = maxf(0.0, _combo_reset_timer - delta)
	if _combo_reset_timer <= 0.0:
		_combo_step = 0

	if _dash_charges < 2:
		_dash_regen_timer += delta
		if _dash_regen_timer >= 0.75:
			_dash_regen_timer = 0.0
			_dash_charges += 1

	# Prune parry anti-spam timestamps older than 0.5s
	var now := Time.get_ticks_msec() / 1000.0
	while not _parry_timestamps.is_empty() and (now - _parry_timestamps[0]) > 0.5:
		_parry_timestamps.pop_front()

	# I-frames & Internal Damage slow recovery (signature Nine Sols!)
	if _iframes_timer > 0.0:
		_iframes_timer = maxf(0.0, _iframes_timer - delta)
	if _spawn_grace_timer > 0.0:
		_spawn_grace_timer = maxf(0.0, _spawn_grace_timer - delta)
	if _internal_regen_delay > 0.0:
		_internal_regen_delay -= delta
	elif internal_damage > 0.0:
		internal_damage = maxf(0.0, internal_damage - 7.5 * delta)
		_emit_stats()


func _update_cross_state_charge(delta: float) -> void:
	# Nine Sols: Charge timer runs across Normal, Attack, Dash, Parry states!
	if state in [State.NORMAL, State.ATTACK, State.DASH, State.PARRY, State.WALL_STICK]:
		if Input.is_action_pressed("attack"):
			_charge_hold_time += delta
			if _charge_hold_time >= 0.52 and not _is_charged:
				_is_charged = true
				HitFeel.spawn_spark(global_position + Vector2(0, -16), Color(0.62, 0.98, 0.85), 3, 9.0)
		else:
			if _is_charged and state == State.NORMAL:
				_start_charge_attack()
			_charge_hold_time = 0.0
			_is_charged = false


# ==============================================================================
# NORMAL LOCOMOTION
# ==============================================================================
func _ensure_qi(needed: int) -> bool:
	if qi >= needed:
		return true
	var world = get_parent()
	if world == null or not ("economy" in world) or world.economy == null:
		var tree := get_tree()
		if tree != null and tree.current_scene != null and "economy" in tree.current_scene:
			world = tree.current_scene
	if world != null and "economy" in world and world.economy != null:
		return world.economy.try_auto_incense(world, needed)
	return false


func _tick_normal(delta: float) -> void:
	var move_x := Input.get_axis("move_left", "move_right")
	var holding_down := Input.is_action_pressed("move_down")

	# Priority combat/action triggers
	if _parry_buf > 0.0 and _parry_cd <= 0.0:
		_start_parry()
		return
	if _talisman_buf > 0.0 and can_ultimate and _ensure_qi(100):
		_start_talisman_dash()
		return
	if Input.is_action_just_pressed("interact"):
		if not is_on_floor() and holding_down and can_heavy_slam and _ensure_qi(25):
			_start_heavy_slam(true)
			return
		elif can_seal_break and _seal_cd <= 0.0:
			_start_seal_break()
			return
	if _dash_buf > 0.0 and _dash_cd <= 0.0 and _dash_charges > 0 and (is_on_floor() or _coyote > 0.0 or can_air_dash):
		_start_dash(move_x)
		return
	if _attack_buf > 0.0:
		_start_attack()
		return
	if Input.is_action_just_pressed("bow") and _ensure_qi(bow_qi_cost()):
		_start_bow()
		return
	if Input.is_action_pressed("heal") and is_on_floor() and (hp < max_hp or internal_damage > 0.0) and (qi >= 33 or (Input.is_action_just_pressed("heal") and _ensure_qi(33))):
		_start_heal()
		return

	# Drop through one-way platform (Down + Jump)
	if holding_down and _jump_buf > 0.0 and is_on_floor():
		position.y += 2.0
		_jump_buf = 0.0
		_coyote = 0.0
		velocity.y = 45.0
		return

	# Jump / Wall Jump / Double Jump
	if _jump_buf > 0.0:
		if _coyote > 0.0:
			velocity.y = jump_speed
			_jump_buf = 0.0
			_coyote = 0.0
			HitFeel.spawn_particles(global_position, Vector2.UP, Color(0.85, 0.82, 0.75), 5, 50.0)
		elif _wall_coyote > 0.0:
			velocity.x = _last_wall_normal * wall_jump_vx
			velocity.y = wall_jump_vy
			facing = int(signf(_last_wall_normal))
			_jump_buf = 0.0
			_wall_coyote = 0.0
			_play_anim("WallJump", true)
		elif _can_double_jump:
			velocity.y = air_jump_speed
			_can_double_jump = false
			_fast_falling = false
			_jump_buf = 0.0
			_play_anim("AirJump", true)
			HitFeel.spawn_particles(global_position, Vector2.UP, Color(0.62, 0.94, 0.85), 8, 90.0)

	# Variable jump cut
	if Input.is_action_just_released("jump") and velocity.y < 0.0:
		velocity.y *= jump_cut_mult

	# Fast fall in air
	if not is_on_floor() and holding_down and velocity.y > 0.0:
		_fast_falling = true

	# Horizontal kinematics
	if move_x != 0.0:
		facing = 1 if move_x > 0.0 else -1
	var target_vx := move_x * run_speed
	if is_on_floor():
		if move_x != 0.0:
			var is_turning := velocity.x != 0.0 and signf(move_x) != signf(velocity.x)
			velocity.x = move_toward(velocity.x, target_vx, (turn_friction if is_turning else ground_accel) * delta)
		else:
			velocity.x = move_toward(velocity.x, 0.0, ground_friction * delta)
	else:
		var rate := air_accel if move_x != 0.0 else air_friction
		velocity.x = move_toward(velocity.x, target_vx, rate * delta)

	# Gravity (Asymmetric + Apex Hang + Fast Fall)
	if not is_on_floor():
		var g := gravity_up
		if _fast_falling:
			g = fast_fall_gravity
		elif absf(velocity.y) < apex_threshold:
			g = gravity_up * 0.62
		elif velocity.y > 0.0:
			g = gravity_down
		velocity.y = minf(velocity.y + g * delta, fast_fall_max if _fast_falling else max_fall_speed)

		# Wall stick check
		if is_on_wall_only() and velocity.y > 0.0 and move_x != 0.0 and signf(move_x) == -signf(get_wall_normal().x):
			state = State.WALL_STICK
			_can_double_jump = true
			_play_anim("WallStick", true)
			return

	# Locomotion animation selection
	if is_on_floor():
		if absf(velocity.x) > 12.0:
			if move_x != 0.0 and signf(move_x) != signf(velocity.x):
				_play_anim("TurnAround")
			else:
				_play_anim("Run")
		else:
			_play_anim("Idle")
	else:
		if _fast_falling:
			_play_anim("FastFall")
		elif _current_anim != "AirJump" and _current_anim != "WallJump":
			_play_anim("Jump")


func _tick_wall_stick(delta: float) -> void:
	var wn := get_wall_normal().x
	if is_on_floor() or not is_on_wall():
		state = State.NORMAL
		return
	if _parry_buf > 0.0 and _parry_cd <= 0.0:
		_start_parry(true)
		return
	if _attack_buf > 0.0:
		facing = int(signf(wn)) if wn != 0.0 else facing
		_start_attack(true)
		return
	if _jump_buf > 0.0:
		velocity.x = wn * wall_jump_vx
		velocity.y = wall_jump_vy
		facing = int(signf(wn)) if wn != 0.0 else -facing
		_jump_buf = 0.0
		state = State.NORMAL
		_play_anim("WallJump", true)
		return

	var move_x := Input.get_axis("move_left", "move_right")
	if move_x != 0.0 and signf(move_x) == signf(wn):
		state = State.NORMAL
		return

	velocity.y = minf(velocity.y + 380.0 * delta, wall_slide_max)
	facing = -int(signf(wn)) if wn != 0.0 else facing
	_play_anim("WallStick")


# ==============================================================================
# DASH / ROLL
# ==============================================================================
func _start_dash(move_x: float) -> void:
	_dash_buf = 0.0
	_dash_charges -= 1
	_dash_cd = 0.14
	_dash_hit_ids.clear()
	if move_x != 0.0:
		facing = 1 if move_x > 0.0 else -1
	_air_dashed = not is_on_floor() and can_air_dash
	_afterimage_timer = 0.0
	state = State.DASH
	_state_timer = dash_duration
	_iframes_timer = maxf(_iframes_timer, dash_duration + (0.08 if _air_dashed else 0.04))
	velocity = Vector2(facing * (dash_speed * (1.06 if _air_dashed else 1.0)), 0.0)
	_play_anim("DashRoll" if is_on_floor() else "Dash", true)
	_sfx("dash")
	var p_col := Color(0.52, 0.92, 0.96) if _air_dashed else Color(0.85, 0.85, 0.9)
	HitFeel.spawn_particles(global_position, Vector2(-facing, 0), p_col, 9 if _air_dashed else 7, 55.0 if _air_dashed else 45.0)
	if _air_dashed:
		_spawn_dash_afterimage()


func _spawn_dash_afterimage() -> void:
	if sprite == null or sprite.sprite_frames == null or get_parent() == null:
		return
	var tex := sprite.sprite_frames.get_frame_texture(sprite.animation, sprite.frame)
	if tex == null:
		return
	var ghost := Sprite2D.new()
	ghost.texture = tex
	ghost.flip_h = sprite.flip_h
	ghost.scale = sprite.scale
	ghost.global_position = sprite.global_position
	ghost.z_index = z_index - 1
	ghost.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	ghost.modulate = Color(0.46, 0.86, 0.98, 0.58)
	get_parent().add_child(ghost)
	var tw := ghost.create_tween()
	tw.tween_property(ghost, "modulate", Color(0.58, 0.36, 0.88, 0.0), 0.22)
	tw.tween_callback(ghost.queue_free)


func _tick_dash(delta: float) -> void:
	_state_timer -= delta
	velocity.x = move_toward(velocity.x, facing * 90.0, 480.0 * delta)
	velocity.y = 0.0
	if _air_dashed or jade_shadow_cut:
		_afterimage_timer += delta
		if _afterimage_timer >= 0.055:
			_afterimage_timer = 0.0
			_spawn_dash_afterimage()
	if jade_shadow_cut:
		for foe in get_tree().get_nodes_in_group("enemies"):
			if not is_instance_valid(foe) or not foe.visible or ("hp" in foe and float(foe.hp) <= 0.0):
				continue
			var fid := foe.get_instance_id()
			if _dash_hit_ids.has(fid):
				continue
			if absf(foe.global_position.x - global_position.x) <= 28.0 and absf(foe.global_position.y - global_position.y) <= 34.0:
				_dash_hit_ids[fid] = true
				if foe.has_method("receive_hit"):
					var sh := HitData.new()
					sh.attacker = self
					sh.damage = 6.0 + attack_power_bonus * 0.25
					sh.internal_damage = 10.0
					sh.knockback = 4.0
					sh.direction = Vector2(facing, 0.0)
					sh.contact_point = foe.global_position + Vector2(0, -14)
					foe.receive_hit(sh)
					if syn_shadow_aegis:
						gain_qi(8)
					HitFeel.spawn_spark(sh.contact_point, Color(0.45, 0.96, 0.78), 5, 13.0)
	if _parry_buf > 0.0 and _parry_cd <= 0.0:
		_start_parry()
		return
	if _state_timer <= 0.0:
		_air_dashed = false
		velocity.x *= 0.65
		state = State.NORMAL


# ==============================================================================
# SWORD COMBO & CHARGED ATTACK
# ==============================================================================
func _start_attack(from_wall: bool = false) -> void:
	_attack_buf = 0.0
	state = State.ATTACK
	_attack_hit_done = false
	_can_parry_cancel = false
	_can_move_cancel = false
	_mouse_down_slash = false
	var move_x := Input.get_axis("move_left", "move_right")
	_up_slash = not from_wall and Input.is_action_pressed("move_up") and not Input.is_action_pressed("move_down")
	if _last_attack_from_mouse and not from_wall and DisplayServer.get_name() != "headless":
		var m_delta := get_global_mouse_position() - (global_position + Vector2(0.0, -16.0))
		if move_x == 0.0 and absf(m_delta.x) > 4.0:
			facing = 1 if m_delta.x >= 0.0 else -1
		if not Input.is_action_pressed("move_down") and m_delta.y < -34.0 and absf(m_delta.y) > absf(m_delta.x) * 0.72:
			_up_slash = true
		elif not is_on_floor() and m_delta.y > 28.0 and absf(m_delta.y) > absf(m_delta.x) * 0.72:
			_mouse_down_slash = true
	if _up_slash:
		_state_timer = 0.24
	else:
		# GDD 8.1: Combo 3 nhát (nhát 1 -> nhát 2 -> nhát 3 dứt điểm mạnh)
		_combo_step = (_combo_step % 3) + 1
		_combo_reset_timer = 0.58
		_state_timer = 0.25 if _combo_step < 3 else 0.33

	if move_x != 0.0 and not from_wall:
		facing = 1 if move_x > 0.0 else -1

	if is_on_floor():
		velocity.x = facing * (24.0 if _up_slash else (60.0 if _combo_step < 3 else 96.0))
	else:
		# Nine Sols Air-Stall (AttackFlowGravity)
		velocity.y = minf(velocity.y, 12.0 if _up_slash else 18.0)

	var atk_prefix := "Attack" if use_baked_attack_vfx else "AttackClean"
	_sfx("slash2" if _up_slash else ("slash" + str(clampi(_combo_step, 1, 3))))
	if from_wall:
		_play_anim(atk_prefix + "1", true)
	elif _up_slash:
		_play_anim(atk_prefix + "3", true)
	elif not is_on_floor():
		_play_anim(atk_prefix + str(_combo_step), true)
	else:
		var anim_idx := 4 if _combo_step == 3 else _combo_step
		_play_anim(atk_prefix + str(anim_idx), true)


func _tick_attack(delta: float) -> void:
	_state_timer -= delta
	if is_on_floor():
		velocity.x = move_toward(velocity.x, 0.0, 900.0 * delta)
	else:
		velocity.y = minf(velocity.y + attack_flow_gravity * delta, 160.0)

	# Active hit frame window (pixel-measured reach scaled by dark_samurai_scale)
	if not _attack_hit_done and _state_timer <= 0.16:
		_attack_hit_done = true
		if _up_slash:
			var up_dmg := 18.0 + attack_power_bonus
			_perform_melee_hit(up_dmg, 5.0, 12.0, false, Vector2(36.0, 34.0), true)
		else:
			var is_finisher := (_combo_step == 3)
			var dmg := (16.0 if not is_finisher else 26.0) + attack_power_bonus
			var box_w := roundf((82.0 if not is_finisher else 84.0) * dark_samurai_scale)
			var box_h := roundf((68.0 if not is_finisher else 80.0) * dark_samurai_scale)
			_perform_melee_hit(dmg, 4.0, 11.0 if not is_finisher else 17.0, false, Vector2(box_w, box_h), false)

	# Nine Sols Cancel Matrix: CanParry opens BEFORE CanMove!
	if _state_timer <= 0.14:
		_can_parry_cancel = true
	if _state_timer <= 0.07:
		_can_move_cancel = true

	if _can_parry_cancel and _parry_buf > 0.0 and _parry_cd <= 0.0:
		_start_parry()
		return
	if _can_move_cancel:
		if _talisman_buf > 0.0 and can_ultimate and _ensure_qi(100):
			_start_talisman_dash()
			return
		if _dash_buf > 0.0 and _dash_cd <= 0.0 and _dash_charges > 0 and (is_on_floor() or _coyote > 0.0 or can_air_dash):
			_start_dash(Input.get_axis("move_left", "move_right"))
			return
		if _attack_buf > 0.0:
			_start_attack()
			return
		if Input.is_action_just_pressed("bow") and _ensure_qi(bow_qi_cost()):
			_start_bow()
			return

	if _state_timer <= 0.0:
		state = State.NORMAL


func _apply_aim_facing(prefer_mouse: bool = false) -> void:
	var move_x := Input.get_axis("move_left", "move_right")
	if move_x != 0.0:
		facing = 1 if move_x > 0.0 else -1
	elif prefer_mouse and DisplayServer.get_name() != "headless":
		var mdx := get_global_mouse_position().x - global_position.x
		if absf(mdx) > 4.0:
			facing = 1 if mdx >= 0.0 else -1


func _start_charge_attack() -> void:
	_apply_aim_facing(_last_attack_from_mouse)
	state = State.CHARGE_ATTACK
	_state_timer = 0.34
	_attack_hit_done = false
	velocity.x = facing * 135.0
	_play_anim("ChargingAttack_Ground" if is_on_floor() else "ChargingAttack_Air", true)
	HitFeel.emit_ripple(global_position + Vector2(facing * 14, -14), 0.75)


func _tick_charge_attack(delta: float) -> void:
	_state_timer -= delta
	velocity.x = move_toward(velocity.x, 0.0, 720.0 * delta)
	if not is_on_floor():
		velocity.y = minf(velocity.y + attack_flow_gravity * delta, 140.0)
	if not _attack_hit_done and _state_timer <= 0.22:
		_attack_hit_done = true
		_perform_melee_hit(36.0 + attack_power_bonus, 12.0, 22.0, false, Vector2(36, 26))
	if _state_timer <= 0.0:
		state = State.NORMAL


func _perform_melee_hit(damage: float, internal_dmg: float, knock: float, is_talisman: bool, box_size: Vector2 = Vector2(28, 22), upward: bool = false) -> void:
	(attack_shape.shape as RectangleShape2D).size = box_size
	if upward:
		attack_area.position = Vector2(facing * 9.0, -30.0)
	else:
		attack_area.position = Vector2(facing * (box_size.x * 0.5 + 4.0), -14.0)
	attack_area.force_update_transform()

	if upward:
		HitFeel.spawn_particles(global_position + Vector2(facing * 8.0, -26.0), Vector2.UP, Color(0.80, 0.96, 0.98), 7, 82.0)

	var hit_any := false
	var executed_any := false
	for body in attack_area.get_overlapping_bodies():
		if body == self:
			continue
		if body.has_method("receive_hit"):
			var is_stunned: bool = ("ai_state" in body and int(body.ai_state) == 5) # EnemyBase.AIState.STUN (Vỡ Thế)
			var hd := HitData.new()
			hd.attacker = self
			hd.damage = damage + (16.0 if is_stunned else 0.0)
			hd.internal_damage = internal_dmg
			hd.posture_damage = 1.5 if (_combo_step == 3 and not upward) else 1.0
			hd.knockback = knock
			hd.direction = Vector2(facing * 0.35, -1.0).normalized() if upward else Vector2(facing, 0.0)
			hd.contact_point = (global_position + body.global_position) * 0.5 + Vector2(0, -24 if upward else -14)
			hd.is_talisman = is_talisman
			body.receive_hit(hd)
			hit_any = true
			if is_stunned:
				executed_any = true
				HitFeel.emit_ripple(hd.contact_point, 0.95)
				HitFeel.add_shake(2.2, 5)
				HitFeel.spawn_spark(hd.contact_point, Color(1.0, 0.42, 0.48), 7, 16.0)
				HitFeel.spawn_spark(hd.contact_point, Color(0.56, 0.98, 0.94), 6, 15.0)
	if hit_any:
		# GDD 8.2: Đòn đánh trúng nạp Linh lực; Kết Liễu khi địch Vỡ Thế nạp +25 Linh lực!
		if internal_damage > 0.0:
			internal_damage = maxf(0.0, internal_damage - (16.0 if jade_blood_siphon else 8.0))
		if executed_any and jade_royal_aegis:
			hp = minf(max_hp, hp + (18.0 if syn_shadow_aegis else 12.0))
		gain_qi(25 if executed_any else 4)
	else:
		# Subtle sword swing arc even on whiff (Nine Sols separates swing vs hit VFX)
		var arc_pos := global_position + (Vector2(facing * 10, -30) if upward else Vector2(facing * 16, -15))
		var arc_dir := Vector2(0, -1) if upward else Vector2(facing, 0)
		HitFeel.spawn_trail(arc_pos, arc_dir, Color(0.85, 0.92, 0.95, 0.65), 4, 15.0 if upward else 13.0)


# ==============================================================================
# PARRY / DEFLECT & UNBOUNDED COUNTER (Signature Nine Sols!)
# ==============================================================================
func _start_parry(from_wall: bool = false) -> void:
	_parry_buf = 0.0
	_parry_succeeded = false
	_parry_hold_time = 0.0
	if _last_parry_from_mouse and not from_wall and DisplayServer.get_name() != "headless":
		var move_px := Input.get_axis("move_left", "move_right")
		var mdx := get_global_mouse_position().x - global_position.x
		if move_px == 0.0 and absf(mdx) > 4.0:
			facing = 1 if mdx >= 0.0 else -1

	# Anti-spam command queue (SecondBrain [[nine-sols-input-buffer-values]])
	var spam_level := _parry_timestamps.size()
	var now := Time.get_ticks_msec() / 1000.0
	_parry_timestamps.append(now)

	var acc_win := 0.135 if spam_level == 0 else (0.100 if spam_level == 1 else 0.0)
	_parry_accurate_timer = acc_win
	_parry_active_timer = 0.24
	_state_timer = 0.26

	state = State.PARRY
	if is_on_floor():
		velocity.x *= 0.35
	else:
		velocity.y = minf(velocity.y, 40.0)

	if from_wall:
		_play_anim("WallParry", true)
	elif not is_on_floor():
		_play_anim("Parry_Sky", true)
	else:
		_play_anim("Parry_Ground", true)


func _tick_parry(delta: float) -> void:
	_state_timer -= delta
	_parry_accurate_timer = maxf(0.0, _parry_accurate_timer - delta)
	_parry_active_timer = maxf(0.0, _parry_active_timer - delta)

	if is_on_floor():
		velocity.x = move_toward(velocity.x, 0.0, 950.0 * delta)
	else:
		velocity.y = minf(velocity.y + gravity_up * 0.7 * delta, max_fall_speed)

	# Hold Parry -> Unbounded Counter Prepare (0.24s+ grounded)
	if is_on_floor() and Input.is_action_pressed("parry"):
		_parry_hold_time += delta
		if _parry_hold_time >= 0.22:
			state = State.PARRY_COUNTER_PREP
			_state_timer = 1.20
			_play_anim("ParryCounterPrepare", true)
			HitFeel.spawn_spark(global_position + Vector2(0, -14), Color(1.0, 0.42, 0.32), 4, 12.0)
			return

	# Parry-to-Parry & early cancels after successful deflect!
	if _parry_succeeded:
		if _parry_buf > 0.0:
			_start_parry()
			return
		if _state_timer <= 0.16:
			if _talisman_buf > 0.0 and can_ultimate and _ensure_qi(100):
				_start_talisman_dash()
				return
			if _attack_buf > 0.0:
				_start_attack()
				return
			if _jump_buf > 0.0:
				state = State.NORMAL
				return

	if _state_timer <= 0.0:
		if not _parry_succeeded:
			_parry_cd = 0.20 if is_on_floor() else 0.45
		state = State.NORMAL


func _tick_parry_counter_prep(delta: float) -> void:
	_state_timer -= delta
	velocity.x = move_toward(velocity.x, 0.0, 1200.0 * delta)
	if not Input.is_action_pressed("parry") or _state_timer <= 0.0:
		# Release Unbounded Counter!
		state = State.PARRY_COUNTER_ATK
		_state_timer = 0.28
		_parry_accurate_timer = 0.18
		_parry_active_timer = 0.22
		_play_anim("ParryCounterAttack", true)
		HitFeel.emit_ripple(global_position + Vector2(0, -14), 1.15)


func _tick_parry_counter_atk(delta: float) -> void:
	_state_timer -= delta
	_parry_accurate_timer = maxf(0.0, _parry_accurate_timer - delta)
	_parry_active_timer = maxf(0.0, _parry_active_timer - delta)
	velocity.x = move_toward(velocity.x, 0.0, 900.0 * delta)
	if _state_timer <= 0.0:
		state = State.NORMAL


# ==============================================================================
# DUAL-PURPOSE UNLOCKABLE SKILLS: PHÁ ẤN (E) & THIÊN GIÁNG TRỌNG KÍCH (S+E)
# ==============================================================================
func _start_seal_break() -> void:
	_seal_cd = 0.36
	state = State.SEAL_BREAK
	_state_timer = 0.26
	_attack_hit_done = false
	_apply_aim_facing(_last_skill_from_mouse)
	velocity.x = facing * (115.0 if is_on_floor() else 95.0)
	if not is_on_floor():
		velocity.y = minf(velocity.y, 12.0)
	_play_anim("ChargingAttack_Ground" if is_on_floor() else "ChargingAttack_Air", true)
	_sfx("seal_thrust")
	HitFeel.spawn_particles(global_position + Vector2(facing * 12, -14), Vector2(facing, 0), Color(1.0, 0.84, 0.48), 9, 75.0)


func _tick_seal_break(delta: float) -> void:
	_state_timer -= delta
	velocity.x = move_toward(velocity.x, 0.0, 760.0 * delta)
	if not is_on_floor():
		velocity.y = minf(velocity.y + attack_flow_gravity * delta, 130.0)
	if not _attack_hit_done and _state_timer <= 0.21:
		_attack_hit_done = true
		# Shatters enemy shields (is_talisman = true breaks shield guard_meter by +3 instantly!) AND breaks sealed gates / cracked walls!
		_perform_melee_hit(22.0 + attack_power_bonus, 10.0, 20.0, true, Vector2(40, 28))
		HitFeel.emit_ripple(global_position + Vector2(facing * 18, -14), 0.85)
		seal_break_thrust.emit(global_position, facing)
	if _state_timer <= 0.0:
		state = State.NORMAL


func _start_heavy_slam(spend_qi: bool) -> void:
	if spend_qi:
		qi = maxi(0, qi - 25)
		_emit_stats()
	state = State.HEAVY_SLAM
	_state_timer = 1.4
	_attack_hit_done = false
	_iframes_timer = maxf(_iframes_timer, 0.34)
	velocity = Vector2(0.0, 430.0)
	_play_anim("FastFall", true)
	HitFeel.spawn_particles(global_position + Vector2(0, -14), Vector2.DOWN, Color(0.55, 0.95, 0.92), 8, 90.0)


func _tick_heavy_slam(delta: float) -> void:
	_state_timer -= delta
	velocity.x = 0.0
	velocity.y = 440.0
	if is_on_floor() and not _attack_hit_done:
		_attack_hit_done = true
		_state_timer = 0.16
		velocity = Vector2.ZERO
		_play_anim("ChargingAttack_Ground", true)
		HitFeel.emit_ripple(global_position + Vector2(0, -6), 1.2)
		HitFeel.add_shake(3.2, 8)
		HitFeel.spawn_particles(global_position, Vector2.UP, Color(1.0, 0.78, 0.45), 14, 120.0)
		# AOE shockwave damages & stuns nearby ground enemies (apply damage first, then Stun so HURT doesn't overwrite STUN!)
		for e in get_tree().get_nodes_in_group("enemies"):
			if not is_instance_valid(e) or not e.visible:
				continue
			var dx := absf(e.global_position.x - global_position.x)
			var dy := absf(e.global_position.y - global_position.y)
			if dx <= 72.0 and dy <= 36.0:
				if e.has_method("receive_hit"):
					var hd := HitData.new()
					hd.attacker = self
					hd.damage = 28.0 + attack_power_bonus
					hd.internal_damage = 10.0
					hd.knockback = 18.0
					hd.direction = Vector2(1.0 if e.global_position.x >= global_position.x else -1.0, 0.0)
					hd.contact_point = e.global_position + Vector2(0, -12)
					hd.is_talisman = true
					e.receive_hit(hd)
				if is_instance_valid(e) and e.visible and ("hp" not in e or float(e.hp) > 0.0) and e.has_method("receive_tai_chi_kick"):
					e.receive_tai_chi_kick(self)
		heavy_slam_landed.emit(global_position)
		return
	if _attack_hit_done:
		velocity = Vector2.ZERO
		if _state_timer <= 0.0:
			state = State.NORMAL
	elif _state_timer <= 0.0:
		state = State.NORMAL


# ==============================================================================
# TUYỆT KỸ CẬN VỆ (I — 100 Linh lực, unlocked 3C)
# ==============================================================================
func _start_talisman_dash() -> void:
	_talisman_buf = 0.0
	_apply_aim_facing(_last_skill_from_mouse)
	qi = maxi(0, qi - 100)
	_emit_stats()
	state = State.TALISMAN_DASH
	_state_timer = 0.24
	_talisman_target = null
	_iframes_timer = maxf(_iframes_timer, 0.34)
	velocity = Vector2(facing * 310.0, 0.0)
	_play_anim("FooAttackInitDash", true)
	HitFeel.emit_ripple(global_position + Vector2(0, -14), 1.15)
	_spawn_dash_afterimage()


func _tick_talisman_dash(delta: float) -> void:
	_state_timer -= delta
	velocity.y = 0.0
	(attack_shape.shape as RectangleShape2D).size = Vector2(36, 30)
	attack_area.position = Vector2(facing * 14.0, -14.0)
	attack_area.force_update_transform()

	for body in attack_area.get_overlapping_bodies():
		if body != self and body.has_method("receive_talisman_detonate"):
			_talisman_target = body
			state = State.TALISMAN_DETONATE
			_state_timer = 0.28
			velocity = Vector2(-facing * 75.0, -65.0)
			_play_anim("FooAttackHit", true)
			HitFeel.freeze_node(self, 5)
			HitFeel.freeze_node(body, 6)
			return

	if _state_timer <= 0.0:
		# Even if not latching a single target, release an execution shockwave cleave around the swordsman!
		for e in get_tree().get_nodes_in_group("enemies"):
			if is_instance_valid(e) and e.visible and global_position.distance_to(e.global_position) <= 68.0 and e.has_method("receive_talisman_detonate"):
				e.receive_talisman_detonate(52.0 + attack_power_bonus * 1.5, self)
		HitFeel.emit_ripple(global_position + Vector2(facing * 16, -14), 1.25)
		velocity.x *= 0.4
		state = State.NORMAL


func _tick_talisman_detonate(delta: float) -> void:
	_state_timer -= delta
	velocity.x = move_toward(velocity.x, 0.0, 400.0 * delta)
	velocity.y = minf(velocity.y + gravity_up * 0.7 * delta, max_fall_speed)
	if is_instance_valid(_talisman_target) and _state_timer <= 0.14:
		var prim_pos := _talisman_target.global_position
		var dmg: float = _talisman_target.receive_talisman_detonate(58.0 + attack_power_bonus * 1.5, self)
		# Cleave shockwave to nearby enemies in the arena
		for e in get_tree().get_nodes_in_group("enemies"):
			if e != _talisman_target and is_instance_valid(e) and e.visible and prim_pos.distance_to(e.global_position) <= 84.0 and e.has_method("receive_talisman_detonate"):
				e.receive_talisman_detonate(38.0 + attack_power_bonus, self)
		Events.talisman_detonated.emit(prim_pos + Vector2(0, -16), dmg)
		HitFeel.add_shake(3.6, 8)
		_talisman_target = null
	if _state_timer <= 0.0:
		state = State.NORMAL


# ==============================================================================
# KIẾM KHÍ (Q — 25 Linh lực) & HỒI MÁU TỤ KHÍ (Giữ R — 33 Linh lực)
# ==============================================================================
func _start_bow() -> void:
	_apply_aim_facing(_last_skill_from_mouse)
	qi = maxi(0, qi - bow_qi_cost())
	_emit_stats()
	state = State.BOW
	_state_timer = 0.26
	_attack_hit_done = false
	velocity.x *= 0.25
	_play_anim("ShootArrow", true)


func _tick_bow(delta: float) -> void:
	_state_timer -= delta
	velocity.x = move_toward(velocity.x, 0.0, 600.0 * delta)
	if not is_on_floor():
		velocity.y = minf(velocity.y + attack_flow_gravity * delta, 120.0)
	if not _attack_hit_done and _state_timer <= 0.16:
		_attack_hit_done = true
		var arrow := Area2D.new()
		arrow.set_script(ARROW_SCRIPT)
		arrow.direction = float(facing)
		arrow.shooter = self
		arrow.resonant = can_echo_wave
		arrow.damage = 28.0 + (4.0 if jade_cloud_pierce else 0.0) + (6.0 if syn_focused_pierce else 0.0) + wave_bonus + attack_power_bonus * 0.5
		arrow.global_position = global_position + Vector2(facing * 14.0, -15.0)
		var arrow_host := get_tree().current_scene if get_tree().current_scene != null else get_parent()
		arrow_host.add_child(arrow)
		_sfx("wave")
		HitFeel.add_shake(1.8, 5)
	if _state_timer <= 0.0:
		state = State.NORMAL


func _start_heal() -> void:
	qi = maxi(0, qi - 33)
	_emit_stats()
	state = State.HEAL
	_state_timer = 0.53 if jade_calm_focus else 0.82
	_heal_done = false
	velocity = Vector2.ZERO
	_play_anim("Heal_Treatment", true)
	HitFeel.spawn_particles(global_position + Vector2(0, -14), Vector2.UP, Color(0.48, 0.94, 0.92), 14, 95.0)


func _tick_heal(delta: float) -> void:
	_state_timer -= delta
	velocity.x = 0.0
	if not _heal_done and _state_timer <= 0.14:
		_heal_done = true
		hp = minf(max_hp, hp + 30.0 + (6.0 if jade_calm_focus else 0.0) + heal_bonus)
		internal_damage = 0.0
		_emit_stats()
		_sfx("heal")
		HitFeel.spawn_spark(global_position + Vector2(0, -16), Color(0.52, 0.96, 0.92), 6, 14.0)
	if _state_timer <= 0.0:
		if Input.is_action_pressed("heal") and is_on_floor() and qi >= 33 and (hp < max_hp or internal_damage > 0.0):
			_start_heal()
		else:
			state = State.NORMAL


# ==============================================================================
# RECEIVING HITS & PARRY RESOLUTION
# ==============================================================================
func receive_hit(hit: HitData) -> bool:
	if state == State.DEAD:
		return false
	if _iframes_timer > 0.0 and state != State.PARRY and state != State.PARRY_COUNTER_ATK:
		return false

	# 1. Check Unbounded Counter (deflects Crimson Unblockable AND normal attacks with immediate counter-slash!)
	if state == State.PARRY_COUNTER_ATK and _parry_active_timer > 0.0:
		_parry_succeeded = true
		_parry_cd = 0.0
		_parry_timestamps.clear()
		gain_qi(20 if hit.is_crimson else 10)
		HitFeel.freeze_node(self, 6)
		if is_instance_valid(hit.attacker):
			if hit.attacker.has_method("on_parried_by_player"):
				hit.attacker.on_parried_by_player(self, true, true)
			if hit.attacker.has_method("receive_hit") and hit.attacker != self:
				var ch := HitData.new()
				ch.attacker = self
				ch.damage = 22.0 + attack_power_bonus
				ch.internal_damage = 10.0
				ch.knockback = 16.0
				ch.direction = Vector2(facing, 0.0)
				ch.contact_point = hit.attacker.global_position + Vector2(0, -14)
				hit.attacker.receive_hit(ch)
		Events.parry_triggered.emit(global_position + Vector2(facing * 8, -14), true, true)
		return false

	# 2. Check Standard Parry (cannot block Crimson attacks!)
	if state == State.PARRY and _parry_active_timer > 0.0 and not hit.is_crimson:
		var accurate := _parry_accurate_timer > 0.0
		_parry_succeeded = true
		_parry_cd = 0.0 # Reset cooldown on successful parry!
		if accurate:
			_parry_timestamps.clear()
			gain_qi(20)
			_play_anim("Parry_ABC" if is_on_floor() else "Parry_Sky", true)
			if syn_blood_counter:
				hp = minf(max_hp, hp + 8.0)
				internal_damage = 0.0
				_emit_stats()
			if jade_parry_shock and is_instance_valid(hit.attacker) and hit.attacker != self and hit.attacker.has_method("receive_hit"):
				var ph := HitData.new()
				ph.attacker = self
				ph.damage = 8.0 + attack_power_bonus * 0.35
				ph.internal_damage = 8.0
				ph.knockback = 8.0
				ph.direction = Vector2(facing, 0.0)
				ph.contact_point = hit.attacker.global_position + Vector2(0, -14)
				hit.attacker.receive_hit(ph)
				HitFeel.spawn_spark(ph.contact_point, Color(0.38, 0.96, 0.72), 6, 15.0)
		else:
			# Imperfect guard parry -> +10 Linh lực & yellow Internal Damage (recoverable by attacking back!)
			gain_qi(10)
			internal_damage = minf(hp - 1.0, internal_damage + hit.damage * 0.65)
			_internal_regen_delay = 2.2
			_play_anim("ParriedKnockBack", true)
			velocity.x = hit.direction.x * 95.0
		_emit_stats()
		HitFeel.freeze_node(self, 5 if accurate else 3)
		if is_instance_valid(hit.attacker) and hit.attacker.has_method("on_parried_by_player"):
			hit.attacker.on_parried_by_player(self, accurate, false)
		Events.parry_triggered.emit(global_position + Vector2(facing * 8, -14), accurate, false)
		return false

	# 3. Direct Hit! (GDD 8.1: Đang tụ khí hồi máu mà trúng đòn thì bị ngắt ngay!)
	if state == State.HEAL and not _heal_done:
		_heal_done = true
		HitFeel.spawn_particles(global_position + Vector2(0, -16), Vector2.UP, Color(1.0, 0.42, 0.48), 10, 95.0)
		Events.banner_message.emit("TỤ KHÍ HỒI MÁU BỊ NGẮT!", 1.5)
	var total_dmg := hit.damage + internal_damage * 0.5
	var g_world := get_parent()
	if g_world != null and "flags" in g_world and g_world.flags is Dictionary:
		var aegis_n := int(g_world.flags.get("aegis_charges", 0))
		if aegis_n > 0 and total_dmg > 1.0:
			g_world.flags["aegis_charges"] = aegis_n - 1
			total_dmg *= 0.30
			HitFeel.emit_ripple(global_position + Vector2(0, -14), 0.92)
			HitFeel.spawn_particles(global_position + Vector2(0, -14), Vector2.UP, Color(1.0, 0.86, 0.42), 14, 115.0)
			Events.banner_message.emit("Hộ Tâm Phù hộ mệnh (-70%% sát thương)   •   Còn %d lá" % (aegis_n - 1), 2.2)
			if g_world.has_method("save"):
				g_world.save()
	internal_damage = 0.0
	hp = maxf(0.0, hp - total_dmg)
	_iframes_timer = 0.95
	_emit_stats()

	var is_kill := hp <= 0.0
	_sfx("hurt")
	HitFeel.register_hit(hit.attacker, self, sprite, global_position + Vector2(0, -14), hit.direction, total_dmg, is_kill, hit.knockback, Color(0.95, 0.28, 0.30))

	if is_kill:
		state = State.DEAD
		_play_anim("Die", true)
		Events.player_died.emit()
		get_tree().create_timer(1.25).timeout.connect(_respawn_at_root_node)
	else:
		state = State.HURT
		_state_timer = 0.28
		velocity = Vector2(hit.direction.x * 110.0, -95.0)
		_play_anim("BigHurt_Backflip" if hit.is_crimson else ("Hurt" if is_on_floor() else "Hurt_AirKnockBack"), true)
	return true


func _tick_hurt(delta: float) -> void:
	_state_timer -= delta
	velocity.x = move_toward(velocity.x, 0.0, 520.0 * delta)
	velocity.y = minf(velocity.y + gravity_down * delta, max_fall_speed)
	if _state_timer <= 0.0:
		state = State.NORMAL


func rest_at_root_node(node_pos: Vector2) -> void:
	respawn_point = node_pos
	hp = max_hp
	internal_damage = 0.0
	pipes = max_pipes
	arrows = max_arrows
	qi = max_qi
	_emit_stats()
	HitFeel.emit_ripple(global_position + Vector2(0, -14), 0.9)
	HitFeel.spawn_particles(global_position + Vector2(0, -14), Vector2.UP, Color(0.62, 0.98, 0.85), 18, 120.0)
	Events.banner_message.emit("ĐÃ NGHỈ TẠI ĐÈN TRẤN HỒN - HỒI ĐẦY MÁU & LINH LỰC", 2.2)


func apply_jade_upgrade() -> void:
	max_qi = mini(150, max_qi + 25)
	qi = max_qi
	attack_power_bonus += 6.0
	_emit_stats()
	HitFeel.emit_ripple(global_position + Vector2(0, -14), 1.2)
	Events.banner_message.emit("NHẬN CỔ NGỌC: +25 LINH LỰC TỐI ĐA & +6 SỨC CHÉM", 3.0)


func _respawn_at_root_node() -> void:
	ScreenTransition.fade_and_call(func():
		global_position = respawn_point
		velocity = Vector2.ZERO
		hp = max_hp
		internal_damage = 0.0
		pipes = max_pipes
		arrows = max_arrows
		qi = max_qi
		state = State.NORMAL
		_iframes_timer = 0.8
		_play_anim("Idle", true)
		_emit_stats()
		Events.player_respawned.emit(respawn_point)
	)


func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventMouseButton and event.pressed:
		if InputMap.has_action("attack") and InputMap.action_has_event("attack", event):
			_last_attack_from_mouse = true
		elif event.button_index == MOUSE_BUTTON_LEFT:
			_last_attack_from_mouse = true
		if InputMap.has_action("parry") and InputMap.action_has_event("parry", event):
			_last_parry_from_mouse = true
		elif event.button_index == MOUSE_BUTTON_RIGHT:
			_last_parry_from_mouse = true
		if (InputMap.has_action("bow") and InputMap.action_has_event("bow", event)) or (InputMap.has_action("talisman") and InputMap.action_has_event("talisman", event)) or (InputMap.has_action("interact") and InputMap.action_has_event("interact", event)):
			_last_skill_from_mouse = true
	elif event is InputEventKey and event.pressed and not event.echo:
		if InputMap.has_action("attack") and InputMap.event_is_action(event, "attack"):
			_last_attack_from_mouse = false
		if InputMap.has_action("parry") and InputMap.event_is_action(event, "parry"):
			_last_parry_from_mouse = false
		if (InputMap.has_action("bow") and InputMap.event_is_action(event, "bow")) or (InputMap.has_action("talisman") and InputMap.event_is_action(event, "talisman")) or (InputMap.has_action("interact") and InputMap.event_is_action(event, "interact")):
			_last_skill_from_mouse = false
		if event.keycode == KEY_F3:
			use_baked_attack_vfx = not use_baked_attack_vfx
			Events.banner_message.emit(
				"HIỆU ỨNG CHÉM: GẮN SẴN TRONG SPRITE" if use_baked_attack_vfx else "HIỆU ỨNG CHÉM: THÂN KIẾM SĨ SẠCH",
				1.6
			)

func _update_visuals() -> void:
	sprite.flip_h = (facing < 0)
	# Subtle physics-driven landing squash recovery keeping foot baseline locked at exact 0.00px!
	var sx := dark_samurai_scale * (1.0 + _land_squash * 0.08)
	var sy := dark_samurai_scale * (1.0 - _land_squash * 0.08)
	sprite.scale = Vector2(sx, sy)
	sprite.position = Vector2(0.0, -49.0 * sy)
	if sprite.material is ShaderMaterial:
		var sm := sprite.material as ShaderMaterial
		var alpha := 1.0
		if _iframes_timer > 0.0 and _spawn_grace_timer <= 0.0 and state != State.DASH and state != State.TALISMAN_DASH:
			alpha = 0.35 if (int(Time.get_ticks_msec() / 55) % 2 == 0) else 1.0
		sm.set_shader_parameter("iframes_alpha", alpha)
		sm.set_shader_parameter("crimson_telegraph", 0.55 if state == State.PARRY_COUNTER_PREP else 0.0)
