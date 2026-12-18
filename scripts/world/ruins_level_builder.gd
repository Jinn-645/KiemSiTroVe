class_name RuinsLevelBuilder
extends Node2D
## Autumn temple route. F1 goes to the clock tower. F2 returns here.
const Layout = preload("res://scripts/world/momiji_layout.gd")
const PassArt = preload("res://scripts/world/momiji_pass.gd")
const ZONES := ["Momiji Pass", "The Jade Stair", "Mirror Court"]
const YI_SCENE := preload("res://scenes/player/yi_player.tscn")
const MINION_SCENE := preload("res://scenes/enemies/enemy_minion.tscn")
const SPEARMAN_SCENE := preload("res://scenes/enemies/enemy_spearman.tscn")
const GUNBOY_SCENE := preload("res://scenes/enemies/enemy_gunboy.tscn")

const WORLD_W := 2064
const WORLD_H := 360

var _player: YiPlayer
var _camera: MetroidvaniaCamera
var _arena_gate: StaticBody2D
var _arena_started := false
var _arena_cleared := false
var _arena_enemies: Array[Node] = []
var _current_zone := ""
var _hd_enemies_enabled := true


func _unhandled_key_input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and not event.echo:
		if event.keycode == KEY_F3:
			ScreenTransition.fade_and_call(func():
				get_tree().change_scene_to_file("res://scenes/world/journey.tscn")
			)
		elif event.keycode == KEY_T:
			_hd_enemies_enabled = not _hd_enemies_enabled
			for e in get_tree().get_nodes_in_group("enemies"):
				if e.has_method("set_hd_art_mode"):
					e.set_hd_art_mode(_hd_enemies_enabled)
			Events.banner_message.emit(
				"ENEMY ART: ORIGINAL HD (NON-PIXEL)" if _hd_enemies_enabled else "ENEMY ART: PIXEL-COOKED",
				2.0
			)
		elif event.keycode == KEY_F1:
			ScreenTransition.fade_and_call(func():
				get_tree().change_scene_to_file("res://scenes/world/main_level.tscn")
			)


func _ready() -> void:
	var pass_art := PassArt.new()
	pass_art.name = "MomijiPass"
	add_child(pass_art)
	_build_exact_physics_geometry()
	_place_water_pools()
	_place_interactables_and_gates()
	_spawn_player_and_camera()
	_spawn_enemies()
	_setup_hud()
	Events.enemy_killed.connect(_on_enemy_killed)
	Events.player_respawned.connect(_on_player_respawned)
	_current_zone = ZONES[0]
	Events.zone_entered.emit(_current_zone)


func _add_solid_rect(x0: float, y0: float, w: float, h: float) -> void:
	var sb := StaticBody2D.new()
	sb.collision_layer = 1
	sb.collision_mask = 0
	var col := CollisionShape2D.new()
	var sh := RectangleShape2D.new()
	sh.size = Vector2(w, h)
	col.shape = sh
	col.position = Vector2(x0 + w * 0.5, y0 + h * 0.5)
	sb.add_child(col)
	add_child(sb)


func _add_solid_poly(pts: PackedVector2Array) -> void:
	var sb := StaticBody2D.new()
	sb.collision_layer = 1
	sb.collision_mask = 0
	var col := CollisionPolygon2D.new()
	col.polygon = pts
	sb.add_child(col)
	add_child(sb)


func _add_oneway_rect(x0: float, y0: float, w: float) -> void:
	var sb := StaticBody2D.new()
	sb.collision_layer = 32
	sb.collision_mask = 0
	var col := CollisionShape2D.new()
	var sh := RectangleShape2D.new()
	sh.size = Vector2(w, 6.0)
	col.shape = sh
	col.one_way_collision = true
	col.position = Vector2(x0 + w * 0.5, y0 + 3.0)
	sb.add_child(col)
	add_child(sb)


func _build_exact_physics_geometry() -> void:
	_add_solid_rect(-16, -16, 16, WORLD_H + 32)
	_add_solid_rect(WORLD_W, -16, 16, WORLD_H + 32)
	_add_solid_rect(0, -16, WORLD_W, 16)
	var path := PackedVector2Array()
	for xy in Layout.FLOOR:
		path.append(Vector2(xy[0], xy[1]))
	path.append(Vector2(WORLD_W, WORLD_H + 16))
	path.append(Vector2(0, WORLD_H + 16))
	_add_solid_poly(path)
	for deck in Layout.DECKS:
		_add_oneway_rect(deck[0], deck[1], deck[2])


func _place_water_pools() -> void:
	for span in Layout.WATER:
		var water := WaterPool.new()
		water.setup(Vector2(span[0], span[1]), Vector2(span[2], WORLD_H - span[1]))
		add_child(water)


