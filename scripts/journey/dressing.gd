extends Node2D
## Stage dressing only. The collision data lives in scenes/terrain.
const FLAME=preload("res://shaders/journey_lamp.gdshader")
const AIR=preload("res://shaders/journey_air.gdshader")
const FRAME=preload("res://shaders/journey_frame.gdshader")
const Rooms=preload("res://scripts/journey/rooms.gd")
const PALETTE=[Color("ffbd72"),Color("96d4e2"),Color("ff656d")]
const METAL=Color("37283b")
const WARM=Color("ffb750a0")
const MOSS=[Color("493521"),Color("64421e"),Color("aa7228"),Color("d4a944")]
const HERB=[Color("162131"),Color("253441"),Color("42565c"),Color("74887b")]
const RUBY=[Color("21152a"),Color("392039"),Color("6c323f"),Color("ae5153")]
var stage
var id:String
var cfg:Dictionary
var area:int
var rng=RandomNumberGenerator.new()
var marks=[]
var shadow:Polygon2D
var hero_light:ColorRect
var air_panel:ColorRect
var core_sparks_3e:CPUParticles2D
var actor:YiPlayer
var sun:Color
var _wade_splash_cd := 0.0

func panel(holder:Node,rect:Rect2,z:int,shader:Shader)->ColorRect:
	var n:=ColorRect.new()
	n.mouse_filter=Control.MOUSE_FILTER_IGNORE
	n.position=rect.position
	n.size=rect.size
	n.z_index=z
	var m=ShaderMaterial.new()
	m.shader=shader
	n.material=m
	holder.add_child(n)
	return n

func glow(x:float,y:float,r:float,c:Color=WARM,z:int=-7,parent:Node=null)->ColorRect:
	var n=panel(self if parent==null else parent,Rect2(x-r,y-r,r*2,r*2),z,FLAME)
	n.material.set_shader_parameter("lamp",c)
	n.material.set_shader_parameter("flicker",x*0.31)
	return n

func build(host:Node2D,key:String,room:Dictionary):
	stage=host
	id=key
	cfg=room
	area=stage.chapter
	rng.seed=key.hash()
	sun=PALETTE[area]
	var width:int=cfg.w
	# Haze separates distant facades from the playable frontage.
	var top_y:int=cfg.get("top",0)
	var bot_y:int=Rooms.bottom_y(id)
	var air=panel(self,Rect2(0,top_y,width,bot_y-top_y),-40,AIR)
	air_panel = air
	var air_tint:Color = Color("d85a6c") if id=="3E" else [Color("edb386"),Color("89bccf"),Color("dc7382")][area]
	air.material.set_shader_parameter("tint",air_tint)
	air.material.set_shader_parameter("sun",0.20 if id=="3E" else (1.0 if cfg.art<3 else 0.34))
	panel(self,Rect2(-640,top_y-360,width+1280,bot_y+720-top_y),60,FRAME)
	# Static backdrops, landmarks, and pixel-art ground foliage/fences are authored inside scenes/rooms/<id>.tscn!
	# Attach dynamic shader lights directly to the authored Landmarks so moving any lamp/house in Godot Editor moves its light too!
	_attach_landmark_lights()
	_weather()
	shadow=Polygon2D.new()
	shadow.z_index=-1
	shadow.color=Color("100b1ec8")
	var points:=PackedVector2Array()
	for i in 18:
		points.append(Vector2(14,2.1)*Vector2.from_angle(i*TAU/18))
	shadow.polygon=points
	add_child(shadow)
	hero_light=glow(0,0,64,[Color("ffe09f68"),Color("c4f1ff6a"),Color("ffc2b864")][area],-2)

