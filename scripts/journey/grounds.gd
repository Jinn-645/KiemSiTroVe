extends Node2D
## All paths use the existing character controller and real collision shapes.
const FX=preload("res://scripts/journey/fx.gd")
const STOPS={"1B":[1528,286],"1C":[496,286],"1D":[500,286],"1E":[400,286],
	"2E":[280,270],"2D":[544,286],"2F":[360,286],"3A":[960,286],
	"3C":[440,286],"3D":[1088,286],"3E":[680,286]}
const BRIDGES={"1B":[Vector2(1576,288),Vector2(1976,288)],"1E":[Vector2(416,288),Vector2(864,240)],
	"2E":[Vector2(312,272),Vector2(1000,272)]}
var game
var actor:YiPlayer
var stage
var id:String
var hint:=""
var clock:=0.0
var boards:Node2D
var wall:StaticBody2D
var levers:Array[Sprite2D]=[]
var lever_arms:Array[Sprite2D]=[]
var vent_embers_3a:Array=[]
var walkways:Array=[]
var bridges:Array[Node2D]=[]
var opened:=false
var lift:=0.0
var hit_once:=false
var flashing:=false

func build(world):
	game=world
	stage=world.stage
	id=world.id
	actor=world.actor
	z_index=-3
	opened=world.tell("works"+id)
	if BRIDGES.has(id):
		for loc in _switches():
			# Authentic Gothic pixel-art iron mechanical lever (replaces cartoon draw_line/draw_circle lever!).
			var base_sp:Sprite2D=stage.paint("iron_lever_base",loc.x,loc.y,20,-5)
			base_sp.modulate=Color("d6ccd8")
			var arm_sp:Sprite2D=stage.paint("iron_lever_arm",loc.x,loc.y-9,8,-4)
			arm_sp.offset.y=-10.0
			arm_sp.rotation=0.58 if opened else -0.58
			arm_sp.modulate=Color("9af2ea") if opened else Color("f0dfc8")
			stage.dressing.glow(loc.x,loc.y-22,36,Color("ffae597c"),-3)
			levers.append(base_sp)
			lever_arms.append(arm_sp)
		if id=="1B":
			for x in [1584,1968]:
				var dir_in := 1.0 if x < 1776 else -1.0
				var lower_p:Sprite2D=stage.paint("oak_post_shaft",x,335,20,-13)
				lower_p.region_rect=Rect2(0,0,20,48)
				lower_p.offset.y=-24.0
				lower_p.scale=Vector2.ONE
				lower_p.modulate=Color("b6a292")
				stage.paint("oak_post_plinth",x,289,20,-13).modulate=Color("e8d6c8")
				var upper_p:Sprite2D=stage.paint("oak_post_shaft",x,275,20,-14)
				upper_p.region_rect=Rect2(0,0,20,92)
				upper_p.offset.y=-46.0
				upper_p.scale=Vector2.ONE
				upper_p.modulate=Color("e8d6c8")
				var arm_b:Sprite2D=stage.paint("oak_girder_beam",x+dir_in*12.0,192,28,-13,dir_in<0.0)
				arm_b.scale.y=0.85
				arm_b.modulate=Color("e2cebe")
				stage.paint("hanging_lamp",x+dir_in*18.0,212,16,-7).modulate=Color("f6e0c2")
				stage.dressing.glow(x+dir_in*18.0,200,42,Color("ffb05798"),-5)
		_construct()
		if opened or game.tour:_open(false)
	elif id=="1D":
		# Framed dark-oak interior parlor doorway beneath the 2nd floor, boarded with rough-sawn planks until slashed open!
		var p_frame:Sprite2D=stage.paint("wooden_doorframe",594,289,56,-11)
		p_frame.scale.y=120.0/p_frame.region_rect.size.y
		p_frame.modulate=Color("d6beae")
		if not opened and not game.tour:
			wall=stage.solid(580,168,Vector2(28,120))
			boards=Node2D.new()
			stage.add_child(boards)
			for seg_y in [[288,60.0,false],[230,60.0,true]]:
				var barr:Sprite2D=stage.paint("timber_barricade",594,float(seg_y[0]),28,-4,bool(seg_y[2]),boards)
				barr.scale.y=float(seg_y[1])/barr.region_rect.size.y
				barr.modulate=Color("edd8c8")
			stage.dressing.glow(594,248,34,Color("d88f4a66"),-2,boards)
	elif id=="3D":
		# Smooth invisible slope ramps flush with y=288 Ground paired with 3D.tscn's basalt StairsTiles!
		# Short 1px-high lip bridges across x=1184 and x=1712 prevent the player capsule snagging on pool walls.
		_ramp(Vector2(1176,287.5),Vector2(1194,287.5),false)
		_ramp(Vector2(1192,287.5),Vector2(1312,328),false)
		_ramp(Vector2(1584,328),Vector2(1704,287.5),false)
		_ramp(Vector2(1702,287.5),Vector2(1720,287.5),false)
		for x in [1236,1448,1660]:
			var support:Sprite2D=stage.paint("pillar",x,338,40,-22)
			support.scale.y=132.0/support.region_rect.size.y
			support.modulate=Color("6b5d72")
		stage.dressing.glow(1448,284,138,Color("ff9d4938"),-24)
		for edge_x in [1236,1660]:
			var jamb:Sprite2D=stage.paint("pillar",edge_x,232,34,-9)
			jamb.scale.y=176.0/jamb.region_rect.size.y
			jamb.modulate=Color("59576e")
		for x in [1264,1448,1632]:
			stage.paint("hanging_lamp",x,256,16,-8).modulate=Color("f4dcc2")
			stage.dressing.glow(x,246,48,Color("ffae6898"),-4)
	elif id=="3A":
		for x in [1080,1376]:
			stage.paint("furnace_grate",x,290,36,-4).modulate=Color("c8a4b0")
			stage.dressing.glow(x,280,32,Color("ff5c3e70"),-5)
			vent_embers_3a.append(stage.dressing.sparks(Vector2(x,285),Vector2(14,2),Color("ff8a48c0"),Vector2(0,-24),1.0,8,-3))