func _place_interactables_and_gates() -> void:
	var rn := InteractableProp.new()
	rn.setup(InteractableProp.Kind.ROOT_NODE, Layout.ROOT)
	rn.set_map_art(PassArt.RELICS, Rect2(164,14,237,424), 46)
	add_child(rn)

	var jade := InteractableProp.new()
	jade.setup(InteractableProp.Kind.JADE_RELIC, Layout.JADE)
	jade.set_map_art(PassArt.RELICS, Rect2(677,42,184,370), 29)
	add_child(jade)

	var seal := InteractableProp.new()
	seal.setup(InteractableProp.Kind.SOL_SEAL, Layout.SEAL)
	seal.set_map_art(PassArt.RELICS, Rect2(1076,24,364,416), 58)
	add_child(seal)

	_arena_gate = StaticBody2D.new()
	_arena_gate.position = Vector2(1288, 248)
	_arena_gate.collision_layer = 1
	var col := CollisionShape2D.new()
	var sh := RectangleShape2D.new()
	sh.size = Vector2(16, 96)
	col.shape = sh
	_arena_gate.add_child(col)
	var spr := Sprite2D.new()
	spr.texture = PassArt.RELICS
	spr.region_enabled = true
	spr.region_rect = Rect2(214,494,138,502)
	spr.scale = Vector2.ONE * (96.0 / 502.0)
	spr.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_arena_gate.add_child(spr)
	_arena_gate.visible = false
	_arena_gate.process_mode = Node.PROCESS_MODE_DISABLED
	add_child(_arena_gate)


func _spawn_player_and_camera() -> void:
	_player = YI_SCENE.instantiate() as YiPlayer
	_player.position = Layout.SPAWN
	add_child(_player)

	_camera = MetroidvaniaCamera.new()
	_camera.name = "MetroidvaniaCamera"
	_camera.target = _player
	_camera.limit_left = 0
	_camera.limit_top = 0
	_camera.limit_right = WORLD_W
	_camera.limit_bottom = WORLD_H
	add_child(_camera)
	_camera.make_current()


func _spawn_enemies() -> void:
	# Room 0: Momiji Pass
	_add_enemy(MINION_SCENE, Vector2(339, 296), false)
	_add_enemy(GUNBOY_SCENE, Vector2(290, 202), false)

	# Room 1: The Jade Stair
	_add_enemy(MINION_SCENE, Vector2(920, 296), false)
	_add_enemy(SPEARMAN_SCENE, Vector2(1110, 296), false)
	_add_enemy(GUNBOY_SCENE, Vector2(898, 184), false)

	# Room 2: Mirror Court
	_add_enemy(MINION_SCENE, Vector2(1420, 296), true)
	_add_enemy(SPEARMAN_SCENE, Vector2(1600, 270), true)
	_add_enemy(GUNBOY_SCENE, Vector2(1790, 214), true)


func _add_enemy(scene: PackedScene, pos: Vector2, is_arena: bool) -> void:
	var e := scene.instantiate()
	e.position = pos
	add_child(e)
	if is_arena:
		_arena_enemies.append(e)


func _setup_hud() -> void:
	var hud := PixelHUD.new()
	hud.name = "PixelHUD"
	add_child(hud)


# The checkpoint is west of the arena. Allow re-entry after a defeat.
func _on_player_respawned(_at: Vector2) -> void:
	if _arena_started and not _arena_cleared:
		_arena_started = false
		_arena_gate.visible = false
		_arena_gate.process_mode = Node.PROCESS_MODE_DISABLED
		Events.arena_locked.emit(false)


func _on_enemy_killed(_etype: String, _pos: Vector2) -> void:
	if _arena_started and not _arena_cleared:
		var alive := 0
		for e in _arena_enemies:
			if is_instance_valid(e) and e.visible:
				alive += 1
		if alive == 0:
			_arena_cleared = true
			_arena_gate.visible = false
			_arena_gate.process_mode = Node.PROCESS_MODE_DISABLED
			Events.arena_locked.emit(false)
			Events.banner_message.emit("MIRROR GUARD DEFEATED - CLAIM THE SOL SEAL!", 3.5)


func _physics_process(_delta: float) -> void:
	if not is_instance_valid(_player):
		return
	var px := _player.global_position.x

	var z: String = ZONES[0] if px < 640.0 else (ZONES[1] if px < 1280.0 else ZONES[2])
	if z != _current_zone:
		_current_zone = z
		Events.zone_entered.emit(z)

	if not _arena_started and px >= 1330.0:
		_arena_started = true
		_arena_gate.visible = true
		_arena_gate.process_mode = Node.PROCESS_MODE_INHERIT
		Events.arena_locked.emit(true)
		Events.banner_message.emit("THE MIRROR GUARD AWAKENS!", 2.5)
