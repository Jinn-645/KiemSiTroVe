class_name MetroidvaniaCamera
extends Camera2D
## Modern Live Metroidvania Camera2D (Hollow Knight / Nine Sols / Blasphemous standard):
## - Physics-synced after player locomotion (zero pixel jitter)
## - Velocity-weighted directional look-ahead with combat turn hysteresis
## - Platform-snap vertical grounding + fall-ahead anticipation (no blind drops)
## - Natural Hold W/S vertical peek when grounded & idle (smooth scout pan + subtle zoom)
## - Multi-target AABB framing + exponential tactical zoom in Arena / Boss fights
## - Coherent FastNoiseLite Trauma^2 screen shake & micro impact zoom punch (Events-driven)
## - Zoom-aware smooth boundary clamping (limit_smoothed = true, zero out-of-bounds edges)

@export var target: Node2D
@export var follow_rate_x: float = 7.2
@export var follow_rate_y_ground: float = 7.8
@export var follow_rate_y_air: float = 4.6
@export var follow_rate_y_fall: float = 8.5
@export var idle_lead_x: float = 20.0
@export var run_lead_x: float = 46.0
@export var dash_lead_x: float = 62.0
@export var look_ahead_rate: float = 4.4
@export var turn_hysteresis: float = 0.13
@export var vertical_offset: float = -22.0
@export var air_dead_zone_up: float = 28.0
@export var air_dead_zone_down: float = 16.0
@export var fall_ahead_max: float = 54.0
@export var peek_delay: float = 0.24
@export var peek_up_px: float = -64.0
@export var peek_down_px: float = 68.0
@export var poi_near: float = 48.0
@export var poi_far: float = 148.0
@export var poi_pull: float = 0.38
@export var zoom_rate: float = 5.2

var game = null # Optional journey controller reference for arena/testing awareness

var _lead_x: float = 0.0
var _committed_dir: float = 1.0
var _turn_timer: float = 0.0
var _grounded_anchor_y: float = 0.0
var _fall_offset_y: float = 0.0
var _peek_hold_time: float = 0.0
var _peek_dir: float = 0.0 # -1 up, +1 down, 0 neutral
var _peek_offset_y: float = 0.0
var _focus_pos: Vector2 = Vector2.ZERO
var _target_zoom: float = 1.0
var _zoom_pulse: float = 0.0
var _current_zoom: float = 1.0

# Coherent FastNoiseLite Trauma Shake (godot-camera-systems standard — no raw randf!)
var _noise := FastNoiseLite.new()
var _noise_time: float = 0.0
var _trauma: float = 0.0
var _trauma_decay: float = 2.6
var _max_shake_px: float = 7.5
var _recoil_offset: Vector2 = Vector2.ZERO
var _legacy_shake_offset: Vector2 = Vector2.ZERO

## Read-only peek state for subtle HUD indicator (-1 looking up, +1 looking down, 0 idle)
func get_peek_state() -> int:
	if absf(_peek_offset_y) < 12.0:
		return 0
	return -1 if _peek_offset_y < 0.0 else 1

func get_trauma() -> float:
	return _trauma

func _ready() -> void:
	process_callback = Camera2D.CAMERA2D_PROCESS_PHYSICS
	process_physics_priority = 50 # Always runs AFTER player physics & move_and_slide
	position_smoothing_enabled = false
	limit_smoothed = true
	_noise.noise_type = FastNoiseLite.TYPE_SIMPLEX_SMOOTH
	_noise.frequency = 0.85
	_noise.seed = 4729

	if Events and not Events.parry_triggered.is_connected(_on_parry_triggered):
		Events.parry_triggered.connect(_on_parry_triggered)
	if Events and not Events.talisman_detonated.is_connected(_on_talisman_detonated):
		Events.talisman_detonated.connect(_on_talisman_detonated)

	if is_instance_valid(target):
		if "facing" in target and float(target.facing) != 0.0:
			_committed_dir = signf(float(target.facing))
		_lead_x = _committed_dir * idle_lead_x
		_grounded_anchor_y = target.global_position.y + vertical_offset
		_focus_pos = _clamp_focus(Vector2(target.global_position.x + _lead_x, _grounded_anchor_y), 1.0)
		global_position = _focus_pos.round()

