extends Node2D
## Optional routes use the original controller, including the player's floor collision mask.
const FX=preload("res://scripts/journey/fx.gd")
const DEMO={"1A":[624,208],"2B":[428,200],"2C":[680,288],"3B":[248,232]}
const GOAL={
	"1A":"Chém rương cổ trên sàn gỗ cạnh cối xay",
	"2B":"Nhảy đôi lên xà gỗ bên trái rồi sang phải",
	"2C":"Tìm ba chuông đồng trong Hầm mộ",
	"3B":"Đến trụ giữa để khóa các khe lửa"
}
const REWARD={"1A":"Linh Dược Cổ   •   Tụ khí hồi máu +5","2B":"Ấn Kiếm Khí   •   Kiếm Khí mạnh hơn +6","2C":"Thể lực tối đa +10","3B":"Sức chém +3"}
const CHIMES=[680,840,992]
const MELODY=[0,2,1]
const VENTS=[[456,236],[784,192],[1312,232],[1624,168]]
const HEAT_PERIOD:=4.6
var game
var stage
var id:String
var actor:YiPlayer
var time:=0.0
const CACHE:=Vector2(664,208)
var medicine:Sprite2D
var cache_light:ColorRect
var relic:Sprite2D
var halo:ColorRect
var relic_dust:CPUParticles2D
var target:=Vector2.ZERO
var melody_step:=0
var bells:Array=[]
var jets:Array=[]
var vent_embers:Array=[]
var vent_grates:Array[Sprite2D]=[]
var lever:Sprite2D
var wheel_sprite:Sprite2D
var done:=false
var recent_hint:=""
var gate_glow:ColorRect
var lesson:Sprite2D
var flame:ColorRect
var catch:Node2D
var bridge_laid:=false
var rehearse:=0.0
var melody_index:=-1
var wrong:=false
var struck:=false
var combat_bell_lock:=0.0
var safe:=Vector2.ZERO
var auto_echoed:=false

static func bonuses(g):
	var a:YiPlayer=g.actor
	if g.tell("trail1A"):
		a.heal_bonus+=5.0
		a.max_pipes+=1
	if g.tell("trail2B"):
		a.wave_bonus+=6.0
		a.max_arrows+=1
	if g.tell("trail2C"):a.max_hp+=10
	if g.tell("trail3B"):a.attack_power_bonus+=3.0
	a.pipes=a.max_pipes
	a.arrows=a.max_arrows

func build(world):
	game=world
	id=world.id
	stage=world.stage
	actor=world.actor
	done=game.tell("trail"+id)
	z_index=-3
	match id:
		"1A":_mill()
		"2B":_sky()
		"2C":_crypt()
		"3B":_forge()
	queue_redraw()

func _find(at:Vector2):
	target=at
	if done:return
	relic=stage.paint("charm_chest" if id=="2B" else "sun",at.x,at.y+(21.0 if id=="2B" else 12.0),26 if id=="2B" else 20,-1)
	halo=stage.dressing.glow(at.x,at.y,42 if id=="2B" else 47,Color("ffe393d7"),-2)
	relic_dust=stage.dressing.sparks(at,Vector2(12,5),Color("ffe59b"),Vector2(1,-14),1.2,9,-1)

func _prize(at:Vector2):
	if done:return
	done=true
	game.flags["trail"+id]=true
	match id:
		"1A":
			actor.heal_bonus+=5.0
			actor.qi=actor.max_qi
			actor.max_pipes+=1
			actor.pipes=actor.max_pipes
		"2B":
			actor.wave_bonus+=6.0
			actor.qi=actor.max_qi
			actor.max_arrows+=1
			actor.arrows=actor.max_arrows
		"2C":
			actor.max_hp+=10
			actor.hp=actor.max_hp
		"3B":actor.attack_power_bonus+=3.0
	if relic:
		relic.hide()
		halo.hide()
		relic_dust.emitting=false
	FX.play(stage,"collect-burst",at,0.78,0.8)
	actor._emit_stats()
	game.say(REWARD[id],3.5)
	game.sound.cue("reward")
	game.save()

func on_deflect():
	if id!="1A" or game.tell("millParry") or game.tour or game.trial:return
	game.flags.millParry=true
	lesson.modulate=Color.WHITE
	flame.show()
	actor.hp=minf(actor.max_hp,actor.hp+15.0)
	actor.gain_qi(25)
	actor.arrows=actor.max_arrows
	actor._emit_stats()
	game.sound.cue("bell2")
	FX.play(stage,"blessing",actor.position,0.63,0.6)
	game.say("Đỡ đòn chuẩn   •   Sinh khí tràn về Đốm Lửa Xanh",2.4)
	game.save()