func _attach_landmark_lights():
	if not is_instance_valid(stage.room_scene):
		return
	var landmarks: Node = stage.room_scene.get_node_or_null("Landmarks")
	if landmarks:
		for child in landmarks.get_children():
			if not (child is Sprite2D):
				continue
			var sp: Sprite2D = child
			var name_id: String = str(sp.get_meta("kind", ""))
			var x: float = sp.position.x
			var y: float = sp.position.y
			var w: float = float(sp.get_meta("span", 40.0))
			match name_id:
				"lamp": glow(x,y-w*1.06,50)
				"hanging_lamp","lantern": glow(x,y-11,44,Color("ffbe689c"),-6)
				"house":
					glow(x+4,y-w*0.204,61,Color("ffb247ce"))
					glow(x+w*0.23,y-w*0.36,25,Color("ff953e61"))
				"mill":
					var side := 1 if sp.flip_h else -1
					glow(x+side*w*0.46,y-w*0.263,48)
					glow(x+side*w*0.26,y-w*0.73,45,Color("ff923068"))
				"palace": glow(x,y-w*0.53,w*0.51,Color("ff223876"))
				"watch": glow(x,y-w*1.18,w*0.4,Color("ff9d4973"))
				"crystal": glow(x,y-w*0.37,42,Color("ff2c5460"))
				"stockade":
					for s in [-1,1]: glow(x+s*w*0.278,y-w*0.526,28,Color("ffae3c65"))
				"abbey":
					for s in [-1,1]: glow(x+s*w*0.279,y-w*0.206,33,Color("ffb44973"))
				"prisoner_crates":
					glow(x+w*0.36,y-10.0,22,Color("ff863c72"),-5)
				"soul_lantern":
					glow(x,y-w*1.55,40,Color("5cf2eaa8"),-6)
				"belltower_grille":
					glow(x,y-46.0,48,Color("56b8e054"),-26)
					glow(x,y-22.0,26,Color("ff446846"),-25)
				"lancet_window":
					var win_col: Color = Color("ff7c8852") if area == 2 else (Color("ffba7050") if area == 0 else Color("9ed4ff58"))
					var spill_col: Color = Color("ff6e7c38") if area == 2 else (Color("ffae643a") if area == 0 else Color("a6dcff42"))
					glow(x, y - 64.0, 76.0, win_col, -32)
					glow(x + 18.0, minf(y + 42.0, 290.0), 58.0, spill_col, -9)
				"siphon_conduit":
					glow(x,y-12.0,46,Color("ff2e505e"),-24)
				"drained_husks":
					glow(x,y-10.0,26,Color("ff2c523c"),-6)
				"royal_armor_rack":
					glow(x,y-24.0,28,Color("ffd48836"),-6)
	if cfg.has("cp"):
		glow(cfg.cp,float(cfg.get("cp_y",Rooms.floor_y(id,cfg.cp)))-42.0,68,Color("58ede6b9"),-2)
	if cfg.has("balcony"):
		glow(cfg.balcony[0],cfg.balcony[1]-42,68,Color("58ede6b9"),-2)