func _exit_tree() -> void:
	if Events and Events.parry_triggered.is_connected(_on_parry_triggered):
		Events.parry_triggered.disconnect(_on_parry_triggered)
	if Events and Events.talisman_detonated.is_connected(_on_talisman_detonated):
		Events.talisman_detonated.disconnect(_on_talisman_detonated)

func _on_parry_triggered(_world_pos: Vector2, accurate: bool, is_unbounded: bool) -> void:
	if is_unbounded:
		pulse_zoom(0.055)
		add_trauma(0.72)
	elif accurate:
		pulse_zoom(0.036)
		add_trauma(0.45)
	else:
		add_trauma(0.24)

func _on_talisman_detonated(_world_pos: Vector2, _damage: float) -> void:
	pulse_zoom(0.048)
	add_trauma(0.68)

## Signal/HitFeel entry point for trauma-based coherent noise shake + optional directional recoil.
func add_trauma(amount: float, kick_dir: Vector2 = Vector2.ZERO) -> void:
	_trauma = clampf(_trauma + amount, 0.0, 1.0)
	if kick_dir.length_squared() > 0.001:
		_recoil_offset = (_recoil_offset + kick_dir.normalized() * clampf(amount * 5.0, 1.0, 4.5)).limit_length(5.5)

## Tactile micro punch-in zoom pulse (springs smoothly back via exponential decay).
func pulse_zoom(boost: float) -> void:
	_zoom_pulse = clampf(maxf(_zoom_pulse, boost), 0.0, 0.075)

## Backwards-compatible fallback setter for non-trauma callers.
func set_shake_offset(off: Vector2) -> void:
	_legacy_shake_offset = off.round()

func _min_safe_zoom() -> float:
	var rw := maxf(640.0, float(limit_right - limit_left))
	var rh := maxf(360.0, float(limit_bottom - limit_top))
	return clampf(maxf(640.0 / rw, 360.0 / rh), 0.85, 1.0)

func _clamp_focus(pos: Vector2, z: float) -> Vector2:
	var safe_z := maxf(0.5, z)
	var half := Vector2(320.0, 180.0) / safe_z
	var rw := float(limit_right - limit_left)
	var rh := float(limit_bottom - limit_top)
	if rw >= half.x * 2.0:
		pos.x = clampf(pos.x, float(limit_left) + half.x, float(limit_right) - half.x)
	else:
		pos.x = float(limit_left) + rw * 0.5
	if rh >= half.y * 2.0:
		pos.y = clampf(pos.y, float(limit_top) + half.y, float(limit_bottom) - half.y)
	else:
		pos.y = float(limit_top) + rh * 0.5
	return pos

func _compute_combat_framing(player_pos: Vector2) -> Dictionary:
	var in_arena: bool = (game != null and "wave" in game and game.wave >= 0)
	var focus_pull := Vector2.ZERO
	var desired_zoom := 1.0
	var closest_dist := 340.0
	var threat_pos := Vector2.ZERO
	var found_threat := false
	var is_boss_threat := false

	for e in get_tree().get_nodes_in_group("enemies"):
		if not is_instance_valid(e) or not e.visible:
			continue
		if "hp" in e and float(e.hp) <= 0.0:
			continue
		var d: float = player_pos.distance_to(e.global_position)
		var boss_like: bool = in_arena or ("max_hp" in e and float(e.max_hp) >= 120.0)
		var max_range: float = 380.0 if boss_like else 230.0
		if d < max_range and (d < closest_dist or (boss_like and not is_boss_threat)):
			closest_dist = d
			threat_pos = e.global_position
			found_threat = true
			is_boss_threat = boss_like

	if found_threat:
		var delta_vec := threat_pos - player_pos
		var weight := 0.28 if is_boss_threat else 0.14
		focus_pull = Vector2(
			clampf(delta_vec.x * weight, -72.0, 72.0),
			clampf(delta_vec.y * (weight * 0.65), -34.0, 26.0)
		)
		if is_boss_threat:
			# Smooth tactical zoom-out so both swordsman and boss telegraphs stay framed!
			var span_factor := clampf((absf(delta_vec.x) - 110.0) / 210.0, 0.0, 1.0)
			desired_zoom = lerpf(0.95, 0.90, span_factor)

	return {"pull": focus_pull, "zoom": desired_zoom, "in_combat": found_threat and is_boss_threat}