func _mill():
	# One close encounter on the raised stone terrace before the paired patrols. Deflecting lights the Gothic Parry Brazier.
	lesson=stage.paint("fire",936,264,34,-7)
	flame=stage.dressing.glow(936,226,64,Color("5dfdeecb"),-6)
	flame.visible=game.tell("millParry")
	if not flame.visible:lesson.modulate=Color("615b69")
	if done:return
	medicine=stage.paint("charm_chest",CACHE.x,CACHE.y+3.0,27,-2)
	cache_light=stage.dressing.glow(CACHE.x,CACHE.y-14,41,Color("ffbe53c9"),-3)
	var med_mark:Sprite2D=stage.paint("mark",CACHE.x,CACHE.y-24.0,9,-1)
	medicine.visibility_changed.connect(func(): if is_instance_valid(med_mark): med_mark.visible = medicine.visible)

func _shelf(x:int,y:int,w:int,foot_y:int):
	var body:StaticBody2D=stage.solid(x,y,Vector2(w,6))
	body.collision_layer=32
	body.get_child(0).one_way_collision=true
	var shelf:Sprite2D=stage.paint("ledge",x+w*0.5,y+16,w,-5)
	shelf.scale.y=16.0/shelf.region_rect.size.y
	shelf.modulate=Color("93a8bd")
	stage.deck_bounds.append([x,y,w])
	# True-alpha Gothic stone arch beneath elevated 2B cathedral shelves (ZERO dark viaduct sky boxes!).
	var arch_h := maxf(24.0, float(foot_y) - float(y))
	var arch:Sprite2D=stage.paint("arch",x+w*0.5,foot_y+4.0,w-2.0,-15)
	arch.scale.y=arch_h/arch.region_rect.size.y
	arch.modulate=Color("6e839fe0")

func _cut_bridge():
	if bridge_laid:return
	bridge_laid=true
	catch.hide()
	stage.walkway(Vector2(440,136),Vector2(592,176),"oak_girder_beam")
	stage.walkway(Vector2(692,176),Vector2(760,224),"oak_girder_beam")

func _sky():
	_shelf(376,136,84,202)
	_shelf(528,72,128,178)
	_find(Vector2(616,52))
	catch=Node2D.new()
	stage.add_child(catch)
	# Visible hoisted draw-gangway held upright by a taut rope cleat at x=460 so slashing it makes immediate physical sense.
	var upright:Sprite2D=stage.paint("oak_girder_beam",465,136,76,-6,false,catch)
	upright.scale.y=1.0
	upright.rotation=-PI*0.44
	upright.position=Vector2(469,100)
	upright.modulate=Color("b4bcc8")
	var rope:=Line2D.new()
	rope.points=PackedVector2Array([Vector2(460,132),Vector2(469,70),Vector2(484,103)])
	rope.width=1.8
	rope.default_color=Color("e5b869e0")
	rope.z_index=-5
	catch.add_child(rope)
	var cleat_p:Sprite2D=stage.paint("oak_support_post",460,138,14,-4,false,catch)
	cleat_p.scale.y=28.0/cleat_p.region_rect.size.y
	cleat_p.modulate=Color("b4bcc8")
	stage.paint("mark",460,125,11,-2,false,catch)
	stage.dressing.glow(460,115,32,Color("ffa638b0"),-3,catch)
	if game.tell("roofBridge"):_cut_bridge()

func _crypt():
	for i in CHIMES.size():
		var x:int=CHIMES[i]
		# Hang the three pure bronze bells suspended off the floor from the crypt stone vaults (ZERO floating wooden stand legs!)
		var chain_top := 196.0
		if x == 680:
			chain_top = 42.0
		elif x == 840:
			chain_top = 228.0
		elif x == 992:
			chain_top = 180.0
		var corbel_c: Sprite2D = stage.paint("ledge", x, chain_top + 6.0, 26.0, -10)
		corbel_c.scale.y = 7.0 / corbel_c.region_rect.size.y
		corbel_c.modulate = Color("5a6b82")
		var b_chain := Line2D.new()
		b_chain.points = PackedVector2Array([Vector2(x, chain_top + 2.0), Vector2(x, 232.0)])
		b_chain.width = 2.0
		b_chain.default_color = Color("242836")
		b_chain.z_index = -10
		stage.add_child(b_chain)
		var bell:Sprite2D=stage.paint("suspended_bronze_bell",x,268,36,-9)
		var light=stage.dressing.glow(x,248,46,Color("60eaddcf"),-6)
		bell.modulate=Color("c8d4e8")
		light.visible=done
		bells.append([bell,light])
	if done:_crossing()

