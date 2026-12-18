extends Node2D
## Room changes rebuild the active layer, leaving only the route and the HUD alive.
const Rooms = preload("res://scripts/journey/rooms.gd")
const Stage = preload("res://scripts/journey/scenery.gd")
const Chart = preload("res://scripts/journey/chart.gd")
const PLAYER = preload("res://scenes/player/yi_player.tscn")
const FOES = [preload("res://scenes/enemies/enemy_minion.tscn"),
	preload("res://scenes/enemies/enemy_spearman.tscn"),preload("res://scenes/enemies/enemy_gunboy.tscn")]
const SAVE := "user://demo75_route_v1.json"
const REWARDS := {
	"life":"Thể lực tối đa +20",
	"focus":"Linh lực tối đa +25",
	"echo":"Hồi Âm Kiếm Khí   •   Kiếm Khí (Q) cắt cầu phép & rung chuông đồng",
	"slam":"Thiên Giáng Trọng Kích   •   S + E trên không nện choáng & phá sàn mục",
	"mark":"Ấn Ký Sự Thật",
	"end":"Lõi Nghi Lễ"
}
const SEAL_RECORDS := {
	"1E": "Ấn Ký 1/3: \"Phong tỏa ngoại ô từ đêm nay. Ai hỏi thì nói làng có dịch. Người thì chở lên đền cổ, đủ số mới thôi.\"",
	"2F": "Ấn Ký 2/3: \"Chuông phải ngân đủ ba hồi mỗi đêm. Thiếu một hồi, ông tự lên kinh mà giải thích.\"",
	"3D": "Ấn Ký 3/3: \"Hôm nay bệ hạ mở mắt được một lúc, gọi đúng tên ta. Tuần sau thêm bốn mươi người nữa là đủ.\""
}
var id := ""
var cfg: Dictionary
const Trails = preload("res://scripts/journey/trails.gd")
const Ascent = preload("res://scripts/journey/ascent.gd")
const Grounds=preload("res://scripts/journey/grounds.gd")
const Arenas=preload("res://scripts/journey/arenas.gd")
const Secrets=preload("res://scripts/journey/secrets.gd")
const Traps=preload("res://scripts/journey/traps.gd")
const Wisp=preload("res://scripts/journey/wisp.gd")
const NPCs=preload("res://scripts/journey/npcs.gd")
const Jades=preload("res://scripts/journey/jades.gd")
const Shortcuts=preload("res://scripts/journey/shortcuts.gd")
const GameSettings=preload("res://scripts/journey/game_settings.gd")
const BgmDirector=preload("res://scripts/journey/bgm_director.gd")
const Economy=preload("res://scripts/journey/economy.gd")
const MAIN_MENU_SCENE := preload("res://scenes/ui/main_menu_ui.tscn")
const GridPathfinder=preload("res://scripts/journey/grid_pathfinder.gd")
const TouchPad=preload("res://scripts/journey/touch_pad.gd")
var ground:Grounds
var battle:Arenas
var secret:Secrets
var traps:Traps
var wisp:Wisp
var npcs:NPCs
var jades:Jades
var shortcuts:Shortcuts
var economy:Economy
var bgm:BgmDirector
var main_menu
var touch_pad:TouchPad
var safe_save:=false
var tutorial_active:=false
var tutorial_steps:=[false,false,false,false,false]
var wisp_memory:={}
const FIVE_STOPS={"1A":[104,254],"2A":[220,286],"2B":[428,198],"2C":[680,286],"3B":[248,230]}
var five:=false
var footwork:=false
var preview_stops:Dictionary=Grounds.STOPS
var safe_floor:=Vector2.ZERO
var closing:=false
var perfect_guards:=0
var deflections:=0
var ascent: Ascent
var climb:=false
var trail: Trails
var trial:=false
var sound:=preload("res://scripts/journey/route_sound.gd").new()
var stage: Stage
var actor: YiPlayer
var hud: Chart
var overlay: CanvasLayer
var flags := {}
var checkpoint := ""
var wave := -1
var bounced := 0.0
var room_elapsed := 0.0
var roster := []
var squad := []
var changing := false
var message := ""
var timer := 0.0
var testing := false
var tour := false
var review_unlocked := false
var hd := false

# F and C are secondary aliases in the two older maps. Keep I and Shift for combat here.
var secondary := {}
func _enter_tree() -> void:
	for action in ["talisman","dash"]:
		for event in InputMap.action_get_events(action):
			if event is InputEventKey and event.keycode in [KEY_F,KEY_C]:
				secondary[action]=event
				InputMap.action_erase_event(action,event)

func _exit_tree() -> void:
	if Events.banner_message.is_connected(_on_banner_message):
		Events.banner_message.disconnect(_on_banner_message)
	for action in secondary: InputMap.action_add_event(action,secondary[action])
	if is_inside_tree(): get_window().title=ProjectSettings.get_setting("application/config/name")

