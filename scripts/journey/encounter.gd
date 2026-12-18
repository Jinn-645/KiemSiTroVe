extends EnemyBase
## Room coordinates are feet. Aerial sprites instead anchor at their body centre.
const Art=preload("res://scripts/journey/catalog.gd")
const FX=preload("res://scripts/journey/fx.gd")
const Shot=preload("res://scripts/journey/spell.gd")
const DISSOLVE_SHADER := preload("res://shaders/enemy_dissolve_2d.gdshader")
# art id, name, travel strip, attack strip, hp, speed, attack distance, power, body height
const TYPES={
	"goblin":[1,"Yêu tinh hoang","RUN","ATTACK",40,52,30,9,28],
	"spore":[2,"Nấm độc","MOVE","ATTACK",42,16,59,10,26],
	"eye":[3,"Mắt linh hồn","HOVER","ATTACK",24,60,56,8,18],
	"executioner":[4,"Đao Phủ","IDLE_MARCH","COMBO_SLAM",144,52,53,17,46],
	"bone":[5,"Xác sống","WALK","ATTACK",48,42,34,11,32],
	"shield":[6,"Xác sống khiên","WALK","ATTACK",58,35,32,12,34],
	"wizard":[7,"Tế tư hắc ám","IDLE","CAST",40,31,157,11,35],
	"bat":[8,"Dơi hầm mộ","FLY","ATTACK",22,57,88,7,17],
	"abbot":[9,"Chủ Đền Biến Chất","IDLE_CAST","PLUNGE_DEFEAT",164,51,161,14,49],
	"huntress":[10,"Thích khách","RUN","ATTACK",47,85,124,12,33],
	"guard":[11,"Cận vệ hoàng gia","MARCH","COMBO",74,51,41,14,39],
	"elite_goblin":[12,"Yêu tinh biến dị","RUN","ATTACK",82,66,33,12,33],
	"elite_guard":[14,"Đội trưởng cận vệ","MARCH","COMBO",104,59,45,15,42],
	"elite_shield":[15,"Xác sống khiên trọng giáp","WALK","ATTACK",83,38,36,13,38],
	"blade_duelist":[16,"Blade Duelist","WALK","ATTACK",68,72,39,13,39],
	"stone_sentinel":[17,"Stone Sentinel","WALK","ATTACK",88,44,42,15,41],
	"talisman_phantom":[18,"Talisman Phantom","WALK","ATTACK",64,78,44,14,39],
	"bronze_warden":[19,"Bronze Warden","WALK","ATTACK",96,42,38,15,43],
	"crimson_fiend":[20,"Crimson Fiend","WALK","ATTACK",112,54,46,16,44],
	"ritual":[13,"Chủ Trì Nghi Lễ","P1_IDLE","P1_SWEEP",122,52,64,15,68],
	"awakened":[13,"Chủ Trì Thức Tỉnh","P1_IDLE","P2_AWAKEN_COMBO",142,59,142,16,68],
	"bloodmoon":[13,"Lõi Nghi Lễ Lộ Diện","P1_IDLE","P3_BLOODMOON",150,64,166,17,68],
}
const MISSILES={"bat":"SonicWave","wizard":"DarkOrb","huntress":"ShadowKunai","abbot":"AbbotFireball"}
var species:String
var title:String
var stats:Array
var height:float
var bounds:Vector2
var flying:bool
var arena:bool
var boss:bool
var art_size:float
var next_attack:=0
var action:=""
var combo_chain:=0
var elapsed:=0.0
var guard_meter:=0
var shield_down:=0.0
var warning:AnimatedSprite2D
var warning_ground:AnimatedSprite2D
var aim:=Vector2.ZERO
var flash:=0.0
var home_y:=0.0
var tint:=Color.WHITE
var death_shown:=false
var rng_phase:=0.0