func _switches()->Array:
	match id:
		"1B":return [Vector2(1528,288),Vector2(2016,288)]
		"1E":return [Vector2(400,288)]
		"2E":return [Vector2(280,272),Vector2(1040,272)]
	return []

func _near_switch()->bool:
	for pt in _switches():
		if actor.position.distance_to(pt)<44:return true
	return false

func _construct():
	var ends:Array=BRIDGES[id]
	var a:Vector2=ends[0]
	var b:Vector2=ends[1]
	var n:=ceili(a.distance_to(b)/52.0)
	for i in n:
		var section:=Node2D.new()
		stage.add_child(section)
		section.position=a.lerp(b,(i+0.5)/n)
		section.rotation=(b-a).angle()
		var surface:Sprite2D=stage.paint("ledge" if id in ["1E","2E"] else "oak_girder_beam",0,11,a.distance_to(b)/n+3,-3,i%2==0,section)
		surface.scale.y=(13.0 if id in ["1E","2E"] else 11.0)/surface.region_rect.size.y
		if id=="2E":
			surface.modulate=Color("98dfed")
		elif id=="1E":
			surface.modulate=Color("8c9db4")
			if i%2==1:
				var foot:=328 if section.position.x>528 and section.position.x<688 else 288
				var length:=maxf(8,foot-section.position.y)
				var col:Sprite2D=stage.paint("plinth" if length<44.0 else "pillar",0,7,16,-13,false,section)
				col.offset.y=0
				col.rotation=-section.rotation
				col.position=Vector2(0,length*0.5+4).rotated(-section.rotation)
				col.scale.y=length/col.region_rect.size.y
				col.modulate=Color("6b788e")
		elif i%2==0 and id=="1B":
			var river_p:Sprite2D=stage.paint("oak_support_post",0,44,16,-13,false,section)
			river_p.scale.y=42.0/river_p.region_rect.size.y
			river_p.modulate=Color("cbb6a4")
		section.hide()
		bridges.append(section)

func _ramp(start:Vector2,finish:Vector2,draw_surface:=true):
	var span:=start.distance_to(finish)
	var body:StaticBody2D=stage.solid(start.x,start.y,Vector2(span,9))
	body.collision_layer=32
	body.get_child(0).one_way_collision=true
	body.rotation=(finish-start).angle()
	walkways.append([start,finish])
	if draw_surface:
		var art:Sprite2D=stage.paint("ledge",span/2.0,18,span,-3,false,body)
		art.scale.y=19/art.region_rect.size.y
		art.modulate=Color("838998")