func _ready() -> void:
	var user_args := OS.get_cmdline_user_args()
	tour = user_args.has("--tour")
	practice=user_args.has("--practice")
	trial=user_args.has("--trails")
	climb=user_args.has("--ascent")
	five=user_args.has("--five")
	if five:preview_stops=FIVE_STOPS
	footwork=five or user_args.has("--footwork")
	safe_save=user_args.has("--safe-save")
	testing = footwork or climb or trial or practice or tour or user_args.has("--test-route")
	GameSettings.ensure_initialized(self)
	get_window().title="Kiếm Sĩ Trở Về (Demo 75%)   |   Chương I & II (11 phòng)"
	var init_save_path := "user://demo75_save_slot_1.json" if (safe_save and FileAccess.file_exists("user://demo75_save_slot_1.json")) else SAVE
	if not testing and FileAccess.file_exists(init_save_path):
		var data = JSON.parse_string(FileAccess.get_file_as_string(init_save_path))
		if data is Dictionary and data.get("flags") is Dictionary:
			flags=data.flags
			if Rooms.CHECKPOINTS.has(data.get("cp","")):
				checkpoint=data.cp
	Economy.ensure_defaults(self)
	var existing_overlay: Node = get_node_or_null("Overlay")
	if existing_overlay is CanvasLayer:
		overlay = existing_overlay as CanvasLayer
	else:
		overlay = CanvasLayer.new()
		overlay.name = "Overlay"
		add_child(overlay)
	overlay.layer = 15
	hud=Chart.new()
	hud.game=self
	overlay.add_child(hud)
	overlay.add_child(sound)
	bgm=BgmDirector.new()
	overlay.add_child(bgm)
	var existing_menu: Node = overlay.get_node_or_null("MainMenuUI")
	if existing_menu != null:
		main_menu = existing_menu
	else:
		main_menu = MAIN_MENU_SCENE.instantiate()
		main_menu.name = "MainMenuUI"
		overlay.add_child(main_menu)
	main_menu.game = self
	overlay.move_child(main_menu, overlay.get_child_count() - 1)
	touch_pad=TouchPad.new()
	touch_pad.game=self
	overlay.add_child(touch_pad)
	Events.player_respawned.connect(_died)
	Events.parry_triggered.connect(_on_parry)
	if not Events.banner_message.is_connected(_on_banner_message):
		Events.banner_message.connect(_on_banner_message)
	if footwork:
		get_window().title="Kiếm sĩ trở về  ·  Năm phòng mới" if five else "Kiếm sĩ trở về  ·  Từ làng đến thành"
		_open("1A" if five else "1B","footwork")
	elif climb:
		get_window().title="Kiếm sĩ trở về  ·  Đường lên Đền cổ"
		flags.merge({"clear1C":true,"gate1C2A":true,"seen1A":true,"seen1B":true,"seen1C":true})
		checkpoint="2A"
		_open("2A","rest")
	elif trial:
		get_window().title="Kiếm sĩ trở về  ·  Bốn lối đi mới"
		_open("1A","trial")
	elif practice:
		_open(PRACTICE[group][0],"rest")
	elif tour and user_args.has("--courtyard"):
		_open("1B","courtyard")
	else:
		_open(checkpoint if checkpoint else "1A", "rest")
	if not testing and not user_args.has("--no-menu"):
		main_menu.open_title()
	else:
		main_menu.close_menu()
		if bgm:
			bgm.sync_for_world(self, false)

func save() -> void:
	if testing or tour or practice or review_unlocked: return
	if safe_save:
		if main_menu:
			main_menu.save_to_slot(main_menu.active_slot, true)
		return
	var file := FileAccess.open(SAVE,FileAccess.WRITE)
	if file:
		file.store_string(JSON.stringify({"cp":checkpoint,"flags":flags}))
		file.close()
		if main_menu:
			main_menu.save_to_slot(main_menu.active_slot, true)
	else:
		say("Không thể ghi tệp lưu",4.0)

func mark_tutorial_step(step_idx: int) -> void:
	if not tutorial_active or step_idx < 0 or step_idx >= tutorial_steps.size():
		return
	if bool(tutorial_steps[step_idx]):
		return
	tutorial_steps[step_idx] = true
	if sound:
		sound.cue("touch")
	var all_done := true
	for st in tutorial_steps:
		if not bool(st):
			all_done = false
			break
	if all_done:
		tutorial_active = false
		say("Hoàn thành Hướng Dẫn Tân Thủ!", 4.0)
		save()

func tell(key: String) -> bool:
	return flags.has(key)

func say(msg: String,t:=2.8) -> void:
	message=msg
	timer=t

func marks() -> int:
	var n := 0
	for key in Rooms.SECRETS:
		n+=int(tell("gift"+key))
	return n

func _died(_at: Vector2) -> void:
	changing=true
	_open.call_deferred(checkpoint if checkpoint else "1A","footwork" if footwork and preview_stops.has(checkpoint) else "rest")

func arrival(dest: String, via: String, from_id: String = "", room_cfg: Dictionary = {}) -> Vector2:
	var next: Dictionary = room_cfg if not room_cfg.is_empty() else Rooms.CHAPTER[dest]
	var src_id: String = from_id if not from_id.is_empty() else id
	if via in ["rest","warp"] and next.has("balcony") and tell("balcony"+dest):
		return Vector2(next.balcony[0],next.balcony[1]-2)
	if via in ["rest","lift","return","bridge","warp"]:
		var cx:float=float(next.get("cp",103))
		var cy:float=float(next.get("cp_y", Rooms.floor_y(dest,cx)))
		return Vector2(cx,cy-2.0)
	for p in next.ports:
		if p[2]==src_id:
			if via in ["latch","back"]:return Vector2(p[0],p[1]-2)
			var sx:float=p[0]+(22 if p[0]<next.w*0.5 else -22)
			var sy:float=p[1]
			if absf(p[1]-float(Rooms.floor_y(dest,p[0])))<=4.0:
				sy=float(Rooms.floor_y(dest,sx))
			return Vector2(sx,sy-2)
	return Vector2(92,float(Rooms.floor_y(dest,92))-2.0)