func setup(which:String,feet:Vector2,limits:Vector2,inside:bool):
	species=which
	stats=TYPES[species]
	enemy_id=species
	title=stats[1]
	max_hp=stats[4]
	move_speed=stats[5]
	attack_range=stats[6]
	attack_damage=stats[7]
	height=stats[8]
	bounds=limits
	flying=species in ["eye","bat"]
	arena=inside
	boss=stats[0] in [4,9,13]
	position=feet
	home_y=feet.y
	rng_phase=feet.x*0.047
	art_size=1.0
	if flying:
		_gravity=0
		art_size=1.2
	elif boss:art_size=1.08
	elif species.begins_with("elite_"):
		art_size=1.1
		tint=Color.WHITE
	if species=="awakened":tint=Color(1.24,0.88,0.72)
	if species=="bloodmoon":tint=Color(1.36,0.68,0.74)
	# Desaturate cute bright hues on Mushroom & Flying Eye so they blend cleanly into Dark Gothic Fantasy.
	if species=="spore":tint=Color("968594")
	if species=="eye":tint=Color("8c7482")
	sprite_faces_left=false
	respawnable=false
	detect_range=1150 if arena else (208 if attack_range>80 else 137)
	patrol_range=43
	sprite_offset_y=0 if flying else -((80 if stats[0]==13 else (64 if boss else 48))-15)*art_size
	_attack_cd=0.65

func _build_nodes():
	super._build_nodes()
	var box:CollisionShape2D=$CollisionShape2D
	box.position=Vector2(0,0 if flying else -height*0.5)
	box.shape.size=Vector2(27 if boss else 16,height)
	_talisman_icon.position.y=-height-9
	if flying:collision_mask=1
	if arena and boss:
		FX.play(get_parent(),"hex-sigil",position+Vector2(0,-18),1.18,0.66,-1)

const FRAME_MAPS={
	"executioner":{"Idle":[0,1,0,1],"Walk":[2,3,2,3],"Attack":[0,1,2,0],"Slam":[1,1,2,2]},
	"abbot":{"Idle":[0,1,0,1],"Walk":[0,1,0,1],"Cast":[2,2,3,3],"Attack":[1,2,3,1]},
	"awakened":{"Attack":[0,1,2,1]}
}

func _setup_sprites():
	var sheet:Dictionary=Art.MOBS[stats[0]]
	var bank:=SpriteFrames.new()
	var names={"Idle":stats[2],"Walk":stats[2],"Attack":stats[3],"Stun":"STAGGER","Hurt":"HURT","Death":"DEATH"}
	if stats[0]==13:
		names["Pillar"]="P2_PILLAR_CAST"
	if species=="abbot": names["Cast"]="IDLE_CAST"
	if species=="executioner": names["Slam"]="COMBO_SLAM"
	var custom:Dictionary=FRAME_MAPS.get(species,{})
	for state in names:
		var tex:Texture2D=sheet[names[state]]
		var side:=tex.get_height()
		var count:=floori(tex.get_width()/float(side))
		bank.add_animation(state)
		bank.set_animation_loop(state,state in ["Idle","Walk","Stun"])
		var fps:float=10
		match state:
			"Idle":fps=5 if boss else 6
			"Hurt":fps=20
			"Stun":fps=7
			"Death":fps=8
			"Attack","Pillar","Sweep","Cast","Slam":fps=8 if boss else 11
		bank.set_animation_speed(state,fps)
		var order:Array=custom.get(state,[])
		if order.is_empty():
			for i in count:order.append(i)
		for idx in order:
			var clamped:int=clampi(int(idx),0,maxi(0,count-1))
			var cell:=AtlasTexture.new()
			cell.atlas=tex
			cell.region=Rect2(clamped*side,0,side,side)
			cell.filter_clip=true
			bank.add_frame(state,cell)
	sprite.sprite_frames=bank
	sprite.scale=Vector2.ONE*art_size
	sprite.texture_filter=CanvasItem.TEXTURE_FILTER_NEAREST
	sprite.modulate=tint
	_play_anim("Idle",true)

func set_hd_art_mode(_enabled:bool):
	# These source sheets have only one pixel density.
	pass