func _physics_process(delta: float) -> void:
	if not is_instance_valid(target):
		return

	var vel := Vector2.ZERO
	var grounded := false
	var dashing := false
	var idle_normal := true
	if target is CharacterBody2D:
		var body := target as CharacterBody2D
		vel = body.velocity
		grounded = body.is_on_floor()
	if "state" in target:
		dashing = (target.state == YiPlayer.State.DASH)
		idle_normal = (target.state == YiPlayer.State.NORMAL)

	# 1. Velocity-weighted directional look-ahead with combat turn hysteresis
	var desired_dir := _committed_dir
	if absf(vel.x) > 28.0:
		desired_dir = signf(vel.x)
	elif "facing" in target and float(target.facing) != 0.0:
		desired_dir = signf(float(target.facing))

	if desired_dir != _committed_dir:
		if absf(vel.x) > 75.0 or dashing:
			_committed_dir = desired_dir
			_turn_timer = 0.0
		else:
			_turn_timer += delta
			if _turn_timer >= turn_hysteresis:
				_committed_dir = desired_dir
				_turn_timer = 0.0
	else:
		_turn_timer = 0.0

	var lead_mag := idle_lead_x
	if dashing:
		lead_mag = dash_lead_x
	elif absf(vel.x) > 24.0:
		var spd_t := clampf((absf(vel.x) - 24.0) / 96.0, 0.0, 1.0)
		lead_mag = lerpf(idle_lead_x, run_lead_x, spd_t)
	var goal_lead := _committed_dir * lead_mag
	_lead_x += (goal_lead - _lead_x) * (1.0 - exp(-look_ahead_rate * delta))

	# 2. Natural Hold W / S vertical live camera peek (only when grounded, idle & not running automated tests)
	var testing_now: bool = (game != null and "testing" in game and game.testing)
	var can_peek: bool = grounded and idle_normal and absf(vel.x) < 12.0 and not testing_now
	var raw_peek := 0.0
	if can_peek:
		if Input.is_action_pressed("move_up") and not Input.is_action_pressed("move_down"):
			raw_peek = -1.0
		elif Input.is_action_pressed("move_down") and not Input.is_action_pressed("move_up"):
			raw_peek = 1.0
	if raw_peek != 0.0 and raw_peek == _peek_dir:
		_peek_hold_time += delta
	elif raw_peek != 0.0:
		_peek_dir = raw_peek
		_peek_hold_time = 0.0
	else:
		_peek_dir = 0.0
		_peek_hold_time = 0.0

	var target_peek_y := 0.0
	var peek_zoom := 1.0
	if _peek_dir != 0.0 and _peek_hold_time >= peek_delay:
		target_peek_y = peek_up_px if _peek_dir < 0.0 else peek_down_px
		peek_zoom = 0.955
	var peek_rate := 5.8 if target_peek_y != 0.0 else 9.5
	_peek_offset_y += (target_peek_y - _peek_offset_y) * (1.0 - exp(-peek_rate * delta))

	# 3. Platform-snap vertical grounding + fall-ahead anticipation (eliminates blind drops!)
	var ppos := target.global_position
	var desired_y := ppos.y + vertical_offset
	if grounded:
		_grounded_anchor_y = desired_y
		_fall_offset_y += (0.0 - _fall_offset_y) * (1.0 - exp(-10.0 * delta))
	else:
		var dy_anchor := desired_y - _grounded_anchor_y
		if dy_anchor < -air_dead_zone_up:
			_grounded_anchor_y = desired_y + air_dead_zone_up
		elif dy_anchor > air_dead_zone_down:
			_grounded_anchor_y = desired_y - air_dead_zone_down
		var fall_goal := 0.0
		if vel.y > 165.0:
			fall_goal = clampf((vel.y - 165.0) / 260.0, 0.0, 1.0) * fall_ahead_max
		_fall_offset_y += (fall_goal - _fall_offset_y) * (1.0 - exp(-7.5 * delta))

	# 4. Multi-target Combat / Boss AABB framing + POI pull
	var combat := _compute_combat_framing(ppos)
	var combat_pull: Vector2 = combat.pull
	var base_lead := _lead_x * (0.45 if combat.in_combat else 1.0)

	var poi_shift := Vector2.ZERO
	if not combat.in_combat:
		for poi in get_tree().get_nodes_in_group("camera_poi"):
			if poi is Node2D:
				var diff: Vector2 = (poi as Node2D).global_position - ppos
				var d := diff.length()
				if d < poi_far:
					var w := smoothstep(poi_far, poi_near, d) * poi_pull
					poi_shift += diff * w

	# 5. Exponential dynamic zoom (combat / peek / micro impact punch-in, safely bounded to room limits!)
	_zoom_pulse += (0.0 - _zoom_pulse) * (1.0 - exp(-11.5 * delta))
	var min_z := _min_safe_zoom()
	_target_zoom = maxf(min_z, minf(float(combat.zoom), peek_zoom)) + _zoom_pulse
	_current_zoom += (_target_zoom - _current_zoom) * (1.0 - exp(-zoom_rate * delta))
	zoom = Vector2.ONE * _current_zoom

	# 6. Combine goal & apply independent horizontal / vertical exponential damping
	# Clamp base focus BEFORE adding W/S peek so looking up from ground floor (or down from high ledges)
	# always delivers the full peek travel instead of being absorbed by bottom/top limit slack!
	var base_goal := _clamp_focus(Vector2(
		ppos.x + base_lead + combat_pull.x + poi_shift.x,
		_grounded_anchor_y + _fall_offset_y + combat_pull.y + poi_shift.y
	), _current_zoom)
	var goal := _clamp_focus(base_goal + Vector2(0.0, _peek_offset_y), _current_zoom)

	var rate_y := follow_rate_y_ground if grounded else (follow_rate_y_fall if vel.y > 165.0 else follow_rate_y_air)
	if absf(_peek_offset_y) > 4.0:
		rate_y = maxf(rate_y, 7.5)
	_focus_pos.x += (goal.x - _focus_pos.x) * (1.0 - exp(-follow_rate_x * delta))
	_focus_pos.y += (goal.y - _focus_pos.y) * (1.0 - exp(-rate_y * delta))
	_focus_pos = _clamp_focus(_focus_pos, _current_zoom)
	global_position = _focus_pos.round()

	# 7. Coherent FastNoiseLite Trauma^2 Screen Shake + Recoil on offset ONLY (decays in real time during hit-stop & respects comfort toggle!)
	var real_dt := delta / maxf(Engine.time_scale, 0.01)
	var shake_mult: float = HitFeel.shake_scale if HitFeel else 1.0
	var shake_vec := Vector2.ZERO
	if _trauma > 0.001:
		_noise_time += real_dt * 42.0
		var mag := _trauma * _trauma * _max_shake_px * shake_mult
		shake_vec.x = _noise.get_noise_2d(_noise_time, 11.7) * mag
		shake_vec.y = _noise.get_noise_2d(37.3, _noise_time) * mag
		_trauma = maxf(0.0, _trauma - _trauma_decay * real_dt)
	_recoil_offset = _recoil_offset.lerp(Vector2.ZERO, 1.0 - exp(-18.0 * real_dt))
	offset = ((shake_vec + _recoil_offset * shake_mult) + _legacy_shake_offset).round()