func _open(dest: String,via: String="") -> void:
	Engine.time_scale = 1.0
	HitFeel._slow_ticks = 0
	var prev_id: String = id
	var vitals := {}
	if is_instance_valid(actor) and via not in ["rest","trial","footwork"]:
		for key in ["hp","internal_damage","qi","pipes","arrows"]:
			vitals[key]=actor.get(key)
	for child in get_children():
		if child!=overlay:
			remove_child(child)
			child.queue_free()
	id=dest
	safe_floor=Vector2.ZERO
	closing=false
	cfg=Rooms.CHAPTER[id].duplicate(true)
	wave=-1
	bounced=0
	room_elapsed=0.0
	timer=0.0
	squad.clear()
	roster=cfg.get("waves",[]).duplicate(true)
	if not tour and not testing and id=="1C" and tell("wave0_1C") and not tell("clear1C") and roster.size()>1:
		roster.pop_front()
	if not tour and id=="3E" and marks()==3:
		roster.append(["bloodmoon"])
		if not tell("truth"): flags.erase("clear3E")
	stage=Stage.new()
	stage.name="Room"+id
	add_child(stage)
	stage.build(id,cfg)
	var pos := Vector2(500,286) if via=="courtyard" else arrival(dest,via,prev_id,cfg)
	if via=="footwork":
		var spot:Array=preview_stops[dest]
		pos=Vector2(spot[0],spot[1])
		flags.erase("clear"+dest)
		flags.erase("works"+dest)
		if dest=="1C":flags.erase("wave0_1C")
		if five:
			flags.erase("trail"+dest)
			match dest:
				"1A":flags.erase("millParry")
				"2A":flags.erase("balcony"+dest)
				"2B":flags.erase("roofBridge")
		checkpoint=dest
	if via=="trial":
		var start:Array=Trails.DEMO[dest]
		pos=Vector2(start[0],start[1]-2)
	if practice:
		var px:float=PRACTICE[group][1]-98
		pos=Vector2(px,float(Rooms.floor_y(dest,px))-2.0)
	stage.pathfinder=GridPathfinder.new()
	stage.pathfinder.build(id,cfg,tell("sc_gate_"+id) or tour)
	actor=PLAYER.instantiate()
	actor.disable_mode=CollisionObject2D.DISABLE_MODE_KEEP_ACTIVE
	stage.dressing.actor=actor
	actor.position=pos
	actor._spawn_settle_ticks=3
	add_child(actor)
	actor.player_light.energy=0.78
	if tell("gift1D"): actor.max_hp+=20
	if tell("gift2E"): actor.max_qi+=25
	Trails.bonuses(self)
	Secrets.bonuses(self)
	NPCs.bonuses(self)
	Economy.bonuses(self)
	_sync_player_skills()
	Jades.sync_actor(self)
	actor.hp=actor.max_hp
	actor.qi=actor.max_qi
	for key in vitals: actor.set(key,vitals[key])
	actor.qi=clampi(actor.qi,0,actor.max_qi)
	actor.seal_break_thrust.connect(_on_seal_break_thrust)
	actor.heavy_slam_landed.connect(_on_heavy_slam_landed)
	if not trial and not practice and not tour and (id!="1A" or via!="rest"):
		actor._iframes_timer=0.56
		actor._spawn_grace_timer=0.56
	actor._emit_stats()
	trail=null
	if Trails.DEMO.has(id) and not practice:
		trail=Trails.new()
		stage.add_child(trail)
		trail.build(self)
	ascent=null
	if id=="2A" and not practice:
		ascent=Ascent.new()
		stage.add_child(ascent)
		ascent.build(self)
	ground=null
	battle=null
	if not practice and Grounds.STOPS.has(id):
		if cfg.has("waves") and not tour:
			battle=Arenas.new()
			stage.add_child(battle)
			battle.build(self)
		elif not cfg.has("waves"):
			ground=Grounds.new()
			stage.add_child(ground)
			ground.build(self)
	secret=null
	if not practice and (cfg.has("breaks") or cfg.has("caches") or cfg.has("wall_marks")):
		secret=Secrets.new()
		stage.add_child(secret)
		secret.build(self)
	traps=null
	if not practice and Traps.LAYOUT.has(id):
		traps=Traps.new()
		stage.add_child(traps)
		traps.build(self)
	npcs=null
	if not practice and id in ["1B","2A"]:
		npcs=NPCs.new()
		stage.add_child(npcs)
		npcs.build(self)
	jades=null
	if not practice:
		jades=Jades.new()
		stage.add_child(jades)
		jades.build(self)
	shortcuts=null
	if not practice:
		shortcuts=Shortcuts.new()
		stage.add_child(shortcuts)
		shortcuts.build(self)
	economy=null
	if not practice:
		economy=Economy.new()
		stage.add_child(economy)
		economy.build(self)
	wisp=null
	if not practice:
		wisp=Wisp.new()
		stage.add_child(wisp)
		wisp.build(self)
	var cam := MetroidvaniaCamera.new()
	cam.target=actor
	cam.game=self
	cam.limit_left=0
	cam.limit_top=cfg.get("top",0)
	cam.limit_right=cfg.w
	cam.limit_bottom=Rooms.bottom_y(id)
	add_child(cam)
	cam.make_current()
	if practice:
		_spar()
	elif not tour and not trial:
		for e in cfg.get("foes",[]): _foe(e[0],e[1],e[2])
	if not tell("seen"+id):
		flags["seen"+id]=true
		save()
	changing=false
	_refresh()
	if bgm:
		bgm.sync_for_world(self, main_menu != null and main_menu.blocks_world_input())

# Reuse the three original scenes with their own controller and animation manifests.
const ORIGINAL={"minion":0,"spearman":1,"gunboy":2}
const FIGHTER=preload("res://scripts/journey/encounter.gd")
const FX=preload("res://scripts/journey/fx.gd")
# Each practice group stands on an uninterrupted stretch of the corresponding map.
const PRACTICE=[
	["1A",980,["goblin","spore"]],["1D",280,["eye","elite_goblin","blade_duelist"]],
	["1C",820,["executioner"]],["2A",610,["bone","shield","stone_sentinel"]],
	["2C",780,["bat","wizard"]],["2D",900,["abbot"]],
	["2F",640,["elite_shield","bat"]],["1C",820,["minion","spearman","gunboy"]]
]
var practice:=false
var group:=0

func _clamp_walls_and_gate(span: Vector2, x: float, y: float) -> Vector2:
	# Respect tall vertical interior walls so neither ground nor flying foes patrol through partitions.
	for b in cfg.get("solids", []):
		if float(b[3]) >= 40.0 and y - 4.0 > float(b[1]) and y - 30.0 < float(b[1]) + float(b[3]):
			if x < float(b[0]):
				span.y = minf(span.y, float(b[0]) - 14.0)
			elif x > float(b[0]) + float(b[2]):
				span.x = maxf(span.x, float(b[0]) + float(b[2]) + 14.0)
	# Respect one-way shortcut gates so foes stay cleanly on their intended wing side.
	if Shortcuts.GATES.has(id):
		var sg: Array = Shortcuts.GATES[id]
		var gx := float(sg[0])
		var gy := float(sg[1])
		var gh := float(sg[2])
		if y <= gy + 10.0 and y >= gy - gh - 4.0:
			if x < gx:
				span.y = minf(span.y, gx - 20.0)
			elif x > gx:
				span.x = maxf(span.x, gx + 20.0)
	return span