func _teach():
	melody_index=0
	rehearse=0.0

func _echo(dt:float):
	if done or melody_index<0:return
	rehearse-=dt
	if rehearse>0:return
	var k:int=MELODY[melody_index]
	game.sound.cue("bell"+str(k))
	FX.play(stage,"collect-burst",Vector2(CHIMES[k],250),0.5,0.45)
	rehearse=0.65
	melody_index+=1
	if melody_index>=MELODY.size():melody_index=-1

func _crossing():
	for x in [412,1148]:
		var w:=216 if x<600 else 200
		var body:StaticBody2D=stage.solid(x,287,Vector2(w,5))
		body.collision_layer=32
		body.get_child(0).one_way_collision=true
		var slab:Sprite2D=stage.paint("ledge",x+w/2.0,304,w,-5)
		slab.scale.y=18.0/slab.region_rect.size.y
		slab.modulate=Color("85b5c4")
		stage.deck_bounds.append([x,287,w])
		stage.dressing.glow(x+w*0.5,286,44,Color("5fe9e372"),-6)

func bell_at()->int:
	if id!="2C" or absf(actor.position.y-288)>28:return -1
	for i in CHIMES.size():
		if absf(actor.position.x-CHIMES[i])<32:return i
	return -1

func _ring(i:int):
	melody_index=-1
	game.sound.cue("bell"+str(i))
	var at:=Vector2(CHIMES[i],244)
	FX.play(stage,"parry",at,0.47,0.5)
	if done:return
	if i!=MELODY[melody_step]:wrong=true
	melody_step=melody_step+1 if i==MELODY[melody_step] else (1 if i==0 else 0)
	for j in bells.size():
		bells[j][1].visible=MELODY.find(j)<melody_step
	if melody_step==3:
		_prize(at)
		_crossing()
	elif melody_step==0:
		game.say("Nghe lại ba tiếng chuông rồi thử theo thứ tự đó.",2.1)
		_teach()
	else:game.say("Chuông đã ngân    %d / 3"%melody_step,1.0)
	queue_redraw()

func _forge():
	vent_embers.clear()
	vent_grates.clear()
	for v in VENTS:
		var flare:ColorRect=stage.dressing.glow(v[0],v[1]-18,54,Color("ff552494"),-2)
		flare.hide()
		jets.append([-1.0,flare])
		# Recessed forged-iron furnace grate pixel-art sprite mounted flush on each deck (replaces goofy blue HP-bar box!).
		var gr:Sprite2D=stage.paint("furnace_grate",v[0],v[1]+3,36,-3)
		gr.modulate=Color("728290") if done else Color("d0a4ac")
		vent_grates.append(gr)
		var ember:CPUParticles2D=stage.dressing.sparks(Vector2(v[0],v[1]-2),Vector2(14,2),Color("ff8642b8"),Vector2(0,-20),1.1,8,-2)
		ember.emitting=not done
		vent_embers.append(ember)
	# Carved Gothic stone pedestal + forged-iron sluice stanchions + authentic pixel-art Fire-Seal Winch Wheel!
	lever=stage.paint("plinth",1112,232,22,-5)
	lever.scale.y=32.0/lever.region_rect.size.y
	lever.modulate=Color("8c7d8c")
	for s_w: float in [-10.0, 10.0]:
		var st_w: Sprite2D = stage.paint("post", 1112.0 + s_w, 232.0, 9.0, -5)
		st_w.scale.y = 34.0 / st_w.region_rect.size.y
		st_w.modulate = Color("6a5868")
	wheel_sprite=stage.paint("fire_winch_wheel",1112,213,28,-4)
	wheel_sprite.offset=Vector2.ZERO
	wheel_sprite.position=Vector2(1112,200)
	gate_glow=stage.dressing.glow(1112,200,48,Color("ffb74488"),-2)
	_set_valve()

func _cool():
	if bridge_laid:return
	bridge_laid=true
	# Quenching the furnace exposes a clear, cyan-lit true-alpha stone aqueduct flush with the east rampart at y=272!
	stage.walkway(Vector2(1164,272),Vector2(1800,272),"brick")
	for x in [1256,1412,1568,1724]:
		var arch:Sprite2D=stage.paint("arch",x,358,154,-11)
		arch.scale.y=88.0/arch.region_rect.size.y
		arch.modulate=Color("7496aae8")
	for shard in stage.bed_crystals:
		if shard.position.x>1200:
			shard.position.y+=24
			shard.modulate=Color("59758d")
	for x in [1208,1368,1536,1712]:
		stage.paint("soul_lantern",x,273,16,-8)
		stage.dressing.glow(x,247,44,Color("7ef6eeb8"),-6)
		stage.dressing.sparks(Vector2(x,274),Vector2(28,6),Color("c8f4f790"),Vector2(8,-28),1.4,10,-3)