func _physics_process(delta:float):
	if ai_state==AIState.DEAD:return
	elapsed+=delta
	flash=maxf(flash-delta,0)
	shield_down=maxf(shield_down-delta,0)
	if not ai_state in [AIState.WINDUP,AIState.ATTACK]:_dismiss()
	super._physics_process(delta)
	position.x=clampf(position.x,bounds.x,bounds.y)
	if flying and ai_state not in [AIState.CHASE,AIState.PATROL]:
		velocity.y=move_toward(velocity.y,0,delta*101)
	# Subtle windup anticipation pullback so deflect/dodge timing reads cleanly on silhouette alone.
	var pullback:float=-facing*3.5 if ai_state==AIState.WINDUP else (facing*3.0 if ai_state==AIState.ATTACK else 0.0)
	sprite.position.x=move_toward(sprite.position.x,pullback,delta*48.0)
	sprite.modulate=Color(2.5,2.4,2.2) if flash>0.0 else tint

func _tick_patrol(_dt:float):
	var p=_get_player()
	if p and p.position.distance_to(position)<detect_range and (arena or absf(p.position.y-position.y)<115):
		ai_state=AIState.CHASE
		return
	var dx:=position.x-spawn_pos.x
	if dx>patrol_range or position.x>=bounds.y-1:facing=-1
	elif dx< -patrol_range or position.x<=bounds.x+1:facing=1
	velocity.x=facing*move_speed*0.42
	if flying: velocity.y=(home_y+sin(elapsed*3+rng_phase)*7-position.y)*4
	_play_anim("Walk")

func _tick_chase(_dt:float):
	var target=_get_player()
	if not is_instance_valid(target) or (not arena and position.distance_to(target.position)>detect_range*1.55):
		ai_state=AIState.PATROL
		return
	var diff:Vector2=target.position-position
	if absf(diff.x)>1:facing=1 if diff.x>0 else -1
	var vertical_limit:=98 if attack_range>80 else 33
	var routed := false
	if flying:
		var y:float=target.position.y-(18 if species=="eye" else 43)+sin(elapsed*3.7)*5
		var goal := Vector2(target.position.x, y)
		var par := get_parent()
		if par != null and "pathfinder" in par and par.pathfinder != null and not par.pathfinder.has_line_of_sight(position, goal):
			var dir: Vector2 = par.pathfinder.next_direction(position, goal)
			velocity.x = dir.x * move_speed
			velocity.y = clampf(dir.y * move_speed, -85.0, 85.0)
			if absf(dir.x) > 0.08:
				facing = 1 if dir.x > 0.0 else -1
			routed = true
		else:
			velocity.y=clampf((y-position.y)*3,-80,80)
	if not routed and absf(diff.x)<=attack_range and absf(diff.y)<vertical_limit and _attack_cd<=0.0:
		_begin_attack_windup(target)
		return
	if not routed:
		var wait_range:float=attack_range*(0.72 if attack_range>80 else 0.54)
		velocity.x=0 if absf(diff.x)<wait_range else facing*move_speed
	_play_anim("Walk" if absf(velocity.x)>0 else "Idle")

func _dismiss():
	if is_instance_valid(warning):warning.queue_free()
	if is_instance_valid(warning_ground):warning_ground.queue_free()