func _bounds(x:float,y:float,air:bool)->Vector2:
	var span:=Vector2(12,cfg.w-12)
	if wave>=0:
		span=Rooms.arena_bounds(id)+Vector2(22,-22)
	if air:
		return _clamp_walls_and_gate(span, x, y)
	for d in stage.deck_bounds:
		if absf(d[1]-y)<3 and x>=d[0] and x<=d[0]+d[2]:
			return _clamp_walls_and_gate(Vector2(d[0]+7,d[0]+d[2]-7), x, y)
	# Also constrain ground enemies standing on elevated solid architectural floor slabs (2nd/3rd stories & ramparts)!
	for b in cfg.get("solids",[]):
		if absf(float(b[1])-y)<4.0 and float(b[2])>=64.0 and x>=float(b[0]) and x<=float(b[0])+float(b[2]):
			span.x=maxf(span.x,float(b[0])+10.0)
			span.y=minf(span.y,float(b[0])+float(b[2])-10.0)
			for w_b in cfg.get("solids",[]):
				if y>float(w_b[1])+4.0 and y-26.0<float(w_b[1])+float(w_b[3]):
					if x<float(w_b[0]):span.y=minf(span.y,float(w_b[0])-12.0)
					elif x>float(w_b[0])+float(w_b[2]):span.x=maxf(span.x,float(w_b[0])+float(w_b[2])+12.0)
			return _clamp_walls_and_gate(span, x, y)
	for gap in cfg.get("pools",[]):
		if x<gap[0]:span.y=minf(span.y,gap[0]-12)
		elif x>gap[1]:span.x=maxf(span.x,gap[1]+12)
	# Respect solid interior walls & shortcut gates so ground enemies never walk into partitions or closed bars.
	for b in cfg.get("solids",[]):
		if y>b[1]+4 and y-26<b[1]+b[3]:
			if x<b[0]:span.y=minf(span.y,b[0]-12)
			elif x>b[0]+b[2]:span.x=maxf(span.x,b[0]+b[2]+12)
	span = _clamp_walls_and_gate(span, x, y)
	# Avoid abrupt vertical terrain cliffs (>16px without a connecting stair).
	var y_here:=Rooms.floor_y(id,x)
	var step_x:=int(x)
	while step_x>int(span.x)+8:
		step_x-=8
		var ny:=Rooms.floor_y(id,step_x)
		if abs(ny-y_here)>16 and not _stair_bridges(step_x):
			span.x=maxf(span.x,step_x+14)
			break
		y_here=ny
	y_here=Rooms.floor_y(id,x)
	step_x=int(x)
	while step_x<int(span.y)-8:
		step_x+=8
		var ny:=Rooms.floor_y(id,step_x)
		if abs(ny-y_here)>16 and not _stair_bridges(step_x):
			span.y=minf(span.y,step_x-14)
			break
		y_here=ny
	return span

func _stair_bridges(x:float)->bool:
	for s in cfg.get("stairs",[]):
		if x>=minf(s[0],s[2])-16 and x<=maxf(s[0],s[2])+16:return true
	return false

func _foe(kind:String,x:float,y:float)->EnemyBase:
	var enemy:EnemyBase
	if kind in ORIGINAL:
		enemy=FOES[ORIGINAL[kind]].instantiate()
		enemy.position=Vector2(x,y)
		enemy.respawnable=false
		stage.add_child(enemy)
		enemy.set_hd_art_mode(hd)
		if practice:enemy.detect_range=420
	else:
		var mob:=FIGHTER.new()
		var air:=kind in ["bat","eye"]
		if air and y>280:y-=58
		mob.setup(kind,Vector2(x,y),_bounds(x,y,air),wave>=0 or practice)
		stage.add_child(mob)
		enemy=mob
	# HitFeel freezes processing from within a melee callback. Keep the physics body attached.
	enemy.disable_mode=CollisionObject2D.DISABLE_MODE_KEEP_ACTIVE
	return enemy

func _spar():
	var row:Array=PRACTICE[group]
	for i in row[2].size():
		var sx:float=row[1]+26+(61 if group==12 else 91)*i
		_foe(row[2][i],sx,float(Rooms.floor_y(id,sx)))
	get_window().title="Kiếm Sĩ Trở Về   |   Luyện tập   %d / %d"%[group+1,PRACTICE.size()]

func _on_banner_message(msg: String, dur: float) -> void:
	if not testing and not tour:
		say(msg, dur)

func _on_parry(at:Vector2,accurate:bool,unbounded:bool):
	deflections+=1
	if accurate:
		perfect_guards+=1
		mark_tutorial_step(2)
	if trail and id=="1A" and not tell("millParry"):trail.on_deflect()
	elif unbounded:sound.cue("crimson_parry")
	elif accurate:sound.cue("steel")
	FX.play(stage,"parry" if accurate else "HitSpark_Deflect",at,0.42,0.5 if accurate else 0.82)

func _travel(dest: String,via: String) -> void:
	if changing or ScreenTransition._busy: return
	changing=true
	ScreenTransition.fade_and_call(_open.bind(dest,via),0.13)

func _advance_wave() -> void:
	if id=="1C" and wave==0 and roster.size()>1 and not tell("wave0_1C"):
		flags.wave0_1C=true
		save()
	wave+=1
	squad.clear()
	if wave>=roster.size():
		wave=-1
		stage.shut(false)
		flags["clear"+id]=true
		match id:
			"1C": say("Bên cạnh bùa phá ấn là một tấm bùa bình an thêu vụng, chỉ có hai chữ: về sớm.   •   Đã học Phá Ấn (E)",5.8)
			"2D": say("Dấu nghi lễ bằng đồng. Mép dấu mòn nhẵn, như bị siết trong tay rất lâu.   •   Đã học Lướt Tàn Ảnh (Shift)",5.8)
			"3C": say("Đã lĩnh hội Tuyệt Kỹ Cận Vệ (I)   •   Tốn 100 Linh lực càn quét diện rộng",4.4)
			"3E":
				if marks()==3: flags.truth=true
				say("Chủ Trì: \"Ngài… vẫn còn thở mà.\"   •   Đến bên Lõi Nghi Lễ sau ngai vàng rồi nhấn F",5.8)
			_: say("Đã mở lối đi")
		_sync_player_skills()
		save()
		_refresh()
		if bgm:
			bgm.sync_for_world(self, main_menu != null and main_menu.blocks_world_input())
		return
	stage.shut(true)
	if bgm:
		bgm.sync_for_world(self, main_menu != null and main_menu.blocks_world_input())
	var bounds := Rooms.arena_bounds(id)
	for i in roster[wave].size():
		var side:=1 if actor.position.x<(bounds.x+bounds.y)*0.5 else -1
		var x := clampf(actor.position.x+side*(175+110*i),bounds.x+45,bounds.y-45)
		if absf(actor.position.x-x)<70: x=bounds.x+99
		# Start outside melee reach even if the player is already near the next wave.
		if absf(actor.position.x-x)<70: x=bounds.y-87
		if id=="1C" and absf(x-928)<82:x=928+side*103
		if id=="2D" and roster[wave][i]=="abbot" and absf(actor.position.x-1000.0)>90.0:
			x=1000.0
		squad.append(_foe(roster[wave][i],x,float(Rooms.floor_y(id,x))-1.0))