func entrance(p:Array):
	var x:float=p[0]
	var y:float=p[1]
	var open:=Node2D.new()
	var lock:=Node2D.new()
	add_child(open)
	add_child(lock)
	stage.doors[p[0]]=[open,lock]
	# A single threshold belongs to a building. No architectural overlay on its facade.
	var integrated:=false
	var fy_door:=float(Rooms.floor_y(id,x))
	for d in cfg.decor:
		if d[0] in ["stockade","abbey","palace","house"] and absf(x-d[1])<22 and absf(y-fy_door)<=4.0:
			integrated=true
	var seal_y:=y-28
	var arch_tint:Color=[Color("e5d5c8"),Color("a8bfd6"),Color("b892a6")][area]
	if p[3] in ["latch","back"]:
		# Grounded doorway frame + rune-sealed gate (auto-scaled cleanly under low decks like 1E, and NO false-affordance pogo_lamp!)
		var headroom := 76.0
		for dk_p in cfg.get("decks", []):
			if x >= float(dk_p[0]) - 16.0 and x <= float(dk_p[0] + dk_p[2]) + 16.0 and float(dk_p[1]) < y - 18.0:
				headroom = minf(headroom, y - float(dk_p[1]) - 8.0)
		var h_ratio := clampf(headroom / 68.0, 0.66, 1.0)
		if id == "1D":
			stage.paint("wooden_doorframe", x, y + 2, 56, -10).modulate = Color("e2ccbc")
		elif not integrated:
			var d_void: Sprite2D = stage.paint("arch", x, y + 2, 62.0 * h_ratio, -11)
			d_void.modulate = Color("0c0a14eb")
			stage.paint("arch", x, y + 2, 74.0 * h_ratio, -10).modulate = arch_tint
		var gate:Sprite2D=stage.paint("sealed_gate",x,y+2,(36.0 if id == "1D" else 44.0) * h_ratio,-8,false,lock)
		gate.modulate=[Color("b8a89e"),Color("9cb2c8"),Color("b290a2")][area]
		seal_y = y - 28.0 * h_ratio
		if id == "1D":
			var br_1d: Sprite2D = stage.paint("oak_girder_beam", x + 32, y - 46, 18, -9)
			br_1d.scale.y = 0.65
			br_1d.modulate = Color("cbb4a2")
			stage.paint("hanging_lamp", x + 34, y - 28, 16, -7).modulate = Color("f6dfc0")
			glow(x + 34, y - 38, 28, Color("ffbe6898"), -6)
		elif h_ratio > 0.82:
			stage.paint("soul_lantern", x + 34, y + 1, 15, -7).modulate = Color("cde8f2")
			glow(x + 34, y - 22, 30, Color("6cece89c"), -6)
	elif p[3]=="seal":
		# Heavy iron-bound rune-sealed gate physically barring sealed thresholds (1B->1D & 1C->2A) until broken with Phá Ấn (E)!
		var sgate:Sprite2D=stage.paint("sealed_gate",x,y+2,46 if integrated else 50,-5,false,lock)
		sgate.modulate=[Color("c8a89e"),Color("a8bed4"),Color("be9cb0")][area]
		if not integrated:
			var s_void: Sprite2D = stage.paint("arch", x, y + 2, 64, -10)
			s_void.modulate = Color("0c0a14eb")
			stage.paint("arch",x,y+2,78,-9).modulate=arch_tint
	elif p[3]=="crack":
		# Grounded mossy stone cellar bulkhead arch leaking shadowy darkness & cold underground draft ("bức tường nứt lộ ánh tối")!
		var dark_void:Sprite2D=stage.paint("arch",x,y+2,64,-10,false,lock)
		dark_void.modulate=Color("0d101af2")
		stage.paint("arch",x,y+2,70,-9,false,lock).modulate=Color("9e8e84")
		var rubble:Sprite2D=stage.paint("cracked_wall",x,y,42,-8,false,lock)
		rubble.scale.y=42.0/rubble.region_rect.size.y
		rubble.modulate=[Color("9c8b7e"),Color("8ca2b8"),Color("a27e90")][area]
		glow(x,y-22,30,Color("54d6e854"),-7,lock)
		sparks(Vector2(x,y-18),Vector2(12,10),Color("7ae8f288"),Vector2(-4,-10),2.6,6,-6)
		stage.paint("arch",x,y+2,70,-9,false,open).modulate=arch_tint
	elif p[3]=="floor":
		var slab:Sprite2D=stage.paint("rotten_floor",x,y+17,64,-4,false,lock)
		slab.texture_filter=CanvasItem.TEXTURE_FILTER_NEAREST
		slab.scale=Vector2.ONE
		slab.modulate=Color("f2e4ea")
		glow(x,y+4,34,Color("ff325264"),-5,lock)
		# Breached subterranean tunnel mouth descending into 3D Undercroft (replaces out-of-place green mossy village rock!)
		var pit_void := ColorRect.new()
		pit_void.position = Vector2(x - 28.0, y - 1.0)
		pit_void.size = Vector2(56.0, 14.0)
		pit_void.color = Color("090710f4")
		pit_void.z_index = -3
		open.add_child(pit_void)
		for s_rim: float in [-1.0, 1.0]:
			var rim: Sprite2D = stage.paint("ledge", x + s_rim * 24.0, y + 6.0, 20.0, -2, s_rim > 0.0, open)
			rim.scale.y = 8.0 / rim.region_rect.size.y
			rim.modulate = Color("8c6e80")
		glow(x, y + 2.0, 36.0, Color("ff36586e"), -4, open)
		sparks(Vector2(x, y + 2.0), Vector2(18.0, 3.0), Color("ff6482b0"), Vector2(0.0, -16.0), 1.8, 10, -2).reparent(open)
		seal_y=y-11
	elif p[3]=="bell":
		# Tall Gothic stone belfry portal with the bronze signal bell suspended OVERHEAD (never sitting flat on the floor!)
		var b_void: Sprite2D = stage.paint("arch", x, y + 2, 68, -12)
		b_void.scale.y = 86.0 / b_void.region_rect.size.y
		b_void.modulate = Color("0a101cf0")
		var b_arch: Sprite2D = stage.paint("arch", x, y + 2, 84, -11)
		b_arch.scale.y = 98.0 / b_arch.region_rect.size.y
		b_arch.modulate = arch_tint
		var b_gate: Sprite2D = stage.paint("sealed_gate", x, y + 2, 44, -9, false, lock)
		b_gate.modulate = Color("9cb4cc")
		for s_bp: float in [-28.0, 28.0]:
			var b_pier: Sprite2D = stage.paint("pillar", x + s_bp, y + 2, 16, -11)
			b_pier.scale.y = 128.0 / b_pier.region_rect.size.y
			b_pier.modulate = Color("6b7f98")
		var b_lintel: Sprite2D = stage.paint("ledge", x, y - 118, 72, -10)
		b_lintel.scale.y = 10.0 / b_lintel.region_rect.size.y
		b_lintel.modulate = Color("7b90aa")
		var b_chain := Line2D.new()
		b_chain.points = PackedVector2Array([Vector2(x, y - 116), Vector2(x, y - 96)])
		b_chain.width = 2.0
		b_chain.default_color = Color("242838")
		b_chain.z_index = -11
		add_child(b_chain)
		stage.paint("suspended_bronze_bell", x, y - 62, 36, -10).modulate = Color("d0dced")
		seal_y = y - 88
	elif p[3]=="lift":
		for side in [-1,1]:
			var post:Sprite2D=stage.paint("pillar",x+36*side,y,16,-11)
			post.scale.y=72.0/post.region_rect.size.y
			post.modulate=Color("7b6878")
			var line=Line2D.new()
			line.add_point(Vector2(x+32*side,y-68))
			line.add_point(Vector2(x+32*side,y-4))
			line.width=1.6
			line.default_color=METAL
			line.z_index=-10
			add_child(line)
		var cap:Sprite2D=stage.paint("ledge",x,y-58,92,-10)
		cap.scale.y=12.0/cap.region_rect.size.y
		cap.modulate=Color("857282")
	elif p[3]=="bridge":
		# Recessed medieval gatehouse timber postern door leading to the bridge (no baked red-X chains when unlocked!)
		var p_door: Sprite2D = stage.paint("wooden_doorframe", x, y + 2, 52, -13)
		p_door.modulate = Color("cbb4a4")
		var p_lock: Sprite2D = stage.paint("sealed_gate", x, y + 2, 34, -12, false, lock)
		p_lock.modulate = Color("b69c90")
		seal_y = y - 24
	elif p[3]=="return":
		# GDD Mục 3: Lối thoát hiểm của hoàng gia — cửa ngầm sau ngai ở 3E, chỉ mở từ bên trong!
		var r_void: Sprite2D = stage.paint("arch", x, y + 2, 54, -11)
		r_void.modulate = Color("0b0712f2")
		stage.paint("arch", x, y + 2, 68, -10).modulate = arch_tint
		var r_lock: Sprite2D = stage.paint("sealed_gate", x, y + 2, 40, -9, false, lock)
		r_lock.modulate = Color("a88498")
		stage.paint("soul_lantern", x - 30, y + 1, 15, -8).modulate = Color("dec4d4")
		seal_y = y - 24
	elif p[3]=="sky":
		# Twin Gothic stone portal piers flanking the high rooftop Ritual Barrier (never a single pillar colliding with the barrier!)
		for s_ob: float in [-20.0, 20.0]:
			var ob: Sprite2D = stage.paint("pillar", x + s_ob, y + 2, 16, -8)
			ob.scale.y = 64.0 / ob.region_rect.size.y
			ob.modulate = Color("99adc2")
		var ob_cap: Sprite2D = stage.paint("ledge", x, y - 58, 56, -8)
		ob_cap.scale.y = 9.0 / ob_cap.region_rect.size.y
		ob_cap.modulate = Color("8aa0b8")
	elif not integrated and (id=="2A" and x>1380):
		# 2A lower crypt portal already has an authored sunken Gothic vault archway in Landmarks
		pass
	elif not integrated and id == "1D":
		stage.paint("wooden_doorframe", x, y + 2, 56, -9).modulate = Color("e8d2c2")
	elif not integrated and id == "1B" and x < 100:
		# Keep 1B's western watermill wheel completely clear of overlapping signposts!
		pass
	elif not integrated and (area >= 1 or cfg.art >= 3):
		var u_void: Sprite2D = stage.paint("arch", x, y + 2, 64, -11)
		u_void.modulate = Color("0b0c16eb")
		stage.paint("arch", x, y + 2, 78, -10).modulate = arch_tint
	elif not integrated and x>100 and x<cfg.w-90:
		stage.paint("arch",x,y,92,-9).modulate=arch_tint
	elif not integrated:
		var sign:Sprite2D=stage.paint("sign",x,y,38,-9,x<cfg.w*0.5)
		sign.modulate=Color("e2cfc4")
	if p[3] in ["veil","sky"]:
		# Authentic Gothic pixel-art rune barrier (replaces flat purple ColorRect!)
		var bar:Sprite2D=stage.paint("ritual_barrier",x,y+2,22,-4,false,lock)
		bar.scale.y=84.0/bar.region_rect.size.y
		bar.modulate=Color("f2ccff")
		glow(x,y-42,50,Color("b45cff9a"),-3,lock)
		var host_game: Node = stage.get_parent()
		if host_game != null and "tour" in host_game and host_game.tour:
			var t_bar: Sprite2D = stage.paint("ritual_barrier", x, y + 2, 22, -4, false, open)
			t_bar.scale.y = 84.0 / t_bar.region_rect.size.y
			t_bar.modulate = Color("f2ccffc8")
			glow(x, y - 42, 46, Color("b45cff84"), -3, open)
	if not p[3].is_empty() and p[3]!="crack":
		glow(x,seal_y,43,Color("ff3156cb"),-3,lock)
		var seal:Sprite2D=stage.paint("mark",x,seal_y+10,11,-2,false,lock)
		seal.modulate=Color("ff6d6c")
	var light=glow(x,y-19,44,Color("ffc06a62"),-3,open)
	marks.append([x,y,light])