func _begin_attack_windup(target:Node2D):
	ai_state=AIState.WINDUP
	velocity=Vector2.ZERO
	_hit_done=false
	aim=target.position
	aim.y=minf(aim.y,288)
	action="strike"
	if species in MISSILES:action="shot"
	match species:
		"spore":action="spores"
		"executioner":action="slam" if next_attack%2==0 else "strike"
		"eye":action="dive"
		"huntress":
			if absf(aim.x-position.x)<39:action="strike"
		"guard","elite_guard":
			action="combo3"
			combo_chain=2
		"blade_duelist":
			action="combo3"
			combo_chain=1
		"talisman_phantom":
			if next_attack%3==2:action="phantom_lunge"
		"crimson_fiend":
			if next_attack%2==1:action="slam"
		"abbot":
			if next_attack%3==1:action="pillar"
		"awakened":action="wave" if next_attack%2==0 else "pillar"
		"bloodmoon":action="nova" if next_attack%2==0 else "pillar"
	next_attack+=1
	_is_crimson_attack=action in ["pillar","nova","slam","spores","phantom_lunge"]
	_state_timer=0.72 if _is_crimson_attack else (0.53 if boss else 0.38)
	_play_anim("Idle")
	var offset:=Vector2(facing*6,-16 if flying else -height-9)
	warning=FX.play(self,"Telegraph_UnblockableRed" if _is_crimson_attack else "Telegraph_DeflectGold",offset,_state_timer,0.67)
	if action=="shot":
		FX.play(self,"spell-charge",Vector2(facing*10,0 if flying else -height*0.6),_state_timer,0.43)
	if action in ["pillar","nova"]:
		aim.y=288
		warning_ground=FX.play(get_parent(),"hex-sigil",aim-Vector2(0,8),_state_timer+0.12,0.56,-1)
	elif action=="spores":
		warning_ground=FX.play(get_parent(),"SporeCloud",position-Vector2(0,15),_state_timer,1.3,-1)

func _on_enter_attack():
	_dismiss()
	var pose:="Attack"
	if action=="pillar" and stats[0]==13:pose="Pillar"
	if action=="shot" and species=="abbot":pose="Cast"
	if action=="slam" and species=="executioner":pose="Slam"
	if action in ["strike","dive","combo3","phantom_lunge"]:
		velocity.x=facing*(163 if action=="dive" else (142 if action=="phantom_lunge" else (62 if action=="combo3" else 68)))
	_state_timer=0.52 if boss else (0.28 if action=="combo3" else 0.38)
	_play_anim(pose,true)

func _tick_attack(delta:float):
	_state_timer-=delta
	velocity.x=move_toward(velocity.x,0,delta*(330 if action=="dive" else 405))
	var hit_win := 0.29 if boss else (0.16 if action=="combo3" else 0.20)
	if not _hit_done and _state_timer<=hit_win:
		_hit_done=true
		_release_attack()
	if _state_timer<=0 and ai_state==AIState.ATTACK:
		# GDD 8.5: Cận Vệ đánh combo 3 nhát liên tiếp, kiểm tra Đỡ đòn liên tiếp!
		if action=="combo3" and combo_chain>0:
			var p=_get_player()
			if is_instance_valid(p) and absf(p.position.x-position.x)<attack_range+44.0 and absf(p.position.y-position.y)<38.0:
				combo_chain-=1
				if absf(p.position.x-position.x)>2.0:
					facing=1 if p.position.x>position.x else -1
				ai_state=AIState.WINDUP
				_hit_done=false
				_is_crimson_attack=false
				_state_timer=0.23
				velocity.x=0.0
				var offset:=Vector2(facing*6,-height-9)
				warning=FX.play(self,"Telegraph_DeflectGold",offset,_state_timer,0.62)
				return
		combo_chain=0
		ai_state=AIState.RECOVER
		_state_timer=0.52 if boss else 0.38
		_attack_cd=1.22 if attack_range>=80 else 0.82
		_play_anim("Idle")

func _release_attack():
	var p=_get_player()
	if not is_instance_valid(p):return
	match action:
		"shot":
			var origin:=position+Vector2(facing*12,0 if flying else -height*0.57)
			Shot.new().launch(self,origin,aim-Vector2(0,15),MISSILES[species],attack_damage,162 if species!="huntress" else 207)
		"wave":
			var from:=position+Vector2(facing*8,-14)
			Shot.new().launch(self,from,from+Vector2(facing*110,0),"BossGroundWave",attack_damage,181)
		"spores":
			FX.play(get_parent(),"spore-burst",position,0.87,0.62)
			_area_hit(position,62,37)
		"slam":
			var point:=position+Vector2(facing*23,0)
			FX.play(get_parent(),"ground-slam",point,1.12,0.57)
			FX.play(get_parent(),"ExecShockwave",point,0.42,0.66).flip_h=facing<0
			_area_hit(point,59,24)
		"pillar","nova":
			var nova:=action=="nova"
			FX.play(get_parent(),"BloodMoonNova" if nova else "BossRitualPillar",aim-Vector2(0,33 if nova else 0),0.48,1.0)
			_area_hit(aim,58 if nova else 25,61 if nova else 94)
		_:
			_do_melee_strike(attack_range+6.0 if action!="strike" or attack_range<80 else 43.0)