func _set_valve():
	if done:_cool()
	lever.modulate=Color("94babf") if done else Color("8c7d8c")
	if is_instance_valid(wheel_sprite):
		wheel_sprite.rotation=0.78 if done else 0.0
		wheel_sprite.modulate=Color("9de8e4") if done else Color("ebd4c8")
	for gr in vent_grates:
		if is_instance_valid(gr):
			gr.modulate=Color("6e7e8c") if done else Color("d0a4ac")
	gate_glow.material.set_shader_parameter("lamp",Color("51fff578") if done else Color("ffae4088"))
	for jet in jets:
		jet[1].hide()
	for ember in vent_embers:
		if is_instance_valid(ember):ember.emitting=not done
	if done:
		for child in stage.get_children():
			if child.name.begins_with("Effect_BossRitualPillar"):child.queue_free()
	queue_redraw()

func _heat():
	if done:return
	for i in VENTS.size():
		var vent=VENTS[i]
		var phase:=fposmod(time+i*1.33,HEAT_PERIOD)
		var point=Vector2(vent[0],vent[1])
		var jet=jets[i]
		jet[1].visible=phase>2.6
		if phase>=3.92 and jet[0]<3.92:
			FX.play(stage,"BossRitualPillar",point,0.66,0.88)
			if absf(actor.position.x-vent[0])<310:game.sound.cue("vent")
		if phase>4.08 and phase<4.44 and absf(actor.position.x-point.x)<22 and absf(actor.position.y-point.y)<78:
			if not game.tour and not game.trial and actor._iframes_timer<=0:
				actor.hp=maxf(1.0,actor.hp-8)
				actor._iframes_timer=0.88
				actor._emit_stats()
				FX.play(stage,"hit-spark",actor.position-Vector2(0,14),0.21,0.47)
		jet[0]=phase
	queue_redraw()

func valve_near()->bool:
	return id=="3B" and not done and actor.position.distance_to(Vector2(1112,232))<47

func interact()->bool:
	if bell_at()>=0:
		_ring(bell_at())
		return true
	if valve_near():
		_prize(Vector2(1112,203))
		_set_valve()
		FX.play(stage,"blessing",Vector2(1208,266),0.85,0.85)
		game.say("Sức chém +3   •   Lửa đã tắt, đi lối đá xanh phía dưới",3.2)
		return true
	return false

func _strike():
	var cutting:=(actor.state==YiPlayer.State.ATTACK or actor.state==YiPlayer.State.SEAL_BREAK) and actor._attack_hit_done
	if not cutting:
		struck=false
		return
	if struck:return
	struck=true
	if id=="1A" and not done:
		var distance:=CACHE.x-actor.position.x
		if absf(distance)<54 and distance*actor.facing>=-6 and absf(CACHE.y-actor.position.y)<21:
			medicine.hide()
			cache_light.hide()
			FX.play(stage,"hit-spark",CACHE-Vector2(0,16),0.4,0.64)
			_prize(CACHE-Vector2(0,16))
	if id=="2B" and not bridge_laid:
		var dx:=460-actor.position.x
		if absf(dx)<54 and dx*actor.facing>=-6 and absf(actor.position.y-136)<21:
			_cut_bridge()
			game.flags.roofBridge=true
			game.save()
			game.sound.cue("hoist")
			FX.play(stage,"hit-spark",Vector2(460,113),0.39,0.58)
			game.say("Đã hạ cầu gỗ sang mái bên",1.6)
	if id=="2C" and absf(actor.position.y-288)<28 and combat_bell_lock <= 0.0:
		for i in CHIMES.size():
			var dx:float=CHIMES[i]-actor.position.x
			if dx*actor.facing>=-8 and absf(dx)<53:
				_ring(i)
				break