func _process(delta):
	if not is_instance_valid(actor):return
	var feet:=actor.position
	var in_water := false
	var surf_y := feet.y
	if stage != null and "water_rects" in stage:
		for wr in stage.water_rects:
			var r: Rect2 = wr
			if feet.x >= r.position.x and feet.x <= r.end.x and feet.y >= r.position.y + 2.0 and feet.y <= r.end.y + 6.0:
				in_water = true
				surf_y = r.position.y
				break
	shadow.position=feet
	shadow.visible=actor.is_on_floor() and not in_water
	if in_water and actor.is_on_floor() and absf(actor.velocity.x) > 15.0:
		_wade_splash_cd -= delta
		if _wade_splash_cd <= 0.0:
			_wade_splash_cd = 0.16
			var drop := CPUParticles2D.new()
			drop.material = stage.art
			drop.position = Vector2(feet.x, surf_y + 1.0)
			drop.one_shot = true
			drop.explosiveness = 0.92
			drop.amount = 6
			drop.lifetime = 0.34
			drop.direction = Vector2(-signf(actor.velocity.x) * 0.4, -1.0).normalized()
			drop.spread = 38.0
			drop.initial_velocity_min = 18.0
			drop.initial_velocity_max = 42.0
			drop.gravity = Vector2(0.0, 165.0)
			drop.scale_amount_min = 1.0
			drop.scale_amount_max = 1.8
			drop.color = Color("cde8eecc")
			drop.z_index = 2
			add_child(drop)
			drop.emitting = true
			get_tree().create_timer(0.45).timeout.connect(func(): if is_instance_valid(drop): drop.queue_free())
	else:
		_wade_splash_cd = 0.0
	hero_light.position=feet-Vector2(58,76)
	for marker in marks:
		var near:float=feet.distance_to(Vector2(marker[0],marker[1]))
		marker[2].modulate.a=0.36+0.62*clampf((93.0-near)/65.0,0,1)