func _area_hit(origin:Vector2,reach:float,h:float):
	var p=_get_player()
	var diff:Vector2=p.position-origin
	if absf(diff.x)>reach or absf(diff.y)>h:return
	var hit:=HitData.new()
	hit.attacker=self
	hit.damage=attack_damage
	hit.direction=Vector2.RIGHT if diff.x>0 else Vector2.LEFT
	hit.contact_point=p.position-Vector2(0,12)
	hit.is_crimson=true
	p.receive_hit(hit)

func receive_hit(hit:HitData)->bool:
	if ai_state==AIState.DEAD:return false
	var point:=position+Vector2(-signf(hit.direction.x)*6,0 if flying else -height*0.55)
	if species in ["shield","elite_shield","bronze_warden"] and shield_down<=0 and hit.direction.x*facing<0 and ai_state in [AIState.PATROL,AIState.CHASE,AIState.WINDUP]:
		guard_meter+=3 if (hit.is_talisman or hit.damage>=30.0) else 1
		FX.play(get_parent(),"shield-block",point,0.29,0.41).flip_h=facing<0
		if guard_meter<3:return true
		shield_down=3.0
		guard_meter=0
		combo_chain=0
		ai_state=AIState.STUN
		_state_timer=1.15
		_play_anim("Stun",true)
		FX.play(get_parent(),"PostureBreak_Burst",point,0.34)
		return true
	# GDD 8.3: Phá Ấn (E) đâm phá thế thủ của cả Xác Sống Khiên và Cận Vệ Hoàng Gia!
	if species in ["guard","elite_guard","stone_sentinel"] and shield_down<=0 and hit.direction.x*facing<0 and ai_state in [AIState.PATROL,AIState.CHASE,AIState.WINDUP]:
		if hit.is_talisman:
			shield_down=3.2
			guard_meter=0
			combo_chain=0
			FX.play(get_parent(),"PostureBreak_Burst",point,0.36)
			flash=0.12
			var res:=super.receive_hit(hit)
			if ai_state!=AIState.DEAD:
				ai_state=AIState.STUN
				_state_timer=1.15
				_play_anim("Stun",true)
			return res
		elif hit.damage<30.0:
			hit.damage*=0.72
			FX.play(get_parent(),"shield-block",point,0.22,0.34).flip_h=facing<0
	flash=0.1
	FX.play(get_parent(),"hit-spark",point,0.22,0.38)
	return super.receive_hit(hit)

func on_parried_by_player(player: Node2D, accurate: bool, is_unbounded: bool) -> void:
	# Deflecting a Shield Knight or Royal Guard shatters their guard and rewards Sekiro/Nine Sols parry mastery!
	if (accurate or is_unbounded):
		combo_chain=0
		if species in ["shield","elite_shield","bronze_warden","guard","elite_guard","stone_sentinel"]:
			shield_down=3.2
			guard_meter=0
			FX.play(get_parent(),"PostureBreak_Burst",position-Vector2(0,height*0.55),0.36)
	super.on_parried_by_player(player,accurate,is_unbounded)