func _physics_process(delta: float) -> void:
	timer=maxf(0,timer-delta)
	bounced=maxf(0,bounced-delta)
	room_elapsed+=delta
	if changing: return
	if actor.state==YiPlayer.State.DEAD:
		if wisp: wisp.tick(delta)
		return
	if ground:ground.tick(delta)
	if battle:battle.tick(delta)
	if trail:trail.tick(delta)
	if secret:secret.tick(delta)
	if traps:traps.tick(delta)
	if npcs:npcs.tick(delta)
	if jades:jades.tick(delta)
	if shortcuts:shortcuts.tick(delta)
	if economy:economy.tick(delta)
	if wisp:wisp.tick(delta)
	if not testing and not practice and Input.is_action_just_pressed("use_potion"):
		Economy.use_quick_potion(self)
	if tutorial_active:
		if not actor.is_on_floor() and not actor._can_double_jump:
			mark_tutorial_step(0)
		if actor.state == YiPlayer.State.ATTACK:
			mark_tutorial_step(1)
		if actor.state == YiPlayer.State.DASH or bounced > 0.0:
			mark_tutorial_step(3)
	var feet:=actor.position
	if practice:
		actor.hp=actor.max_hp
		actor.qi=actor.max_qi
		actor.pipes=actor.max_pipes
		actor.arrows=actor.max_arrows
	elif not tour and cfg.has("waves") and not tell("clear"+id):
		var bounds := Rooms.arena_bounds(id)
		if wave<0:
			if feet.x>bounds.x+44 and feet.x<bounds.y-44: _advance_wave()
		elif squad.all(func(e):return not is_instance_valid(e) or not e.visible):
			_advance_wave()
	stage.step_decks(feet,delta)
	if cfg.get("hazard",false) and actor.is_on_floor():
		# Recover on a stable ground terrace or non-fragile deck the player has already reached.
		var fy:=float(Rooms.floor_y(id,feet.x))
		if absf(feet.y-fy)<=4.0 and fy<=300.0:
			var clear:=true
			for pool in cfg.pools:
				if feet.x>pool[0]-19 and feet.x<pool[1]+19:clear=false
			if clear:safe_floor=feet
		else:
			for deck in stage.deck_bounds:
				if absf(feet.y-deck[1])<2 and feet.x>deck[0]+6 and feet.x<deck[0]+deck[2]-6 and int(deck[0]) not in cfg.get("fragile",[]):
					safe_floor=Vector2(clampf(feet.x,deck[0]+17,deck[0]+deck[2]-17),deck[1])
					break
	if cfg.get("hazard",false) and feet.y>306:
		for pool in cfg.pools:
			if feet.x>pool[0] and feet.x<pool[1]:
				var bank: float=pool[0]-24 if feet.x<(pool[0]+pool[1])*0.5 else pool[1]+24
				actor.position=safe_floor-Vector2(0,2) if safe_floor!=Vector2.ZERO else Vector2(bank,float(Rooms.floor_y(id,bank))-4.0)
				actor.velocity=Vector2.ZERO
				if not tour and not trial: actor.hp=maxf(1,actor.hp-14)
				actor._iframes_timer=0.7
				actor._emit_stats()
				return
	# Seamless walk-through room transition at open outdoor boundaries (Hollow Knight / Blasphemous feel!).
	if not practice and not trial and wave<0 and room_elapsed>=0.45:
		var move_x:=Input.get_axis("move_left","move_right")
		for p in cfg.ports:
			if p[3]!="" or not unlocked(p): continue
			if p[0]<=80 and feet.x<=24.0 and move_x< -0.1 and absf(feet.y-p[1])<30.0:
				_travel(p[2],p[3])
				return
			if p[0]>=cfg.w-96 and feet.x>=cfg.w-24.0 and move_x>0.1 and absf(feet.y-p[1])<30.0:
				_travel(p[2],p[3])
				return
	# Real Down-Slash Pogo (S + J or downward Left Mouse Click — evaluated immediately on Frame 0 before child actor ticks!)
	var mouse_pogo := false
	if actor._last_attack_from_mouse and not actor.is_on_floor() and DisplayServer.get_name() != "headless":
		var md := actor.get_global_mouse_position() - (actor.global_position + Vector2(0.0, -16.0))
		if md.y > 28.0 and absf(md.y) > absf(md.x) * 0.72:
			mouse_pogo = true
	if (Input.is_action_pressed("move_down") or mouse_pogo or actor._mouse_down_slash) and Input.is_action_just_pressed("attack"):
		var pogo_hit:=false
		for l in cfg.get("lanterns",[]):
			if absf(feet.x-l[0])<=39 and feet.y>l[1]-95 and feet.y<=l[1]:
				actor.velocity.y=-315
				actor._can_double_jump=true
				bounced=0.85
				actor._iframes_timer=0.25
				FX.play(stage,"hit-spark",Vector2(l[0],l[1]-14),0.26,0.62)
				pogo_hit=true
				break
		if not pogo_hit and traps and traps.try_pogo(feet):
			actor.gain_qi(10)
			bounced=0.80
			pogo_hit=true
		if not pogo_hit and not actor.is_on_floor():
			for e in get_tree().get_nodes_in_group("enemies"):
				if not is_instance_valid(e) or not e.visible or e.hp<=0: continue
				var dx:=absf(e.position.x-feet.x)
				var dy:float=e.position.y-feet.y
				if dx<=38.0 and dy>=-8.0 and dy<=58.0:
					var hd:=HitData.new()
					hd.attacker=actor
					hd.damage=12.0+actor.attack_power_bonus
					hd.internal_damage=4.0
					hd.posture_damage=1.2
					hd.knockback=8.0
					hd.direction=Vector2(actor.facing,0.0)
					hd.contact_point=Vector2(e.position.x,feet.y+10.0)
					e.receive_hit(hd)
					actor.velocity.y=-285.0
					actor._can_double_jump=true
					actor._dash_charges=mini(2,actor._dash_charges+1)
					actor.gain_qi(10)
					bounced=0.75
					FX.play(stage,"hit-spark",Vector2(feet.x,feet.y+12.0),0.25,0.65)
					sound.cue("steel")
					break
	if tell("clear2D") and not actor.is_on_floor() and (actor.state==YiPlayer.State.DASH or (bounced>0 and actor.state==YiPlayer.State.ATTACK)):
		for p in cfg.ports:
			if p[3]=="bell" and bounced<=0: continue
			if p[3] in ["veil","sky"] and actor.state!=YiPlayer.State.DASH: continue
			if p[3] in ["veil","sky","bell"] and not unlocked(p) and absf(feet.x-p[0])<80 and absf(feet.y-p[1])<(157 if p[3]=="bell" else 80):
				FX.play(stage,"collect-burst",Vector2(p[0],p[1]-36),0.65,0.75)
				sound.cue("bell2" if p[3]=="bell" else "hoist")
				_release(p)