# Ambient motion follows the actual landmark, not the camera.
func sparks(at:Vector2,extent:Vector2,tint:Color,drift:Vector2,lifetime:float,amount:int,z:int):
	var n:=CPUParticles2D.new()
	n.material=stage.art
	n.position=at
	n.emission_shape=CPUParticles2D.EMISSION_SHAPE_RECTANGLE
	n.emission_rect_extents=extent
	n.color=tint
	n.amount=amount
	n.lifetime=lifetime
	n.preprocess=lifetime
	n.gravity=Vector2.ZERO
	n.direction=drift.normalized()
	n.spread=19
	n.initial_velocity_min=drift.length()*0.76
	n.initial_velocity_max=drift.length()*1.27
	n.scale_amount_min=0.45
	n.scale_amount_max=1.35
	n.z_index=z
	var ramp:=Gradient.new()
	ramp.offsets=PackedFloat32Array([0.0,0.19,0.68,1.0])
	ramp.colors=PackedColorArray([Color(1,1,1,0),Color.WHITE,Color(1,1,1,0.71),Color(1,1,1,0)])
	n.color_ramp=ramp
	add_child(n)
	return n

func _weather():
	if cfg.has("cp"):
		sparks(Vector2(cfg.cp,float(Rooms.floor_y(id,cfg.cp))-38.0),Vector2(7,5),Color("84fff3"),Vector2(3,-19),2.8,14,2)
	if cfg.has("balcony"):
		sparks(Vector2(cfg.balcony[0],cfg.balcony[1]-38),Vector2(7,5),Color("84fff3"),Vector2(3,-19),2.8,14,2)
	if id=="1A":
		var mist=sparks(Vector2(528,308),Vector2(18,2),Color("bbe4e7c9"),Vector2(-16,-41),0.86,32,3)
		mist.gravity=Vector2(0,95)
	if id=="3B":
		for gap in cfg.pools:
			var center=(gap[0]+gap[1])*0.5
			sparks(Vector2(center,329),Vector2(240,9),Color("ff9656"),Vector2(13,-27),4.4,36,-3)
			glow(center,358,168,Color("f6323c66"),-5)
	if cfg.art>=3:
		sparks(Vector2(cfg.w*0.5,73),Vector2(cfg.w*0.5,95),Color("fff2c29a"),Vector2(6,12),8.0,76,-2)
	if id=="1B":
		sparks(Vector2(648,232),Vector2(30,18),Color("ffcf83cf"),Vector2(-6,-7),3,16,-3)
	if id=="1D":
		# Warm golden sunset rays & dust motes streaming down through the broken roof breach (x=688..944) onto the 2nd floor!
		glow(816,-36,138,Color("ffae588c"),-35)
		glow(848,68,128,Color("ffb86264"),-35)
		sparks(Vector2(816,-48),Vector2(110,18),Color("ffd896c8"),Vector2(10,28),4.2,28,-2)
	if id=="1E":
		# Groundwater droplets dripping from the low damp stone cellar vaults into the underground pool!
		var drips: CPUParticles2D = sparks(Vector2(608,24),Vector2(220,6),Color("9ad8e6b8"),Vector2(0,68),1.6,22,-1)
		drips.gravity = Vector2(0,140)
		glow(608,302,110,Color("4aa8c448"),-8)
	if id=="2A":
		# Live cascading cliff waterfalls & rising spray mist behind the Monastery stone forecourt ("Sân đá dưới thác nước")
		var main_fall: CPUParticles2D = sparks(Vector2(1184,-36),Vector2(22,190),Color("cbeeffa8"),Vector2(-3,148),1.8,54,-36)
		main_fall.gravity = Vector2(0,115)
		var main_mist: CPUParticles2D = sparks(Vector2(1184,282),Vector2(48,5),Color("d2f2ffba"),Vector2(-10,-32),1.3,28,-33)
		main_mist.gravity = Vector2(0,42)
		glow(1184,264,86,Color("7adcf542"),-37)
		var west_fall: CPUParticles2D = sparks(Vector2(436,118),Vector2(14,96),Color("c4e8fba0"),Vector2(-2,132),1.6,28,-36)
		west_fall.gravity = Vector2(0,105)
		var west_mist: CPUParticles2D = sparks(Vector2(436,282),Vector2(28,4),Color("cceeffad"),Vector2(-8,-26),1.2,18,-33)
		west_mist.gravity = Vector2(0,38)
		# Cold soul-mist rising from the sunken Crypt archway on the lower right (x=1396 -> 2C)
		sparks(Vector2(1396,288),Vector2(24,8),Color("6cf4eeba"),Vector2(-12,-14),2.4,16,-4)
		glow(1396,266,54,Color("4cdce862"),-7)
	if id=="2B":
		# Eerie crimson crystal abyss glow & drifting spores beneath the Monastery bell-tower roofs + high moonlit wind wisps!
		for gap in cfg.pools:
			var c_x: float = (float(gap[0]) + float(gap[1])) * 0.5
			var ext_x: float = (float(gap[1]) - float(gap[0])) * 0.42
			glow(c_x,342,148,Color("e82e4e58"),-6)
			sparks(Vector2(c_x,334),Vector2(ext_x,6),Color("ff5c78b8"),Vector2(7,-18),2.6,14,-3)
		sparks(Vector2(cfg.w*0.5,64),Vector2(cfg.w*0.48,74),Color("cfe8ff82"),Vector2(-32,4),5.2,34,-2)
	if id=="2C":
		# Stagnant groundwater droplets dripping from the crypt arches into both pools ("nước đọng")
		for px_pool: float in [520.0, 1248.0]:
			var c_drips: CPUParticles2D = sparks(Vector2(px_pool,42),Vector2(76,5),Color("8ce6f2ad"),Vector2(0,64),1.7,14,-1)
			c_drips.gravity = Vector2(0,130)
			glow(px_pool,302,88,Color("48c8d846"),-8)
	if id=="2D":
		# Diagonal silver-blue moonlight dust motes streaming from the tall stained-glass lancet windows onto the sanctuary stone floor!
		for wx_m: float in [704.0, 1000.0, 1304.0]:
			sparks(Vector2(wx_m,118),Vector2(28,36),Color("cceaffb4"),Vector2(14,26),4.4,16,-3)
	if id=="2E":
		# Distinct crimson Citadel glow & distant red Core embers on the eastern horizon against the deep indigo night (foreshadowing Chapter 3!) + crystal chasm glow
		glow(1088,186,210,Color("ff224064"),-56)
		glow(1116,204,116,Color("ff3c588e"),-55)
		sparks(Vector2(1104,224),Vector2(96,24),Color("ff5c74ad"),Vector2(-6,-18),3.6,20,-54)
		glow(656,342,210,Color("e82e4e54"),-6)
		sparks(Vector2(656,334),Vector2(260,6),Color("ff5c78b4"),Vector2(7,-18),2.6,18,-3)
	if id=="3D":
		# Streaming crimson life-force threads coursing eastward through the undercroft & low crushing-gate tunnel toward 3E's Core!
		sparks(Vector2(620,164),Vector2(480,34),Color("ff486ad0"),Vector2(68,-2),2.4,34,-4)
		sparks(Vector2(1448,274),Vector2(220,18),Color("ff5878dc"),Vector2(76,0),1.8,26,-4)
		sparks(Vector2(1940,192),Vector2(160,22),Color("ff4c6ed4"),Vector2(66,-4),2.0,20,-4)
	if id=="3E":
		core_sparks_3e = sparks(Vector2(cfg.w*0.5,281),Vector2(cfg.w*0.5,13),Color("ff7052e7"),Vector2(-11,-29),5,89,-3)