func _open(animate:bool):
	opened=true
	lift=0.0 if animate else 1.0
	for base_sp in levers:base_sp.modulate=Color("9ad8d4")
	for arm_sp in lever_arms:
		arm_sp.rotation=0.58
		arm_sp.modulate=Color("9af2ea")
	if animate:
		game.flags["works"+id]=true
		game.save()
		game.sound.cue("hoist")
	else:_finish()

func _finish():
	for segment in bridges:segment.show()
	var ends:Array=BRIDGES[id]
	_ramp(ends[0],ends[1],false)
	queue_redraw()

func interact()->bool:
	if opened or not _near_switch():return false
	_open(true)
	return true

func tick(dt:float):
	clock+=dt
	hint=""
	if BRIDGES.has(id):
		if not opened and _near_switch():
			hint={"1B":"F   Hạ cầu qua sông","1E":"F   Hạ ván nghiêng lên điện thờ","2E":"F   Mở đường dưới vòm đá"}[id]
		if opened and lift<1:
			lift=minf(1,lift+dt*1.35)
			for i in bridges.size():bridges[i].visible=i<lift*bridges.size()
			if lift==1:_finish()
		if id=="1B" and actor.position.y>308:
			var left:=actor.position.x<1776
			actor.position=Vector2(1536 if left else 2016,284)
			actor.velocity=Vector2.ZERO
			game.say("Dùng F tại cần gạt bên bờ để hạ cầu" if not opened else "Đã trở lại bờ",1.2)
	elif id=="1D" and wall and not opened:
		var dx:=594.0-actor.position.x
		if absf(dx)<85 and actor.position.y>214:
			hint="J / E   Phá ván gỗ đóng cửa xuống hầm"
			if absf(dx)<64 and dx*actor.facing>0 and actor.state in [YiPlayer.State.ATTACK, YiPlayer.State.SEAL_BREAK]:
				opened=true
				wall.collision_layer=0
				boards.hide()
				FX.play(stage,"hit-spark",Vector2(594,255),0.32,0.92)
				game.flags.works1D=true
				game.sound.cue("hoist")
				game.save()
	elif id=="3D" and actor.position.x>1040 and actor.position.x<1580:
		hint="Đường hầm trần thấp   •   Lướt qua dốc rồi tiếp cận lính gác"
	elif id=="3A":
		_alarm()

func _alarm():
	var t:=fmod(clock,3.6)
	var inside:=actor.position.x>960 and actor.position.x<1460
	if inside:hint="Shift   Lướt qua vệt đỏ hoặc chờ nó tắt"
	if not flashing and t>2.63:
		flashing=true
		for x in [1080,1376]:FX.play(stage,"BossRitualPillar",Vector2(x,288),0.59,0.72)
	if t<1.5:
		flashing=false
		hit_once=false
	if t>2.78 and t<3.13 and not hit_once and not game.tour and actor.position.y>229:
		for x in [1080,1376]:
			if absf(actor.position.x-x)<23 and actor._iframes_timer<=0 and actor.state!=YiPlayer.State.DASH:
				hit_once=true
				actor.hp=maxf(1.0,actor.hp-7)
				actor._iframes_timer=0.8
				actor._emit_stats()
	queue_redraw()

func _draw():
	if id=="1B":
		# Subtle dark wrought-iron drawbridge chains & oak handrails
		for side in [1584,1968]:
			var end:=1776.0 if opened else float(side)
			draw_line(Vector2(side,186),Vector2(end,287),Color("2a1d24"),2.6)
			draw_line(Vector2(side,185),Vector2(end,286),Color("9e7858"),1.0)
		if opened:
			for x in range(1604,1968,33):
				draw_line(Vector2(x,258),Vector2(x,286),Color("3e2b24"),2.6)
			draw_line(Vector2(1584,258),Vector2(1968,258),Color("8f6848"),2.4)
	if id=="3A":
		var t:=fmod(clock,3.6)
		if t>=1.65 and t<=2.68:
			var heat:=(t-1.65)/1.03
			for x in [1080,1376]:
				# Organic glowing coal fissure on the recessed iron grate (no translucent red rectangle box!)
				draw_line(Vector2(x-16,287),Vector2(x+16,287),Color(1.0,0.48+0.35*heat,0.18,0.45+0.50*heat),2.4)
				draw_line(Vector2(x-10,285),Vector2(x+10,285),Color(1.0,0.82,0.42,0.35*heat),1.5)