func unlocked(p: Array,source: String=id) -> bool:
	if tour: return true
	match p[3]:
		"", "lift": return true
		"return": return source != "3E" or tell("clear3E")
		"bridge": return tell("clear1C")
		"back": return tell("gate"+p[2]+source)
		"court": return tell("clear3C")
		_: return tell("gate"+source+p[2])

func _sync_player_skills() -> void:
	if not is_instance_valid(actor):
		return
	var free_all := practice or review_unlocked
	actor.can_seal_break = free_all or tell("clear1C")
	actor.can_echo_wave = free_all or tell("gift2C")
	actor.can_air_dash = free_all or tour or tell("clear2D")
	actor.can_heavy_slam = free_all or can_break()
	actor.can_ultimate = free_all or tell("clear3C")

func _on_seal_break_thrust(origin: Vector2, facing_dir: int) -> void:
	if not tell("clear1C") and not review_unlocked:
		return
	for p in cfg.get("ports", []):
		if p[3] in ["seal", "crack"] and not unlocked(p):
			var dx := float(p[0]) - origin.x
			if absf(dx) < 68.0 and dx * float(facing_dir) >= -16.0 and absf(origin.y - float(p[1])) < 38.0:
				FX.play(stage, "collect-burst", Vector2(p[0], p[1] - 28.0), 0.65, 0.78)
				sound.cue("hoist")
				_release(p)

func _on_heavy_slam_landed(origin: Vector2) -> void:
	if not can_break() and not review_unlocked:
		return
	for p in cfg.get("ports", []):
		if p[3] == "floor" and not unlocked(p):
			if absf(origin.x - float(p[0])) < 64.0 and absf(origin.y - float(p[1])) < 34.0:
				FX.play(stage, "ground-slam", Vector2(p[0], p[1]), 0.85, 0.75)
				sound.cue("hoist")
				_release(p)
func _release(p: Array) -> void:
	flags["gate"+id+p[2]]=true
	say("Đã mở đường đến "+Rooms.NAMES[p[2]],1.6)
	save()
	_refresh()

func _refresh() -> void:
	for p in cfg.ports:
		if stage.doors.has(p[0]):
			stage.doors[p[0]][0].visible=unlocked(p)
			stage.doors[p[0]][1].visible=not unlocked(p)
	if cfg.has("gift") and stage.pickups.has("gift"): stage.pickups.gift.visible=can_pick()

func can_pick() -> bool:
	if not cfg.has("gift"): return false
	if tour: return cfg.gift[2]!="end" and not tell("gift"+id)
	if cfg.has("waves") and not tell("clear"+id): return false
	return id=="2D" or not tell("gift"+id)

func _near(point: Array) -> bool:
	return absf(actor.position.y-point[1])<31 and absf(actor.position.x-point[0])<47

func at_balcony() -> bool:
	return cfg.has("balcony") and _near(cfg.balcony)

func at_fire() -> bool:
	return at_balcony() or (cfg.has("cp") and _near([cfg.cp,float(cfg.get("cp_y",Rooms.floor_y(id,cfg.cp)))]))

func fast_available() -> bool:
	return tell("clear2D") and at_fire() and id in Rooms.FAST and tell("fire"+id)

func nearby() -> Array:
	if practice:return []
	if at_fire(): return ["cp"]
	if can_pick() and _near(cfg.gift): return ["gift"]
	if cfg.has("note") and _near(cfg.note): return ["note"]
	for p in cfg.ports:
		if _near(p): return ["gate",p]
	return []

func active_interact_world_badge() -> Dictionary:
	if tour or practice or closing or not is_instance_valid(actor):
		return {}
	if wave >= 0:
		if id == "2F" and battle and not battle.consumed and absf(actor.position.x - 896.0) < 116.0:
			return {"pos": Vector2(896.0, 232.0), "key": "F", "label": "Rung chuông lớn", "accent": Color("ffda8c")}
		return {}
	var near := nearby()
	if not near.is_empty():
		match near[0]:
			"cp":
				var cpos := Vector2(float(cfg.balcony[0]), float(cfg.balcony[1]) - 50.0) if at_balcony() else Vector2(float(cfg.cp), float(cfg.get("cp_y", Rooms.floor_y(id, cfg.cp))) - 50.0)
				return {"pos": cpos, "key": "F", "label": "Nghỉ · Lưu", "accent": Color("84ede6")}
			"gift":
				var gpos := Vector2(float(cfg.gift[0]), float(cfg.gift[1]) - 44.0)
				return {"pos": gpos, "key": "F", "label": "Kết thúc Demo" if (id == "2D" and cfg.gift[2] == "end") else "Nhận", "accent": Color("ffda8c")}
			"note":
				var npos := Vector2(float(cfg.note[0]), float(cfg.note[1]) - 36.0)
				return {"pos": npos, "key": "F", "label": "Đọc", "accent": Color("ffda8c")}
			"gate":
				var p: Array = near[1]
				var ppos := Vector2(float(p[0]), float(p[1]) - 56.0)
				if unlocked(p):
					return {"pos": ppos, "key": "F", "label": String(Rooms.NAMES[p[2]]), "accent": Color("84ede6")}
				match String(p[3]):
					"latch":
						return {"pos": ppos, "key": "F", "label": "Mở chốt", "accent": Color("ffda8c")}
					"seal", "crack":
						if tell("clear1C"):
							return {"pos": ppos, "key": "E", "label": "Phá Ấn", "accent": Color("ffda8c")}
					"floor":
						if can_break():
							return {"pos": Vector2(float(p[0]), float(p[1]) - 30.0), "key": "S+E", "label": "Trọng Kích", "accent": Color("ffda8c")}
					"bell":
						if tell("gift2C"):
							return {"pos": Vector2(float(p[0]), float(p[1]) - 68.0), "key": "Q", "label": "Rung chuông", "accent": Color("84ede6")}
				return {}
	if npcs and npcs.near_npc():
		return {"pos": npcs.npc_pos + Vector2(0.0, -50.0), "key": "F", "label": npcs.npc_name, "accent": Color("ffda8c")}
	if jades and not jades.hint.is_empty():
		return {"pos": jades.shrine_pos() + Vector2(0.0, -44.0), "key": "F", "label": "Ngọc Bội", "accent": Color("56f2b4")}
	if shortcuts and not shortcuts.hint.is_empty() and shortcuts._on_latch_side():
		var spos := Vector2(shortcuts.gate_x + float(shortcuts.latch_side) * 14.0, shortcuts.gate_y - shortcuts.gate_h * 0.62)
		return {"pos": spos, "key": "F / J", "label": "Gạt chốt", "accent": Color("84ede6")}
	if secret:
		var near_c: Dictionary = secret._near_cache()
		if not near_c.is_empty():
			var cpos: Vector2 = near_c.pos
			return {"pos": cpos + Vector2(0.0, -34.0), "key": "F", "label": "Nhặt di vật", "accent": Color("ffda8c")}
	if trail:
		if trail.bell_at() >= 0:
			var bx: float = float(trail.CHIMES[trail.bell_at()])
			return {"pos": Vector2(bx, 224.0), "key": "F / J", "label": "Gõ chuông", "accent": Color("84ede6")}
		if trail.valve_near():
			return {"pos": Vector2(1112.0, 178.0), "key": "F", "label": "Khóa lửa", "accent": Color("ffda8c")}
	if ground and not ground.hint.is_empty():
		if ground.BRIDGES.has(id) and not ground.opened:
			var best_pt := Vector2.ZERO
			var best_d := 9999.0
			for pt in ground._switches():
				var d := actor.position.distance_to(pt)
				if d < best_d:
					best_d = d
					best_pt = pt
			if best_d < 64.0:
				return {"pos": best_pt + Vector2(0.0, -36.0), "key": "F", "label": "Gạt cần", "accent": Color("ffda8c")}
	return {}