func _die():
	if death_shown:return
	death_shown=true
	_dismiss()
	# EnemyBase notifies the arena immediately. Finish the death strip independently.
	var fallen:=AnimatedSprite2D.new()
	fallen.sprite_frames=sprite.sprite_frames
	fallen.flip_h=sprite.flip_h
	fallen.scale=sprite.scale
	fallen.modulate=tint
	fallen.position=position+sprite.position
	fallen.texture_filter=CanvasItem.TEXTURE_FILTER_NEAREST
	fallen.z_index=1
	# CSC13007 Part 4.4 — 2D Dissolve Shader (Simple Noise + Step + Glowing Ember/Jade Edge)
	var mat := ShaderMaterial.new()
	mat.shader = DISSOLVE_SHADER
	mat.set_shader_parameter("dissolve_amount", 0.0)
	mat.set_shader_parameter("edge_width", 0.11 if boss else 0.09)
	mat.set_shader_parameter("edge_color", Color(0.45, 0.96, 0.88, 1.0) if boss else Color(1.0, 0.44, 0.16, 1.0))
	mat.set_shader_parameter("noise_scale", 22.0 if boss else 28.0)
	fallen.material = mat
	get_parent().add_child(fallen)
	fallen.play("Death")
	var tw := fallen.create_tween()
	tw.tween_interval(0.24 if boss else 0.14)
	tw.tween_method(func(v: float) -> void:
		if is_instance_valid(mat):
			mat.set_shader_parameter("dissolve_amount", v)
	, 0.0, 1.0, 0.72 if boss else 0.48).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN)
	tw.tween_callback(fallen.queue_free)
	FX.play(get_parent(),"dark-explosion" if boss else "soul-rise",position-Vector2(0,height*0.35),1.12,0.57 if boss else 0.32)
	super._die()

func _draw():
	if ai_state==AIState.DEAD:return
	if ai_state==AIState.STUN:
		# Pulsing crimson-gold Execution (Vỡ Thế / Kết Liễu) sigil directly above stunned enemy or boss!
		var bob := sin(elapsed * 10.5) * 1.4
		var sig_y: float = (-24.0 if flying else -height - 17.0) + bob
		var sig := Vector2(0.0, sig_y)
		var pulse := 0.5 + 0.5 * sin(elapsed * 14.0)
		var ring_r := 6.6 + pulse * 1.6
		draw_arc(sig, ring_r, 0.0, TAU, 20, Color(1.0, 0.28, 0.36, 0.72), 1.0, true)
		var outer := PackedVector2Array([sig + Vector2(0, -5.6), sig + Vector2(5.6, 0), sig + Vector2(0, 5.6), sig + Vector2(-5.6, 0)])
		var mid := PackedVector2Array([sig + Vector2(0, -4.1), sig + Vector2(4.1, 0), sig + Vector2(0, 4.1), sig + Vector2(-4.1, 0)])
		var core := PackedVector2Array([sig + Vector2(0, -1.8), sig + Vector2(1.8, 0), sig + Vector2(0, 1.8), sig + Vector2(-1.8, 0)])
		draw_colored_polygon(outer, Color("120912f0"))
		draw_colored_polygon(mid, Color(1.0, 0.20 + 0.22 * pulse, 0.30, 0.96))
		draw_colored_polygon(core, Color("ffe294"))
	if species in ["shield","elite_shield","bronze_warden"] and guard_meter>0 and shield_down<=0:
		var sy:float=-height-13.0
		for i in 3:
			var px:float=-8.0+i*8.0
			draw_circle(Vector2(px,sy),2.4,Color("140f1be8"))
			draw_circle(Vector2(px,sy),1.5,Color("ffd878") if i<3-guard_meter else Color("58495a"))
	if boss or (hp>=max_hp and internal_dmg<=0.5):return
	var at:=Vector2(-13,-19 if flying else -height-7)
	var hp_ratio := clampf(hp / maxf(max_hp, 1.0), 0.0, 1.0)
	var int_ratio := clampf(internal_dmg / maxf(max_hp, 1.0), 0.0, hp_ratio)
	draw_rect(Rect2(at-Vector2.ONE,Vector2(28,5)),Color("140f1be8"))
	draw_rect(Rect2(at,Vector2(26.0 * hp_ratio, 3.0)),Color("cf3e44"))
	if int_ratio > 0.01:
		var ix := at.x + 26.0 * (hp_ratio - int_ratio)
		draw_rect(Rect2(Vector2(ix, at.y), Vector2(26.0 * int_ratio, 3.0)), Color("f2a83c"))