func tick(dt:float):
	time+=dt
	recent_hint=""
	match id:
		"1A":
			_strike()
			if not done and absf(actor.position.y-CACHE.y)<25 and absf(actor.position.x-CACHE.x)<90:
				recent_hint="J   Chém mở rương cổ để thu hồi Linh Dược"
			elif not done and actor.position.x>380 and actor.position.x<584 and actor.position.y<264:
				recent_hint="Rương cổ ở sàn gỗ bên phải   •   Nhảy lên và chém bằng J"
			elif actor.position.y>293:
				recent_hint="A / D   Đi lên bậc đá ở hai bờ suối"
			elif not game.tell("millParry") and actor.position.y>245 and actor.position.x>680 and actor.position.x<1130:
				recent_hint="L   Đỡ khi địch lóe vàng để thu hồi Linh lực"
		"2B":
			_strike()
			if actor.position.y<144 and actor.position.x>378 and actor.position.x<468 and not bridge_laid:
				recent_hint="J   Chém chốt vàng để hạ cầu sang mái bên"
			elif bridge_laid and actor.position.x<760:
				recent_hint="Theo cầu xuống mái bên" if done or actor.position.x>600 else "Đi xuống cầu hoặc nhảy lên lấy ấn Kiếm Khí"
			elif not done and actor.position.x<680:recent_hint="Nhảy đôi lên xà gỗ để tìm ấn Kiếm Khí"
		"2C":
			combat_bell_lock = maxf(0.0, combat_bell_lock - dt)
			for foe in get_tree().get_nodes_in_group("enemies"):
				if is_instance_valid(foe) and foe.visible and foe.hp > 0.0 and absf(foe.position.x - actor.position.x) < 72.0 and absf(foe.position.y - actor.position.y) < 34.0:
					combat_bell_lock = 0.35
					break
			_strike()
			_echo(dt)
			if not done and not auto_echoed and (not game.testing or game.five) and actor.position.x>640 and actor.position.x<1024:
				auto_echoed=true
				_teach()
			if bell_at()>=0:
				recent_hint="F / J / Q   Gõ chuông %d"%[bell_at()+1]
				if not done:recent_hint+=("    •    Thứ tự: Trái → Phải → Giữa" if wrong else "    •    Q   Bắn Kiếm Khí rung từ xa")+"    (%d/3)"%melody_step
			elif not done and actor.position.x>600 and actor.position.x<1060:recent_hint="Ba chuông dẫn sinh khí   •   Gõ đúng nhịp để nâng cầu đá hầm mộ"
		"3B":
			_heat()
			if valve_near():recent_hint="F   Khóa lửa và mở đường dưới"
			elif done and actor.position.x>1010 and actor.position.x<1800:
				recent_hint="Đi sang phải xuống lối đá xanh" if actor.position.y<255 else "Qua cầu đá tới Sân trong"
			elif not done and actor.position.x<1200:recent_hint="Bệ đỏ sẽ sập. Tránh vệt cam và đến trụ giữa để khóa lửa."
	if not done and relic:
		if id != "2B":
			relic.position.y=target.y+12.0+sin(time*3.1)*3
		if (actor.position-Vector2(0,16)).distance_to(target)<27:_prize(target)

func _draw():
	if id=="2C":
		# Subtle dark stone floor resonance seam linking the bells (NO floating cartoon black-bordered circles!)
		if done:
			draw_line(Vector2(624,287),Vector2(1152,287),Color("6cf2ec58"),1.4)
		for i in CHIMES.size():
			if bells[i][1].visible:
				# Soft luminous halo ring behind each activated bronze bell
				draw_arc(Vector2(CHIMES[i],244),18.0,0,TAU,20,Color("7ef5ed64"),1.4,true)
	elif id=="3B":
		# Subtle recessed dark forged-iron chain channel tucked quietly along the stonework (NO glaring neon water pipe!)
		var ch_col:=Color("6ca8b068") if done else Color("a84a2c70")
		var pipe_pts:=PackedVector2Array([Vector2(1112,232),Vector2(1112,256),Vector2(1172,256),Vector2(1172,272),Vector2(1204,272)])
		draw_polyline(pipe_pts,Color("1c1420c8"),3.2)
		draw_polyline(pipe_pts,ch_col,1.2)
		if done:return
		for i in VENTS.size():
			var p:=Vector2(VENTS[i][0],VENTS[i][1])
			var phase:float=jets[i][0]
			if phase<2.6 or phase>=3.92:
				var idle_glow:=0.18+0.12*sin(time*4.5+i)
				draw_line(p-Vector2(15,0),p+Vector2(15,0),Color(1.0,0.48,0.18,idle_glow+0.28),1.6)
				continue
			# Focused organic ember flare right inside the iron grate before BossRitualPillar erupts (NO orange rectangle column!)
			var charge:float=(phase-2.6)/1.32
			draw_line(p-Vector2(16,0),p+Vector2(16,0),Color(1.0,0.68+0.24*charge,0.26,0.55+0.42*charge),2.4)
			draw_line(p-Vector2(11,-2),p+Vector2(11,-2),Color(1.0,0.88,0.52,0.35*charge),1.4)