func prompt() -> String:
	var near := nearby()
	if near.is_empty():
		if npcs and npcs.near_npc():return npcs.prompt()
		if jades and jades.hint!="":return jades.hint
		if shortcuts and shortcuts.hint!="":return shortcuts.hint
		if secret and secret.hint!="":return secret.hint
		if ground:return ground.hint
		return ascent.hint() if ascent else ""
	match near[0]:
		"cp":
			if climb or footwork:return "Chơi thử   •   F nghỉ tại đèn trấn hồn    M bản đồ    Tab xem địa hình"
			return "Xem tự do   •   Không ghi vào lần chơi chính" if tour else ("F   Nghỉ tại đèn     •     M   Dịch chuyển" if fast_available() else "F   Nghỉ hồi Máu & lưu tiến độ")
		"note": return "F   Đọc ghi chép"
		"gift": return "F   Xem hồi kết" if id=="3E" and tell("gift3E") else "F   "+REWARDS[cfg.gift[2]]
	var p: Array=near[1]
	if unlocked(p):
		var text: String="F   "+Rooms.NAMES[p[2]]
		match p[3]:
			"return": return text + ("   •   Cửa ngầm thoát hiểm sau ngai" if id=="3E" else "   •   Lối ngầm một chiều")
			"lift": return text+"   •   Lối ngầm một chiều"
			"bridge": return text+"   •   Cầu gỗ"
			"latch","back":return text+"   •   Lối tắt"
			"court": return text+"   •   %d/3 Ấn Ký" % marks()
		return text
	match p[3]:
		"latch":return "F   Mở chốt lối tắt tới "+Rooms.NAMES[p[2]]
		"back":return "Chốt cài từ phía "+Rooms.NAMES[p[2]]
		"seal","crack": return "E   Đâm Phá Ấn mở đường" if tell("clear1C") else "Cổng phong ấn   •   Hạ Đao Phủ ở Trạm gác để lấy bùa Phá Ấn"
		"floor": return "S + E trên không (hoặc E)   •   Trọng Kích phá sàn mục" if can_break() else "Sàn đá rạn   •   Cần Thiên Giáng Trọng Kích ở Khu thành đổ"
		"bell":
			if tell("gift2C"): return "Q   Bắn Hồi Âm Kiếm Khí rung chuông mở cổng"
			if not tell("clear2D"): return "Chuông dẫn hồn   •   Cần Hồi Âm Kiếm Khí ở Hầm mộ"
			return "S + J bật trên đèn xanh rồi lướt qua chuông"
		"court": return "Hạ cận vệ hoàng gia để vào Điện chính"
		"bridge": return "Hạ Đao Phủ để hạ cầu"
		"return": return "Cửa ngầm sau ngai   •   Chỉ mở từ bên trong sau trận cuối"
	return "Nhảy rồi nhấn Shift (Lướt Tàn Ảnh) xuyên Rào Nghi Lễ" if tell("clear2D") else "Rào Nghi Lễ   •   Cần dấu nghi lễ của Chủ Đền ở Chính điện"

func can_break() -> bool:
	return tell("gift3B") or (tell("clear1C") and tell("clear2D"))

func _pickup() -> void:
	FX.play(stage,"collect-burst",actor.position-Vector2(0,15),0.72,0.64)
	var kind: String=cfg.gift[2]
	flags["gift"+id]=true
	say(REWARDS[kind])
	match kind:
		"life":
			actor.max_hp+=20
			actor.hp=actor.max_hp
		"focus":
			actor.max_qi+=25
			actor.qi=actor.max_qi
		"mark":
			var rec: String = SEAL_RECORDS.get(id, "Ấn Ký Sự Thật   •   %d / 3" % marks())
			say(rec, 5.4)
			if wisp:
				wisp.on_seal_collected(marks())
		"end":
			closing=true
			hud.close_time=0.0
			say("Hoàn thành Bản Demo 75% (Chương I & II)   •   Chương III Kinh Thành đang phát triển!",7)
	_sync_player_skills()
	actor._emit_stats()
	_refresh()
	save()

func _interact(code: int) -> void:
	if code==KEY_C and id=="2C" and trail and not trail.done:
		trail.melody_step=0
		for pair in trail.bells:pair[1].hide()
		trail._teach()
		say("Nghe tiếng chuông, nhìn ánh sáng rồi gõ lại.",2.1)
		return
	if code==KEY_F and jades and jades.interact():return
	if code==KEY_F and shortcuts and shortcuts.interact():return
	if code==KEY_F and secret and secret.interact():return
	if code==KEY_F and ground and ground.interact():return
	if code==KEY_F and battle and battle.interact():return
	if code==KEY_F and trail and trail.interact():return
	if code==KEY_F and npcs and nearby().is_empty() and npcs.interact():return
	if trial:return
	var near := nearby()
	if near.is_empty(): return
	if near[0]=="gate":
		var p: Array=near[1]
		if unlocked(p):
			if code==KEY_F: _travel(p[2],p[3])
		elif p[3]=="latch" and code==KEY_F:
			_release(p)
			FX.play(stage,"collect-burst",Vector2(p[0],p[1]-31),0.75,0.8)
			sound.cue("hoist")
		elif (code==KEY_E and p[3] in ["seal","crack"] and tell("clear1C")) or (code==KEY_E and p[3]=="floor" and can_break()) or (code==KEY_C and p[3]=="bell" and tell("gift2C")):
			if p[3]=="floor":
				FX.play(stage,"ground-slam",Vector2(p[0],p[1]),0.75,0.72)
			elif p[3]=="bell":
				sound.cue("bell2")
			_release(p)
		return
	if code!=KEY_F: return
	match near[0]:
		"cp":
			if tour: return
			checkpoint=id
			if at_balcony():flags["balcony"+id]=true
			else:flags.erase("balcony"+id)
			FX.play(stage,"blessing",actor.position,1.1,0.74)
			flags["fire"+id]=true
			actor.hp=actor.max_hp
			actor.internal_damage=0
			actor.qi=actor.max_qi
			actor.pipes=actor.max_pipes
			actor.arrows=actor.max_arrows
			actor._emit_stats()
			var place:String="Cầu đá trước Mái đền" if at_balcony() else Rooms.NAMES[id]
			say("Đã nghỉ tại "+place+"   •   Chơi thử" if climb or footwork else "Đã lưu tại "+place)
			save()
		"note":
			flags["note"+id]=true
			say(cfg.note[2],6.4)
			save()
		"gift": _pickup()

func jump_to_room(target: String) -> void:
	if not Rooms.CHAPTER.has(target): return
	practice=false
	closing=false
	_travel(target,"rest")

func toggle_review_tour() -> void:
	tour=not tour
	if tour: practice=false
	closing=false
	get_window().title="Kiếm Sĩ Trở Về   |   Ngắm Map (Không quái)" if tour else "Kiếm Sĩ Trở Về   |   Bản đồ 16 phòng"
	say("Chế độ ngắm map (Tắt quái): BẬT   •   PgUp/PgDn hoặc M để chuyển phòng" if tour else "Chế độ chơi thường (Có quái): BẬT",3.2)
	_travel(id,"rest")

func toggle_review_practice() -> void:
	practice=not practice
	if practice:
		tour=false
		closing=false
		_travel(PRACTICE[group][0],"rest")
	else:
		get_window().title="Kiếm Sĩ Trở Về   |   Bản đồ 16 phòng"
		_travel(id,"rest")

func unlock_demo_skills() -> void:
	review_unlocked=true
	var had_2e := tell("gift2E")
	for k in ["clear1C","clear2D","gift2C","gift2E","gift1E","gift2F","fire1B","fire2A","fire2D"]:
		flags[k]=true
	Jades.unlock_all_for_review(self)
	if is_instance_valid(actor):
		if not had_2e and actor.max_qi < 125:
			actor.max_qi = 125
		_sync_player_skills()
		Jades.sync_actor(self)
		actor.hp=actor.max_hp
		actor.internal_damage=0.0
		actor.qi=actor.max_qi
		actor.pipes=actor.max_pipes
		actor.arrows=actor.max_arrows
		actor._emit_stats()
	_refresh()
	say("Đã mở đủ Kỹ năng, 4 Ngọc Bội & 2 Ấn Ký Bản Demo!",3.6)

func _input(event: InputEvent) -> void:
	GameSettings.notify_input_device(event)

func _unhandled_key_input(event: InputEvent) -> void:
	if changing or actor.state==YiPlayer.State.DEAD or ScreenTransition._busy: return
	if not (event is InputEventKey and event.pressed and not event.echo): return
	if footwork and event.keycode in [KEY_PAGEUP,KEY_PAGEDOWN,KEY_B]:
		var areas:=preview_stops.keys()
		var offset:=0 if event.keycode==KEY_B else (1 if event.keycode==KEY_PAGEDOWN else -1)
		_travel(areas[posmod(maxi(0,areas.find(id))+offset,areas.size())],"footwork")
		return
	if trial and event.keycode in [KEY_PAGEUP,KEY_PAGEDOWN,KEY_B]:
		var stops:=Trails.DEMO.keys()
		var step:=1 if event.keycode==KEY_PAGEDOWN else -1
		if event.keycode==KEY_B:
			step=0
			flags.erase("trail"+id)
			if id=="2B":flags.erase("roofBridge")
		_travel(stops[posmod(stops.find(id)+step,stops.size())],"trial")
		return
	if practice and event.keycode in [KEY_PAGEUP,KEY_PAGEDOWN,KEY_B]:
		group=posmod(group+(1 if event.keycode==KEY_PAGEDOWN else (-1 if event.keycode==KEY_PAGEUP else 0)),PRACTICE.size())
		_travel(PRACTICE[group][0],"rest")
		return
	match event.keycode:
		KEY_PAGEUP, KEY_PAGEDOWN, KEY_BRACKETLEFT, KEY_BRACKETRIGHT:
			if tour or not testing:
				var ids:=Rooms.CHAPTER.keys()
				var step:=1 if event.keycode in [KEY_PAGEDOWN, KEY_BRACKETRIGHT] else -1
				var index:=posmod(ids.find(id)+step,ids.size())
				_travel(ids[index],"rest")
		KEY_F,KEY_E,KEY_C: _interact(event.keycode)
		KEY_T:
			hd=not hd
			for e in get_tree().get_nodes_in_group("enemies"): e.set_hd_art_mode(hd)
		KEY_F1,KEY_F2:
			var file := "res://scenes/world/main_level.tscn" if event.keycode==KEY_F1 else "res://scenes/world/ruins_level.tscn"
			ScreenTransition.fade_and_call(func():get_tree().change_scene_to_file(file))
