extends Node2D
## Each room shares the same unit grid and the same controller. Only the active room is built.
const CURRENTS=preload("res://assets/environment/return/currents.png")
const ASCENT = preload("res://assets/environment/return/ascent.png")
const HORIZONS = preload("res://assets/environment/return/horizons.png")
const OUTSIDE = preload("res://assets/environment/return/panels.png")
const INSIDE = preload("res://assets/environment/return/interiors.png")
const KIT = preload("res://assets/environment/return/kit.png")
const OLD = preload("res://assets/environment/momiji/architecture.png")
const EXTRA = preload("res://assets/environment/momiji/accents.png")
const RELICS = preload("res://assets/environment/momiji/relics.png")
const FACADES=preload("res://assets/environment/return/landmarks.png")
const GOTHIC_LANTERN=preload("res://assets/props/gothic_pogo_lantern.png")
const ROTTEN_FLOOR=preload("res://assets/props/rotten_floor.png")
const HANGING_LAMP=preload("res://assets/props/gothic_hanging_lamp.png")
const RITUAL_BARRIER=preload("res://assets/props/ritual_barrier.png")
const SEALED_GATE=preload("res://assets/props/sealed_gate.png")
const CRACKED_WALL=preload("res://assets/props/cracked_wall.png")
const LORE_SCROLL=preload("res://assets/props/lore_scroll.png")
const TRUTH_SEAL=preload("res://assets/props/truth_seal.png")
const SKILL_PEDESTAL=preload("res://assets/props/skill_pedestal.png")
const LEVER_BASE=preload("res://assets/props/iron_lever_base.png")
const LEVER_ARM=preload("res://assets/props/iron_lever_arm.png")
const WINCH_WHEEL=preload("res://assets/props/fire_winch_wheel.png")
const FURNACE_GRATE=preload("res://assets/props/furnace_grate.png")
const WHETSTONE_SHARD=preload("res://assets/props/whetstone_shard.png")
const CHARM_CHEST=preload("res://assets/props/charm_chest.png")
const WATERMILL_WHEEL=preload("res://assets/props/watermill_wheel.png")
const WATERMILL_PIER=preload("res://assets/props/watermill_pier.png")
const VILLAGE_WELL=preload("res://assets/props/village_well.png")
const ABANDONED_CART=preload("res://assets/props/abandoned_cart.png")
const VILLAGER_FOOTPRINTS=preload("res://assets/props/villager_footprints.png")
const PALISADE_STAKES=preload("res://assets/props/palisade_stakes.png")
const PRISONER_CRATES=preload("res://assets/props/prisoner_crates.png")
const SOUL_LANTERN=preload("res://assets/props/soul_stone_lantern.png")
const BELLTOWER_GRILLE=preload("res://assets/props/crypt_belltower_grille.png")
const LANCET_WINDOW=preload("res://assets/props/sanctuary_lancet_window.png")
const TORN_BANNER=preload("res://assets/props/torn_citadel_banner.png")
const GARGOYLE_STATUE=preload("res://assets/props/trap_gargoyle.png")
const SIPHON_CONDUIT=preload("res://assets/props/siphon_vein_conduit.png")
const ROYAL_THRONE=preload("res://assets/props/royal_throne.png")
const PRISONER_WAGON=preload("res://assets/props/prisoner_wagon.png")
const DRAINED_HUSKS=preload("res://assets/props/drained_husks.png")
const ROYAL_ARMOR_RACK=preload("res://assets/props/royal_armor_rack.png")
const TIMBER_LOFT=preload("res://assets/props/timber_guard_loft.png")
const TIMBER_BARRICADE=preload("res://assets/props/timber_barricade.png")
const WOODEN_DOORFRAME=preload("res://assets/props/wooden_doorframe.png")
const OAK_POST=preload("res://assets/props/oak_support_post.png")
const OAK_POST_SHAFT=preload("res://assets/props/oak_post_shaft.png")
const OAK_POST_PLINTH=preload("res://assets/props/oak_post_plinth.png")
const OAK_GIRDER=preload("res://assets/props/oak_girder_beam.png")
const OAK_BRACE=preload("res://assets/props/oak_knee_brace.png")
const SUSPENDED_BELL=preload("res://assets/props/suspended_bronze_bell.png")
const GREAT_BELL=preload("res://assets/props/great_bronze_bell.png")
const PITCHED_ROOF=preload("res://assets/props/pitched_tile_roof.png")
const BATTLEMENT=preload("res://assets/props/gothic_battlement_parapet.png")
const PIXEL_PROPS:=[GOTHIC_LANTERN,ROTTEN_FLOOR,HANGING_LAMP,RITUAL_BARRIER,SEALED_GATE,CRACKED_WALL,LORE_SCROLL,TRUTH_SEAL,SKILL_PEDESTAL,LEVER_BASE,LEVER_ARM,WINCH_WHEEL,FURNACE_GRATE,WHETSTONE_SHARD,CHARM_CHEST,WATERMILL_WHEEL,WATERMILL_PIER,VILLAGE_WELL,ABANDONED_CART,VILLAGER_FOOTPRINTS,PALISADE_STAKES,PRISONER_CRATES,SOUL_LANTERN,BELLTOWER_GRILLE,LANCET_WINDOW,TORN_BANNER,GARGOYLE_STATUE,SIPHON_CONDUIT,ROYAL_THRONE,PRISONER_WAGON,DRAINED_HUSKS,ROYAL_ARMOR_RACK,TIMBER_LOFT,TIMBER_BARRICADE,WOODEN_DOORFRAME,OAK_POST,OAK_POST_SHAFT,OAK_POST_PLINTH,OAK_GIRDER,OAK_BRACE,SUSPENDED_BELL,GREAT_BELL,PITCHED_ROOF,BATTLEMENT]
const Rooms=preload("res://scripts/journey/rooms.gd")
const GameSettings=preload("res://scripts/journey/game_settings.gd")
const ABYSS_SHADER=preload("res://shaders/abyss_ember_mist.gdshader")
var dressing=preload("res://scripts/journey/dressing.gd").new()
const ATLAS := {
	"house":[FACADES,6,9,490,482], "mill":[FACADES,511,11,507,480],
	"stockade":[FACADES,1035,14,500,477],"abbey":[FACADES,4,505,500,499],
	"viaduct":[FACADES,698,742,142,259],"clerestory":[FACADES,145,557,223,444],
	"cloister":[FACADES,517,599,501,405],"palace":[FACADES,1028,505,506,499],
	"cottage":[KIT,12,10,310,299], "watch":[KIT,397,2,157,309],
	"tree":[KIT,602,0,364,310], "sign":[KIT,1011,11,217,300],
	"arch":[KIT,8,323,330,300], "column":[KIT,418,318,110,306],
	"pillar":[KIT,424,446,98,178], "plinth":[KIT,422,550,102,74],
	"bell":[KIT,646,341,273,284], "banner":[KIT,962,312,265,333],
	"fire":[KIT,81,625,172,310], "door":[KIT,350,627,245,305],
	"wall":[KIT,635,654,286,261], "box":[KIT,964,651,262,262],
	"brick":[KIT,25,966,268,260], "ledge":[KIT,315,1043,318,116],
	"lamp":[KIT,685,918,190,329], "crystal":[KIT,900,959,354,272],
	"stone":[EXTRA,1028,592,488,333], "lantern":[HANGING_LAMP,0,0,16,22],
	"hanging_lamp":[HANGING_LAMP,0,0,16,22],
	"branch":[EXTRA,8,69,510,391], "fern":[OLD,867,864,360,342],
	"beam":[OLD,426,1022,402,71], "rock":[OLD,45,884,326,308],
	"plank":[RELICS,635,522,267,468], "post":[RELICS,721,656,95,334],
	"mark":[RELICS,676,41,185,369], "sun":[RELICS,1077,21,364,420],
	"pogo_lamp":[GOTHIC_LANTERN,0,0,15,22], "rotten_floor":[ROTTEN_FLOOR,0,0,64,20],
	"ritual_barrier":[RITUAL_BARRIER,0,0,16,56], "sealed_gate":[SEALED_GATE,0,0,43,64],
	"cracked_wall":[CRACKED_WALL,0,0,48,48], "lore_scroll":[LORE_SCROLL,0,0,20,20],
	"truth_seal":[TRUTH_SEAL,0,0,12,18], "skill_pedestal":[SKILL_PEDESTAL,0,0,25,36],
	"iron_lever_base":[LEVER_BASE,0,0,20,16], "iron_lever_arm":[LEVER_ARM,0,0,8,22],
	"fire_winch_wheel":[WINCH_WHEEL,0,0,28,28], "furnace_grate":[FURNACE_GRATE,0,0,36,8],
	"whetstone_shard":[WHETSTONE_SHARD,0,0,26,16], "charm_chest":[CHARM_CHEST,0,0,25,20],
	"village_well":[VILLAGE_WELL,0,0,52,58], "abandoned_cart":[ABANDONED_CART,0,0,64,36],
	"villager_footprints":[VILLAGER_FOOTPRINTS,0,0,48,10],
	"palisade_stakes":[PALISADE_STAKES,0,0,56,38],
	"prisoner_crates":[PRISONER_CRATES,0,0,52,32],
	"soul_lantern":[SOUL_LANTERN,0,0,16,38],
	"belltower_grille":[BELLTOWER_GRILLE,0,0,68,86],
	"lancet_window":[LANCET_WINDOW,0,0,56,140],
	"torn_banner":[TORN_BANNER,0,0,26,62],
	"gargoyle_statue":[GARGOYLE_STATUE,0,0,30,28],
	"siphon_conduit":[SIPHON_CONDUIT,0,0,80,24],
	"royal_throne":[ROYAL_THRONE,0,0,58,78],
	"prisoner_wagon":[PRISONER_WAGON,0,0,76,44],
	"drained_husks":[DRAINED_HUSKS,0,0,56,26],
	"royal_armor_rack":[ROYAL_ARMOR_RACK,0,0,34,48],
	"timber_guard_loft":[TIMBER_LOFT,0,0,76,64],
	"timber_barricade":[TIMBER_BARRICADE,0,0,28,56],
	"wooden_doorframe":[WOODEN_DOORFRAME,0,0,56,68],
	"oak_support_post":[OAK_POST,0,0,20,96],
	"oak_post_shaft":[OAK_POST_SHAFT,0,0,20,160],
	"oak_post_plinth":[OAK_POST_PLINTH,0,0,20,16],
	"oak_girder_beam":[OAK_GIRDER,0,0,64,12],
	"oak_knee_brace":[OAK_BRACE,0,0,24,24],
	"suspended_bronze_bell":[SUSPENDED_BELL,0,0,56,64],
	"great_bronze_bell":[GREAT_BELL,0,0,112,128],
	"pitched_roof":[PITCHED_ROOF,0,0,96,36],
	"battlement":[BATTLEMENT,0,0,64,20],
	"stone_lamp":[OLD,544,447,198,376]
}
var art := CanvasItemMaterial.new()
var width := 0
var chapter := 0
var room_scene: Node2D
var panorama: Sprite2D
var close_plane: Node2D
var far_plane: Node2D
var platforms: Array = []
var deck_bounds: Array = []
var arena_gates: Array = []
var pickups: Dictionary = {}
var doors := {}
var pendulums: Array = []
var mill_wheels: Array = []
var weather_motes: CPUParticles2D
var weather_base_amount := 64
var gpu_emitters: Array = []
var time := 0.0
var ceiling_y:=0
var bottom_y:=360
var room_id:=""
var active_cfg: Dictionary = {}
var pathfinder = null

func paint(id: String, x: float, feet: float, span: float, z := -8, flip := false, holder: Node = self) -> Sprite2D:
	var o: Array = ATLAS[id]
	var s := Sprite2D.new()
	s.texture = o[0]
	s.region_enabled = true
	s.region_rect = Rect2(o[1],o[2],o[3],o[4])
	s.region_filter_clip_enabled = true
	s.material = art
	if o[0] in PIXEL_PROPS:
		s.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	elif o[0] in [FACADES,KIT] or span<60:
		s.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	s.scale = Vector2.ONE * (span / o[3])
	s.position = Vector2(x,feet)
	s.offset.y = -o[4] * 0.5
	s.z_index = z
	s.flip_h = flip
	holder.add_child(s)
	return s

func solid(left: float, top: float, size: Vector2) -> StaticBody2D:
	var body := StaticBody2D.new()
	var box := CollisionShape2D.new()
	var shape := RectangleShape2D.new()
	shape.size = size
	box.shape = shape
	body.position = Vector2(left,top)
	box.position = size * 0.5
	body.collision_layer = 1
	body.collision_mask = 0
	body.add_child(box)
	add_child(body)
	return body

# Load the real authored multi-layer TileMap room scene directly (zero runtime map code-gen!).
func _load_authored_room(id: String) -> void:
	var packed: PackedScene = load("res://scenes/rooms/" + id + ".tscn")
	room_scene = packed.instantiate() as Node2D
	add_child(room_scene)
	panorama = room_scene.get_node("Panorama")
	panorama.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	far_plane = room_scene.get_node("FarPlane")
	close_plane = room_scene.get_node("ClosePlane")
	var landmarks_node: Node = room_scene.get_node_or_null("Landmarks")
	if landmarks_node:
		for child in landmarks_node.get_children():
			if child is Sprite2D and str(child.get_meta("kind", "")) == "mill":
				var msp: Sprite2D = child
				var sc: float = msp.scale.x
				var dir_s: float = -1.0 if msp.flip_h else 1.0
				var wheel_sp := Sprite2D.new()
				wheel_sp.texture = WATERMILL_WHEEL
				wheel_sp.material = art
				wheel_sp.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
				wheel_sp.position = msp.position + Vector2(dir_s * 171.5, -135.0) * sc
				wheel_sp.scale = Vector2.ONE * ((162.0 * sc) / 92.0)
				wheel_sp.modulate = msp.modulate
				wheel_sp.z_index = msp.z_index + 1
				landmarks_node.add_child(wheel_sp)
				mill_wheels.append([wheel_sp, -0.82 if msp.flip_h else 0.82])
				var pier_sp := Sprite2D.new()
				pier_sp.texture = WATERMILL_PIER
				pier_sp.material = art
				pier_sp.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
				pier_sp.position = msp.position + Vector2(dir_s * 172.5, -76.0) * sc
				pier_sp.scale = Vector2.ONE * sc
				pier_sp.flip_h = msp.flip_h
				pier_sp.modulate = msp.modulate
				pier_sp.z_index = msp.z_index + 2
				landmarks_node.add_child(pier_sp)
	var terrain: Node2D = room_scene.get_node("Terrain")
	for node in terrain.get_children():
		var deck := node as TileMapLayer
		if not deck: continue
		deck.material = art
		# Strictly whitelist one-way platforms & fragile decks so Ground/Walls/Stairs/Deco never leak into deck_bounds!
		if not (deck.name.begins_with("Platform") or deck.name.begins_with("Fragile")):
			continue
		var rect := deck.get_used_rect()
		if rect.size.x == 0: continue
		var data := deck.get_cell_tile_data(rect.position)
		if data == null: continue
		var pos := deck.position + deck.map_to_local(rect.position) - Vector2(deck.tile_set.tile_size) * 0.5
		var w := rect.size.x * deck.tile_set.tile_size.x
		deck_bounds.append([pos.x, pos.y, w])
		if data.get_custom_data("fragile"):
			_suspend(pos.x, pos.y, w, deck)
			# Store a copy once. Erasing a cell removes both art and the one-way shape.
			platforms.append({"art": deck, "origin": pos, "w": w, "timer": -1.0,
				"stamp": deck.get_pattern(deck.get_used_cells()), "cell": rect.position})

func _supports(x:float,y:float,w:float,id:String) -> void:
	var center:=x+w*0.5
	var floor_at:=float(Rooms.floor_y(id,center))
	if id=="1C" and y<100:
		# Clean cantilevered Gothic stone corbel brackets keep gatehouse & sanctuary vistas unobstructed.
		var corbel:=paint("ledge",center,y+24,w+2,-16)
		corbel.scale.y=20.0/corbel.region_rect.size.y
		corbel.modulate=Color("7b655c") if chapter==0 else Color("6c7e98")
		for px in [x+14,x+w-14]:
			var cap:=paint("column",px,y+52,16,-17)
			cap.scale.y=44.0/cap.region_rect.size.y
			cap.modulate=Color("66534d") if chapter==0 else Color("5e6f88b0")
		return
	if id=="2A" and y<150:
		# Keep the cathedral waterfall vista clean: use short sculpted corbel arches unless a real floor sits close below.
		if x==834:
			for px in [x+11,x+w-11]:
				var chain:=Line2D.new()
				chain.points=PackedVector2Array([Vector2(px,ceiling_y-16),Vector2(px,y+9)])
				chain.width=1.9
				chain.default_color=Color("2a233f")
				chain.z_index=-11
				add_child(chain)
				paint("mark",px,y+9,9,-9)
				paint("lantern",px,y+49,13,-11)
			return
		var arch_count:=2 if w>239 else 1
		var span:=w/arch_count
		# Clean cantilevered stone corbel arches on elevated 2A landings (no hanging square column stubs).
		for i in arch_count:
			var cx:=x+span*(i+0.5)
			var corbel:=paint("ledge",cx,y+24,span+2,-17)
			corbel.scale.y=20.0/corbel.region_rect.size.y
			corbel.modulate=Color("72829ee8")
		if w>180:
			paint("banner",center,y+92,72,-14).modulate=Color("c49ca4")
		for side in [-1,1]:
			var vine:=paint("fern",center+side*(w*0.5-11),y+8,30,-12,side==1)
			vine.rotation=PI
			vine.modulate=Color("40516b")
		return
	if id in ["2B","2E"] or (id=="2A" and x>=1240):
		# Slate ledges are the cornices of masonry spanning the ravine.
		var high:=y<175
		var face:Sprite2D=paint("viaduct" if high or int(x)%2 else "clerestory",center,377,w-6,-17)
		face.scale.y=(373-y)/face.region_rect.size.y
		face.self_modulate=Color("687d9be1") if high else Color("6d81a19b")
		if high:
			for d in [-1,1]:
				paint("column",center+d*(w/2-10),y+73,15,-13).self_modulate=Color("57677c")
		return
	if chapter==0:
		if id=="1E":
			# Crypt 1E uses dark stone arches instead of village wood posts.
			var arch_bot:=floor_at+8.0
			if w>=125 and y<floor_at-52.0:
				var arch:=paint("viaduct",center,arch_bot,w-6,-15)
				arch.scale.y=maxf(12.0,arch_bot-4.0-y)/arch.region_rect.size.y
				arch.self_modulate=Color("6e7b94")
			else:
				for px in [x+13,x+w-13]:
					var p_bot:=float(Rooms.floor_y(id,px))+12.0
					var col:=paint("column",px,p_bot,22,-14)
					col.scale.y=maxf(12.0,p_bot-6.0-y)/col.region_rect.size.y
					col.self_modulate=Color("7e869ed8")
			return
		if id=="1B" and x==1168: return
		# The posts and tie beams meet the actual contoured floor or stream bed cleanly.
		var inset:=13.0
		var min_bot:=9999.0
		for px in [x+inset,x+w-inset]:
			var p_bot:=float(Rooms.floor_y(id,px))+6.0
			if id=="1A" and p_bot>310.0: p_bot=343.0
			min_bot=minf(min_bot,p_bot)
			var p:=paint("post",px,p_bot,14,-16)
			p.scale.y=maxf(8.0,p_bot-y-5.0)/p.region_rect.size.y
			p.modulate=Color("c8b49e")
		var end:=minf(y+49.0,min_bot-2.0)
		if end>y+12.0:
			_brace(Vector2(x+inset,end),Vector2(x+inset+26,y+9),false)
			_brace(Vector2(x+w-inset-26,y+9),Vector2(x+w-inset,end),true)
		if id=="1D" or (id=="1C" and y<floor_at-70.0):
			var shelf:=paint("beam",center,y+49,w-26,-18)
			shelf.scale.y=6/shelf.region_rect.size.y
			shelf.modulate=Color("4a5650")
		return
	if id=="2C" and w>=120 and y<floor_at-50.0:
		# Frame crypt bells cleanly inside wide Gothic arches without middle pillars clipping them.
		var arch:=paint("viaduct",center,floor_at+8.0,w-4,-15)
		arch.scale.y=maxf(12.0,floor_at+2.0-y)/arch.region_rect.size.y
		arch.self_modulate=Color("6e7e98")
		return
	if w>=125 and y<floor_at-60.0:
		var arch:=paint("viaduct",center,floor_at+8.0,w-6,-15)
		arch.scale.y=maxf(12.0,floor_at+4.0-y)/arch.region_rect.size.y
		arch.self_modulate=Color("807286" if chapter==2 else "75839d")
	else:
		for px in [x+13,x+w-13]:
			var p_bot:=float(Rooms.floor_y(id,px))+14.0
			var col:=paint("column",px,p_bot,22,-14)
			col.scale.y=maxf(12.0,p_bot-6.0-y)/col.region_rect.size.y
			col.self_modulate=Color("90859cdd")

func _brace(a:Vector2,b:Vector2,flip:bool):
	var beam:=paint("beam",0,0,a.distance_to(b),-17,flip)
	beam.offset.y=0
	beam.scale.y=6.0/beam.region_rect.size.y
	beam.rotation=(b-a).angle()
	beam.position=(a+b)*0.5
	beam.modulate=Color("3f4d48")

func _suspend(x:float,y:float,w:float,deck:TileMapLayer):
	var fixture:=Node2D.new()
	fixture.z_index=-10
	add_child(fixture)
	# Crumbling dark-basalt ruined bridge piers & broken Gothic arch ribs BELOW the unstable span (NO boxy sky cages!).
	var center_s := x + w * 0.5
	var bot_s := 358.0
	var span_h := maxf(48.0, bot_s - (y + 6.0))
	var corbel := paint("ledge", center_s, y + 20.0, w + 4.0, -14, false, fixture)
	corbel.scale.y = 14.0 / corbel.region_rect.size.y
	corbel.modulate = Color("6b4b58")
	var ruin_arch := paint("arch", center_s, bot_s, w - 4.0, -18, false, fixture)
	ruin_arch.scale.y = span_h / ruin_arch.region_rect.size.y
	ruin_arch.modulate = Color("4f3644d8")
	for px in [x + 12.0, x + w - 12.0]:
		var pier_s := paint("pillar", px, bot_s, 20.0, -17, false, fixture)
		pier_s.scale.y = (span_h + 4.0) / pier_s.region_rect.size.y
		pier_s.modulate = Color("47303ee4")
	var rope:=Line2D.new()
	rope.width=2.0
	rope.default_color=Color("341e2e")
	for k in 13:
		var t:=k/12.0
		rope.add_point(Vector2(x+12+(w-24)*t,y+8+sin(t*PI)*11))
	fixture.add_child(rope)
	deck.visibility_changed.connect(func():rope.visible=deck.visible)

func _fence(x:float,w:float) -> void:
	var base_y:=float(Rooms.floor_y(room_id,x+w*0.5))
	for h in [base_y-23.0,base_y-9.0]:
		var rail:=paint("beam",x+w*0.5,h,w,-19)
		rail.scale.y=7.0/rail.region_rect.size.y
		rail.self_modulate=Color("4b5a52")
	for k in range(0,int(w)+1,46):
		var py:=float(Rooms.floor_y(room_id,x+k))
		paint("post",x+k,py+3.0,12,-18).self_modulate=Color("bfa994")

func _background(cfg: Dictionary,id: String) -> void:
	# Deep atmospheric sky/vault backing prevents any uncovered background edge in tall rooms.
	var sky_back:=ColorRect.new()
	sky_back.position=Vector2(-320,ceiling_y-120)
	sky_back.size=Vector2(width+640,bottom_y-ceiling_y+260)
	sky_back.z_index=-90
	if cfg.art>=3:
		sky_back.color=[Color("1b151a"),Color("131a29"),Color("1f121c")][chapter]
	else:
		sky_back.color=Color("152440") if id=="2E" else [Color("493237"),Color("203047"),Color("391d2b")][chapter]
	add_child(sky_back)
	panorama = Sprite2D.new()
	panorama.centered = false
	panorama.texture = INSIDE if cfg.art>=3 else OUTSIDE
	if id in ["1A","2B","3B"]: panorama.texture = HORIZONS
	panorama.region_enabled = true
	panorama.region_rect = Rect2(1,[2,419,837][cfg.art%3],1252,411)
	panorama.region_filter_clip_enabled = true
	var room_h:=float(bottom_y-ceiling_y)
	var base_scale:=0.89
	if id!="2A" and room_h>360.0:
		base_scale=clampf((room_h+16.0)/411.0,0.89,1.34)
	panorama.scale = Vector2.ONE*base_scale
	panorama.position.y = ceiling_y-2
	if id in ["1B","2E"]:
		panorama.texture=CURRENTS
		panorama.region_rect=Rect2(1,{"1B":2,"2E":420}[id],1252,411)
		if id=="2E":
			panorama.modulate=Color("6f86b2")
	if id=="2A":
		panorama.texture=ASCENT
		panorama.region_enabled=false
		panorama.scale=Vector2.ONE*0.75
		panorama.modulate=Color("decdec")
	panorama.z_index = -80
	var grade := ShaderMaterial.new()
	grade.shader = preload("res://shaders/return_haze.gdshader")
	var fog_col:Color=[Color("d09676"),Color("63859c"),Color("c28090")][chapter]
	var fog_str:float=0.32 if cfg.art<3 else 0.24
	match id:
		"1E":
			# Damp earthy cellar beneath the village — visually distinct from 1D attic and 2C Monastery Catacomb.
			fog_col=Color("221c22")
			fog_str=0.58
		"2D":
			# Grand Gothic Cathedral Sanctuary interior (Chính điện) bathed in moonlit stained-glass blue.
			fog_col=Color("355070")
			fog_str=0.22
		"2E":
			fog_col=Color("233b66")
			fog_str=0.60
		"3D":
			# Deep crimson-obsidian imperial dungeon beneath the Citadel — distinct from 2C Monastery Catacomb.
			fog_col=Color("481f31")
			fog_str=0.50
	grade.set_shader_parameter("fog",fog_col)
	grade.set_shader_parameter("strength",fog_str)
	panorama.material = grade
	panorama.flip_h = id in ["1C","1E","2E","3D"]
	add_child(panorama)
	add_child(far_plane)
	add_child(close_plane)
	var leaves:bool=cfg.art==0
	var motes := CPUParticles2D.new()
	var leaf := AtlasTexture.new()
	leaf.atlas=EXTRA
	leaf.region=Rect2(333,275,27,20) if leaves else Rect2(1296,226,17,16)
	motes.texture=leaf
	motes.material=art
	motes.position=Vector2(width/2.0, ceiling_y-16 if leaves else bottom_y-39)
	motes.emission_shape=CPUParticles2D.EMISSION_SHAPE_RECTANGLE
	motes.emission_rect_extents=Vector2(width/2.0+180,17)
	motes.amount=72
	motes.lifetime=13.0
	motes.preprocess=12.0
	motes.direction=Vector2(0.36,1 if leaves else -1)
	motes.spread=29
	motes.initial_velocity_min=18
	motes.initial_velocity_max=35
	motes.gravity=Vector2(0,0)
	motes.angular_velocity_min=-142
	motes.angular_velocity_max=142
	motes.scale_amount_min=0.06
	motes.scale_amount_max=0.17 if leaves else 0.11
	motes.color=[Color("ffccbccc"),Color("8ab9ffff"),Color("fbff7666")][chapter]
	motes.z_index=3
	add_child(motes)

# Walkable slopes share their endpoints with the detailed map. Only the bank lips
# overlap the tile floor. The middle stays shallow enough to wade across on foot.
const Masonry=preload("res://scripts/journey/masonry.gd")
var paths:Array=[]
var water_rects:Array[Rect2]=[]
var bed_crystals:Array[Sprite2D]=[]

func walkway(start:Vector2,finish:Vector2,kind:String="ledge",one_way:=true):
	var span:=start.distance_to(finish)
	var body:=solid(start.x,start.y,Vector2(span,8))
	body.rotation=(finish-start).angle()
	if one_way:
		body.collision_layer=32
		body.get_child(0).one_way_collision=true
	paths.append([start,finish,body])
	if kind=="ledge" and (start.y!=finish.y or start.y>=276):
		# Visual treads are authored directly in the room's StairsTiles TileMapLayer (no vector masonry draw_rect!).
		return body
	var parts:=ceili(span/89.0)
	for i in parts:
		var slab:=paint(kind,(i+0.5)*span/parts,14,span/parts+1,-5,false,body)
		slab.scale.y=15.0/slab.region_rect.size.y
		slab.modulate=Color("718397") if not one_way else Color("c0bfd3")
	return body

func _ramp_body(start:Vector2,finish:Vector2,one_way:=true)->StaticBody2D:
	var span:=start.distance_to(finish)
	var body:=solid(start.x,start.y,Vector2(span,8))
	body.rotation=(finish-start).angle()
	if one_way:
		body.collision_layer=32
		body.get_child(0).one_way_collision=true
	return body

func terrain_stair(start:Vector2,finish:Vector2,_style:String="stone",_solid_embankment:bool=true):
	var a:=start
	var b:=finish
	if b.x<a.x:
		var tmp:=a
		a=b
		b=tmp
	# Smooth 1-way slope collision paired with the room scene's authored StairsTiles pixel-art TileMapLayer!
	if b.y<a.y:
		var knee:=Vector2(maxf(a.x+8.0,b.x-10.0),b.y)
		_ramp_body(Vector2(a.x-4.0,a.y),knee,true)
		_ramp_body(knee,Vector2(b.x+6.0,b.y),true)
	elif b.y>a.y:
		var knee:=Vector2(minf(b.x-8.0,a.x+10.0),a.y)
		_ramp_body(Vector2(a.x-6.0,a.y),knee,true)
		_ramp_body(knee,Vector2(b.x+4.0,b.y),true)
	else:
		_ramp_body(a,b,true)
	paths.append([a,b,null])

func _build_water_pool(pool: Array, water_style: String) -> void:
	var l: float = float(pool[0])
	var r: float = float(pool[1])
	var bed_y: float = float(pool[2]) if pool.size() > 2 else 328.0
	var ly: float = float(Rooms.floor_y(room_id, l - 16.0))
	var ry: float = float(Rooms.floor_y(room_id, r + 16.0))

	# Measure exact stone step geometry from baked StairsTiles so collision & water align 1:1 with visible masonry!
	var basin_y: float = bed_y
	var flat_l: float = l + 32.0
	var flat_r: float = r - 32.0
	var step_cols: Array = []
	var stairs_tl: TileMapLayer = null
	if is_instance_valid(room_scene):
		stairs_tl = room_scene.get_node_or_null("Terrain/StairsTiles") as TileMapLayer
	if stairs_tl != null and room_id != "1B":
		var ts: int = stairs_tl.tile_set.tile_size.x
		var max_step_y := -1
		for cx in range(int(l / float(ts)), int(r / float(ts))):
			var top_y := 9999
			for cy in range(32, 46):
				if stairs_tl.get_cell_source_id(Vector2i(cx, cy)) != -1:
					top_y = cy * ts
					break
			if top_y < 9999:
				step_cols.append([float(cx * ts), float(top_y)])
				if top_y > max_step_y:
					max_step_y = top_y
		if max_step_y >= int(minf(ly, ry)) + 8:
			basin_y = float(max_step_y)
			var first_bot := -1.0
			var last_bot := -1.0
			for sc in step_cols:
				if float(sc[1]) >= basin_y - 1.0:
					if first_bot < 0.0:
						first_bot = float(sc[0])
					last_bot = float(sc[0]) + float(ts)
			if first_bot >= 0.0 and last_bot > first_bot:
				flat_l = first_bot
				flat_r = last_bot

	# Build crisp walkable step ramps matching the exact stone steps down to the real basin floor (zero mid-water floating!).
	if room_id != "1B":
		walkway(Vector2(l - 4.0, ly), Vector2(flat_l, basin_y))
		if basin_y < bed_y - 2.0:
			walkway(Vector2(flat_l - 2.0, basin_y), Vector2(flat_r + 2.0, basin_y))
		walkway(Vector2(flat_r, basin_y), Vector2(r + 4.0, ry))

	# Shallow water contained strictly inside the stone trough (stops flush at basin_y — never bleeds through solid stone below!).
	var depth: float = 11.0 if (basin_y - minf(ly, ry)) <= 26.0 else (16.0 if room_id != "1B" else 20.0)
	var water_top: float = basin_y - depth
	var water_bot: float = basin_y + 1.0
	var wx0: float = l
	var wx1: float = r
	if not step_cols.is_empty():
		var ts_w: float = float(stairs_tl.tile_set.tile_size.x)
		var first_wet := -1.0
		var last_wet := -1.0
		for sc in step_cols:
			if float(sc[1]) > water_top:
				if first_wet < 0.0:
					first_wet = float(sc[0])
				last_wet = float(sc[0]) + ts_w
		if first_wet >= 0.0 and last_wet > first_wet:
			wx0 = maxf(l, first_wet - 7.0)
			wx1 = minf(r, last_wet + 7.0)

	var wrect := Rect2(wx0, water_top, maxf(16.0, wx1 - wx0), maxf(8.0, water_bot - water_top))
	water_rects.append(wrect)
	var water := WaterPool.new()
	water.setup(wrect.position, wrect.size, water_style)
	add_child(water)

func _trim_solids(cfg:Dictionary):
	for b in cfg.get("solids",[]):
		var bx:float=b[0]
		var by:float=b[1]
		var bw:float=b[2]
		var bh:float=b[3]
		var kind:String=b[4] if b.size()>4 else "brick"
		# Add dark underside stone cornice or timber beam lintel to overhead vaults/piers so masonry reads grounded.
		if by+bh<276.0 and bw>=24.0:
			var lintel:=paint("beam" if kind=="wood" else "ledge",bx+bw*0.5,by+bh+8.0,bw+6.0,-4)
			lintel.scale.y=(10.0 if kind=="wood" else 12.0)/lintel.region_rect.size.y
			lintel.modulate=Color("593c2f") if kind=="wood" else ([Color("7c6258"),Color("62768c"),Color("765164")][chapter])
		# Narrow vertical wall-jump piers (bw<=48) that end above a walkway get grounded non-colliding background arch columns down to the floor!
		if bw<=48.0 and bh>=96.0 and by+bh<272.0:
			var floor_y:=float(Rooms.floor_y(room_id,bx+bw*0.5))
			if floor_y-(by+bh)>16.0 and floor_y<=300.0:
				var col:=paint("column",bx+bw*0.5,floor_y+4.0,bw+10.0,-15)
				col.scale.y=(floor_y+4.0-(by+bh-6.0))/col.region_rect.size.y
				col.modulate=[Color("6e564f"),Color("526478"),Color("614254")][chapter]
				# Add a crisp stone cap on top of free-standing chimney piers
				var cap:=paint("ledge",bx+bw*0.5,by+6.0,bw+8.0,-4)
				cap.scale.y=10.0/cap.region_rect.size.y
				cap.modulate=[Color("8c6f63"),Color("6e8196"),Color("865d72")][chapter]
	if room_id=="1C":
		# Connect the twin 1C watchtower chimney piers with a crisp vaulted gatehouse arch & stone cornice (no raw bitmap edge).
		var arch_bg:=paint("viaduct",1584,266,112,-16)
		arch_bg.scale.y=188.0/arch_bg.region_rect.size.y
		arch_bg.modulate=Color("594442cc")
		var arch_cap:=paint("ledge",1584,84,116,-15)
		arch_cap.scale.y=10.0/arch_cap.region_rect.size.y
		arch_cap.modulate=Color("74584e")

func _sync_cfg_from_markers(cfg: Dictionary) -> void:
	if not is_instance_valid(room_scene):
		return
	var markers_node: Node = room_scene.get_node_or_null("Markers")
	if markers_node == null:
		return
	var is_synced: bool = bool(markers_node.get_meta("editor_synced", false))
	var foes_list: Array = []
	var ports_list: Array = []
	var lanterns_list: Array = []
	var has_cp := false
	var has_balcony := false
	var has_gift := false
	var has_note := false
	var has_npc := false
	for child in markers_node.get_children():
		if not (child is Node2D):
			continue
		var m: Node2D = child
		if not m.visible:
			continue
		var kind := ""
		if "marker_kind" in m:
			kind = String(m.get("marker_kind"))
		elif m.name.begins_with("Spawn_"):
			kind = "enemy"
		elif m.name.begins_with("Port_"):
			kind = "port"
		elif m.name == "Checkpoint":
			kind = "checkpoint"
		elif m.name == "Balcony":
			kind = "balcony"
		elif m.name.begins_with("Gift"):
			kind = "gift"
		elif m.name == "Note":
			kind = "note"
		elif m.name.begins_with("NPC"):
			kind = "npc"
		elif m.name.begins_with("Lantern"):
			kind = "lantern"
		var mx: int = int(roundf(m.position.x))
		var my: int = int(roundf(m.position.y))
		match kind:
			"enemy":
				var sp: String = String(m.get("species")) if ("species" in m) else "goblin"
				if not ("species" in m):
					var parts := m.name.split("_")
					if parts.size() >= 3:
						sp = "_".join(parts.slice(1, parts.size() - 1))
					elif parts.size() == 2:
						sp = parts[1]
				foes_list.append([sp, mx, my])
			"port":
				var dst: String = String(m.get("target_room")) if ("target_room" in m) else ""
				var lk: String = String(m.get("lock_kind")) if ("lock_kind" in m) else ""
				if lk == "none":
					lk = ""
				if not dst.is_empty() and Rooms.CHAPTER.has(dst):
					ports_list.append([mx, my, dst, lk])
			"checkpoint":
				cfg["cp"] = mx
				cfg["cp_y"] = my
				has_cp = true
			"balcony":
				cfg["balcony"] = [mx, my]
				has_balcony = true
			"gift":
				var gk: String = String(m.get("gift_kind")) if ("gift_kind" in m) else ""
				if gk == "none":
					gk = ""
				if not gk.is_empty():
					cfg["gift"] = [mx, my, gk]
					has_gift = true
			"note":
				var ntxt: String = String(m.get("note_text")) if ("note_text" in m) else ""
				if ntxt.is_empty() and cfg.has("note") and cfg.note.size() >= 3:
					ntxt = String(cfg.note[2])
				cfg["note"] = [mx, my, ntxt]
				has_note = true
			"npc":
				cfg["npc_pos"] = [mx, my]
				has_npc = true
			"lantern":
				lanterns_list.append([mx, my])
	if is_synced or not foes_list.is_empty():
		cfg["foes"] = foes_list
	if not ports_list.is_empty():
		cfg["ports"] = ports_list
	if is_synced or not lanterns_list.is_empty():
		if lanterns_list.is_empty():
			cfg.erase("lanterns")
		else:
			cfg["lanterns"] = lanterns_list
	if is_synced and not has_cp:
		cfg.erase("cp")
		cfg.erase("cp_y")
	if is_synced and not has_balcony:
		cfg.erase("balcony")
	if is_synced and not has_gift:
		cfg.erase("gift")
	if is_synced and not has_note:
		cfg.erase("note")
	if is_synced and not has_npc:
		cfg.erase("npc_pos")

func build(id: String, cfg: Dictionary) -> void:
	art.light_mode = CanvasItemMaterial.LIGHT_MODE_UNSHADED
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	room_id = id
	active_cfg = cfg
	width = cfg.w
	chapter = int(id.left(1))-1
	ceiling_y=cfg.get("top",0)
	bottom_y=Rooms.bottom_y(id)
	# Instantiate the complete authored multi-layer TileMap room scene directly!
	_load_authored_room(id)
	_sync_cfg_from_markers(cfg)
	solid(-24,ceiling_y-40,Vector2(24,bottom_y+60-ceiling_y))
	solid(width,ceiling_y-40,Vector2(24,bottom_y+60-ceiling_y))
	solid(0,ceiling_y-34,Vector2(width,34))
	# Ambient drifting particles (autumn leaves outdoors in Ch1, spirit/ember motes elsewhere)
	var leaves:bool=cfg.art==0
	var motes := CPUParticles2D.new()
	var leaf := AtlasTexture.new()
	leaf.atlas=EXTRA
	leaf.region=Rect2(333,275,27,20) if leaves else Rect2(1296,226,17,16)
	motes.texture=leaf
	motes.material=art
	motes.position=Vector2(width/2.0, ceiling_y-16 if leaves else bottom_y-39)
	motes.emission_shape=CPUParticles2D.EMISSION_SHAPE_RECTANGLE
	motes.emission_rect_extents=Vector2(width/2.0+180,17)
	motes.amount=64
	motes.lifetime=13.0
	motes.preprocess=4.0
	motes.direction=Vector2(0.36,1 if leaves else -1)
	motes.spread=29
	motes.initial_velocity_min=18
	motes.initial_velocity_max=35
	motes.gravity=Vector2(0,0)
	motes.angular_velocity_min=-142
	motes.angular_velocity_max=142
	motes.scale_amount_min=0.06
	motes.scale_amount_max=0.17 if leaves else 0.11
	motes.color=[Color("ffccbccc"),Color("8ab9ffff"),Color("fbff7666")][chapter]
	var fade_ramp := Gradient.new()
	fade_ramp.offsets = PackedFloat32Array([0.0, 0.14, 0.84, 1.0])
	fade_ramp.colors = PackedColorArray([Color(1,1,1,0), Color(1,1,1,1), Color(1,1,1,1), Color(1,1,1,0)])
	motes.color_ramp = fade_ramp
	motes.z_index=3
	add_child(motes)
	weather_motes = motes
	weather_base_amount = 64
	# Add smooth slope collision ramps for stairs (visuals are baked in StairsTiles TileMapLayer!).
	for s in cfg.get("stairs",[]):
		terrain_stair(Vector2(s[0],s[1]),Vector2(s[2],s[3]))
	var water_style:="village" if chapter==0 and id!="1E" else ("cellar" if id=="1E" else ("citadel" if chapter==2 else "crypt"))
	for pool in cfg.get("pools",[]):
		var edge: int=pool[1]
		if pool[0] in cfg.get("dry",[]):continue
		var bed_y:int=int(pool[2]) if pool.size()>2 else 328
		if cfg.has("hazard"):
			var idx:=0
			var x:=int(pool[0])+26
			while x<edge+4:
				var span_w:=56.0+float((idx*29)%31)
				var y_off:=float((idx*11)%9)-3.0
				var shard:=paint("crystal",x,bed_y+24+y_off,span_w,-4,(idx%2)==1)
				shard.self_modulate=Color("b64458") if idx%3!=0 else Color("8c344b")
				bed_crystals.append(shard)
				x+=54+((idx*17)%22)
				idx+=1
			_spawn_abyss_mist_and_embers(float(pool[0]), float(edge), float(bed_y))
		else:
			_build_water_pool(pool, water_style)
	add_child(dressing)
	dressing.build(self,id,cfg)
	for p in cfg.ports: dressing.entrance(p)
	if cfg.has("cp"):
		var cp_y := float(cfg.get("cp_y", Rooms.floor_y(id, cfg.cp)))
		paint("fire",cfg.cp,cp_y,41,-3)
		_spawn_shrine_gpu_sparks(Vector2(float(cfg.cp), cp_y - 18.0))
	if cfg.has("balcony"):
		paint("fire",cfg.balcony[0],cfg.balcony[1],41,-3)
		_spawn_shrine_gpu_sparks(Vector2(float(cfg.balcony[0]), float(cfg.balcony[1]) - 18.0))
	sync_particle_settings()
	for l in cfg.get("lanterns",[]):
		var cord_top := float(ceiling_y)
		if id == "1A":
			# Cantilevered hewn-oak watchtower arm supporting the 1A practice Pogo lantern (never dangling from empty sky!)
			cord_top = 162.0
			var arm := paint("oak_girder_beam", l[0] + 14.0, 166.0, 36.0, -14)
			arm.scale.y = 1.0
			arm.modulate = Color("d8c4b4")
		elif id == "2B":
			# Anchor 2B rooftop Pogo lanterns cleanly to the stone corbel arm directly overhead instead of empty clouds!
			if int(l[0]) == 1720:
				cord_top = 128.0
			else:
				for db in deck_bounds:
					if float(l[0]) >= float(db[0]) - 6.0 and float(l[0]) <= float(db[0]) + float(db[2]) + 6.0 and float(db[1]) <= float(l[1]) - 46.0:
						cord_top = maxf(cord_top, float(db[1]) + 6.0)
		elif id == "2D":
			# Anchor 2D sanctuary bell-gate Pogo lantern [1620,224] to a carved Gothic stone corbel off the belfry pier!
			cord_top = 122.0
			var br_2d := paint("ledge", l[0] + 13.0, 126.0, 34.0, -14)
			br_2d.scale.y = 8.0 / br_2d.region_rect.size.y
			br_2d.modulate = Color("6b7f98")
		elif id == "2E":
			# Anchor all 4 high-roof 2E Pogo lanterns to cantilevered stone corbel arms off adjacent stone decks!
			match int(l[0]):
				384: cord_top = 180.0
				584: cord_top = 108.0
				792: cord_top = 122.0
				952: cord_top = 140.0
		elif id == "3B":
			# Anchor 3B fire-chasm Pogo lanterns [528,240] & [1464,240] to ruined basalt bridge piers instead of floating sticks!
			cord_top = 152.0
			var p_3b := paint("pillar", l[0] + 18.0, 358.0, 20.0, -18)
			p_3b.scale.y = 208.0 / p_3b.region_rect.size.y
			p_3b.modulate = Color("4a3240dc")
			var arm_3b := paint("ledge", l[0] + 10.0, 156.0, 34.0, -15)
			arm_3b.scale.y = 9.0 / arm_3b.region_rect.size.y
			arm_3b.modulate = Color("6c4c5a")
		if cord_top < float(l[1]) - 135.0:
			for sb_l in cfg.get("solids", []):
				if float(l[0]) >= float(sb_l[0]) - 6.0 and float(l[0]) <= float(sb_l[0] + sb_l[2]) + 6.0 and float(sb_l[1] + sb_l[3]) <= float(l[1]) - 46.0:
					cord_top = maxf(cord_top, float(sb_l[1] + sb_l[3]) + 2.0)
			for db_l in deck_bounds:
				if float(l[0]) >= float(db_l[0]) - 6.0 and float(l[0]) <= float(db_l[0]) + float(db_l[2]) + 6.0 and float(db_l[1]) <= float(l[1]) - 46.0:
					cord_top = maxf(cord_top, float(db_l[1]) + 6.0)
		if cord_top < float(l[1]) - 135.0:
			# Grounded cantilevered timber/stone bracket arm so high-tier Pogo lanterns NEVER dangle from empty sky!
			cord_top = float(l[1]) - 68.0
			if chapter == 0:
				var arm_auto := paint("oak_girder_beam", float(l[0]) + 12.0, cord_top + 4.0, 38.0, -14)
				arm_auto.modulate = Color("d8c4b4")
				var post_base := float(Rooms.floor_y(id, float(l[0]) + 26.0))
				for db_p in deck_bounds:
					if float(l[0]) + 26.0 >= float(db_p[0]) and float(l[0]) + 26.0 <= float(db_p[0]) + float(db_p[2]) and float(db_p[1]) > cord_top + 16.0:
						post_base = minf(post_base, float(db_p[1]) + 2.0)
				var post_h := clampf(post_base - cord_top, 36.0, 160.0)
				var p_auto := paint("oak_post_shaft", float(l[0]) + 26.0, cord_top + post_h, 20.0, -15)
				p_auto.region_rect = Rect2(0, 0, 20, post_h)
				p_auto.offset.y = -post_h * 0.5
				p_auto.scale = Vector2.ONE
				p_auto.modulate = Color("cbb6a6")
			else:
				var br_col := Color("6b7f98") if chapter == 1 else Color("6c4c5a")
				var arm_st := paint("ledge", float(l[0]) + 10.0, cord_top + 4.0, 36.0, -14)
				arm_st.scale.y = 9.0 / arm_st.region_rect.size.y
				arm_st.modulate = br_col
				var st_base := float(Rooms.floor_y(id, float(l[0]) + 22.0))
				for db_s in deck_bounds:
					if float(l[0]) + 22.0 >= float(db_s[0]) and float(l[0]) + 22.0 <= float(db_s[0]) + float(db_s[2]) and float(db_s[1]) > cord_top + 16.0:
						st_base = minf(st_base, float(db_s[1]) + 2.0)
				var st_h := clampf(st_base - cord_top, 42.0, 220.0)
				var pil_auto := paint("pillar", float(l[0]) + 22.0, cord_top + st_h, 18.0, -16)
				pil_auto.scale.y = st_h / pil_auto.region_rect.size.y
				pil_auto.modulate = br_col.darkened(0.18)
		var cord := Line2D.new()
		cord.points=PackedVector2Array([Vector2(l[0],cord_top),Vector2(l[0],l[1]-48)])
		cord.width=1.4
		cord.z_index=-23
		cord.default_color=Color("222434d0")
		add_child(cord)
		var lamp := paint("pogo_lamp",l[0],l[1],21)
		lamp.offset.y = lamp.region_rect.size.y*0.5
		lamp.position.y -= 50
		lamp.self_modulate = Color("e8ffff")
		dressing.glow(l[0],l[1]-34,38,Color("54f2f8a0"),-9)
		pendulums.append(lamp)
	if cfg.has("gift"):
		var g: Array = cfg.gift
		var ped_tint: Color = [Color("c4b4a8"), Color("a8bed4"), Color("be9eb2")][chapter]
		if g[2] == "mark":
			paint("skill_pedestal", g[0], g[1] + 2.0, 26.0, -5).modulate = ped_tint
			pickups.gift = paint("truth_seal", g[0], g[1] - 22.0, 15.0, -2)
			var seal_glow: ColorRect = dressing.glow(g[0], g[1] - 33.0, 36.0, Color("ff4c70a8"), -3)
			pickups.gift.visibility_changed.connect(func(): if is_instance_valid(seal_glow): seal_glow.visible = pickups.gift.visible)
		elif g[2] in ["echo", "slam", "focus"]:
			paint("skill_pedestal", g[0], g[1] + 2.0, 25.0, -5).modulate = ped_tint
			pickups.gift = paint("sun", g[0], g[1] - 18.0, 26.0, -2)
			var sk_glow: ColorRect = dressing.glow(g[0], g[1] - 32.0, 38.0, Color("74f0e898"), -3)
			pickups.gift.visibility_changed.connect(func(): if is_instance_valid(sk_glow): sk_glow.visible = pickups.gift.visible)
		elif g[2] == "life":
			pickups.gift = paint("charm_chest", g[0], g[1] + 1.0, 28.0, -2)
			var ch_glow: ColorRect = dressing.glow(g[0], g[1] - 12.0, 34.0, Color("ffd47ca0"), -3)
			pickups.gift.visibility_changed.connect(func(): if is_instance_valid(ch_glow): ch_glow.visible = pickups.gift.visible)
		else:
			pickups.gift = paint("sun", g[0], g[1], 36.0, -2)
			if id == "3E" and get_parent() != null and "tour" in get_parent() and get_parent().tour:
				# Show the Crimson Core cradle behind the Royal Throne even in --tour mode!
				pickups.gift.position = Vector2(2048.0, 236.0)
				pickups.gift.scale *= 1.45
				pickups.gift.modulate = Color("ff3b56e0")
				pickups.gift.show()
				dressing.glow(2048.0, 214.0, 92.0, Color("ff264288"), -5)
				for cd_t in [[-22.0, 266.0, 54.0, false], [22.0, 266.0, 54.0, true], [0.0, 269.0, 66.0, false]]:
					var cr_t := paint("crystal", 2048.0 + float(cd_t[0]), float(cd_t[1]), float(cd_t[2]), -4, bool(cd_t[3]))
					cr_t.modulate = Color("ff6e82")
					cr_t.self_modulate = Color("d82c48ee")
	if cfg.has("note"):
		pickups.note=paint("lore_scroll",cfg.note[0],cfg.note[1],20,-2)
		dressing.glow(cfg.note[0],cfg.note[1]-14,28,Color("ffd07378"),-1)
	if cfg.has("waves"):
		var bounds := Rooms.arena_bounds(id)
		for x in [bounds.x,bounds.y]:
			var fy:=float(Rooms.floor_y(id,x))
			var gate_h:=maxf(300.0,fy-ceiling_y+24.0)
			var body := solid(x-10,ceiling_y,Vector2(20,gate_h))
			var gate := paint("pillar",10,fy-ceiling_y+23.0,42,-1,false,body)
			gate.scale.y=(gate_h+16.0)/gate.region_rect.size.y
			gate.self_modulate=Color("ff6066")
			arena_gates.append(body)
		shut(false)

func shut(closed: bool) -> void:
	for body in arena_gates:
		body.visible=closed
		body.process_mode=PROCESS_MODE_INHERIT if closed else PROCESS_MODE_DISABLED

func _process(delta: float) -> void:
	var camera := get_viewport().get_camera_2d()
	if not camera: return
	var cam_center := camera.get_screen_center_position()
	var x := clampf(cam_center.x-320.0,0.0,maxf(1.0,float(width)-640.0))
	var tex_size:Vector2 = panorama.region_rect.size if panorama.region_enabled else panorama.texture.get_size()
	var pan_size:Vector2 = tex_size * panorama.scale
	var max_sx := maxf(0.0, pan_size.x - 644.0)
	var tx := x / maxf(1.0, float(width) - 640.0)
	panorama.position.x = roundf(x - tx * max_sx - 2.0)
	var span_y := float(bottom_y - ceiling_y - 360)
	if span_y > 0.5:
		var cam_top := clampf(cam_center.y - 180.0, float(ceiling_y), float(bottom_y) - 360.0)
		var ty := clampf((cam_top - float(ceiling_y)) / span_y, 0.0, 1.0)
		var max_sy := maxf(0.0, pan_size.y - 364.0)
		panorama.position.y = roundf(cam_top - ty * max_sy - 2.0)
	else:
		panorama.position.y = ceiling_y - 2.0
	far_plane.position.x=roundf(x*0.23)
	close_plane.position.x=-roundf(x*0.12)
	time+=delta
	for lamp in pendulums:
		lamp.rotation=sin(time*2+lamp.position.x)*0.11
	for mw in mill_wheels:
		if is_instance_valid(mw[0]):
			(mw[0] as Sprite2D).rotation += float(mw[1]) * delta
	if pickups.has("gift") and is_instance_valid(pickups.gift) and not active_cfg.is_empty():
		var g_cfg: Array = active_cfg.get("gift", [])
		if g_cfg.size() >= 3 and g_cfg[2] in ["mark", "echo", "slam", "focus"]:
			var base_off := -22.0 if g_cfg[2] == "mark" else -18.0
			pickups.gift.position.y = float(g_cfg[1]) + base_off + sin(time * 2.8) * 2.2

func step_decks(feet: Vector2,delta: float) -> void:
	for p in platforms:
		var dif: Vector2=feet-p.origin
		if p.timer<0 and absf(dif.y)<2 and dif.x>=-6 and dif.x<=p.w+6:
			p.timer=0.0
		if p.timer<0: continue
		p.timer+=delta
		var layer: TileMapLayer=p.art
		if p.timer>2.4:
			p.timer=-1.0
			layer.set_pattern(p.cell,p.stamp)
			layer.modulate=Color.WHITE
			layer.show()
		elif p.timer>0.6 and layer.visible:
			layer.clear()
			layer.hide()
		elif layer.visible:
			layer.modulate=Color(1.0,0.65+0.35*cos(p.timer*41),0.62)

static var _gpu_spark_tex: ImageTexture

static func _get_gpu_spark_tex() -> ImageTexture:
	if _gpu_spark_tex == null:
		var img := Image.create(2, 2, false, Image.FORMAT_RGBA8)
		img.fill(Color.WHITE)
		_gpu_spark_tex = ImageTexture.create_from_image(img)
	return _gpu_spark_tex

func _spawn_abyss_mist_and_embers(x_left: float, x_right: float, bed_y: float) -> void:
	var span_w := maxf(24.0, x_right - x_left)
	var mist := ColorRect.new()
	mist.position = Vector2(x_left, bed_y - 16.0).round()
	mist.size = Vector2(span_w, 46.0).round()
	mist.z_index = -3
	mist.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var sm := ShaderMaterial.new()
	sm.shader = ABYSS_SHADER
	sm.set_shader_parameter("surface_size", mist.size)
	if chapter == 1:
		sm.set_shader_parameter("col_core", Color(0.16, 0.24, 0.42, 0.86))
		sm.set_shader_parameter("col_glow", Color(0.32, 0.68, 0.82, 0.92))
		sm.set_shader_parameter("col_crest", Color(0.72, 0.96, 0.94, 1.0))
	else:
		sm.set_shader_parameter("col_core", Color(0.48, 0.10, 0.20, 0.88))
		sm.set_shader_parameter("col_glow", Color(0.92, 0.28, 0.38, 0.95))
		sm.set_shader_parameter("col_crest", Color(1.0, 0.78, 0.48, 1.0))
	mist.material = sm
	add_child(mist)

	if DisplayServer.get_name() == "headless":
		return
	var base_amt := clampi(int(span_w / 18.0), 10, 36)
	var gpu := GPUParticles2D.new()
	gpu.texture = _get_gpu_spark_tex()
	gpu.material = art
	gpu.position = Vector2((x_left + x_right) * 0.5, bed_y - 4.0)
	gpu.amount = base_amt
	gpu.lifetime = 2.4
	gpu.preprocess = 0.8
	gpu.visibility_rect = Rect2(-span_w * 0.5 - 32.0, -110.0, span_w + 64.0, 140.0)
	var mat := ParticleProcessMaterial.new()
	mat.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_BOX
	mat.emission_box_extents = Vector3(span_w * 0.46, 4.0, 1.0)
	mat.direction = Vector3(0.0, -1.0, 0.0)
	mat.spread = 22.0
	mat.initial_velocity_min = 16.0
	mat.initial_velocity_max = 34.0
	mat.gravity = Vector3(0.0, -8.0, 0.0)
	var grad := Gradient.new()
	var c_start := Color("7cece4") if chapter == 1 else Color("ff9e64")
	var c_mid := Color("4ea8de") if chapter == 1 else Color("ff3b56")
	grad.offsets = PackedFloat32Array([0.0, 0.2, 0.75, 1.0])
	grad.colors = PackedColorArray([Color(c_start, 0.0), Color(c_start, 0.92), Color(c_mid, 0.75), Color(c_mid, 0.0)])
	var gtex := GradientTexture1D.new()
	gtex.gradient = grad
	mat.color_ramp = gtex
	gpu.process_material = mat
	gpu.z_index = -2
	add_child(gpu)
	gpu_emitters.append([gpu, base_amt])

func _spawn_shrine_gpu_sparks(origin: Vector2) -> void:
	if DisplayServer.get_name() == "headless":
		return
	var base_amt := 14
	var gpu := GPUParticles2D.new()
	gpu.texture = _get_gpu_spark_tex()
	gpu.material = art
	gpu.position = origin
	gpu.amount = base_amt
	gpu.lifetime = 1.8
	gpu.preprocess = 0.6
	gpu.visibility_rect = Rect2(-44.0, -88.0, 88.0, 104.0)
	var mat := ParticleProcessMaterial.new()
	mat.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_BOX
	mat.emission_box_extents = Vector3(8.0, 3.0, 1.0)
	mat.direction = Vector3(0.0, -1.0, 0.0)
	mat.spread = 20.0
	mat.initial_velocity_min = 14.0
	mat.initial_velocity_max = 28.0
	mat.gravity = Vector3(0.0, -6.0, 0.0)
	var grad := Gradient.new()
	grad.offsets = PackedFloat32Array([0.0, 0.18, 0.72, 1.0])
	grad.colors = PackedColorArray([Color(0.48, 0.96, 0.92, 0.0), Color(0.55, 0.98, 0.94, 0.90), Color(1.0, 0.85, 0.55, 0.65), Color(1.0, 0.85, 0.55, 0.0)])
	var gtex := GradientTexture1D.new()
	gtex.gradient = grad
	mat.color_ramp = gtex
	gpu.process_material = mat
	gpu.z_index = -1
	add_child(gpu)
	gpu_emitters.append([gpu, base_amt])

func sync_particle_settings() -> void:
	var lvl := GameSettings.particles_level
	if is_instance_valid(weather_motes):
		if lvl <= 0:
			weather_motes.emitting = false
			weather_motes.visible = false
		else:
			weather_motes.visible = true
			var target_amt := weather_base_amount if lvl >= 2 else maxi(16, int(weather_base_amount / 2))
			if weather_motes.amount != target_amt:
				weather_motes.amount = target_amt
			weather_motes.emitting = true
	for pair in gpu_emitters:
		var g: GPUParticles2D = pair[0]
		var base_n: int = int(pair[1])
		if not is_instance_valid(g):
			continue
		if lvl <= 0:
			g.emitting = false
			g.visible = false
		else:
			g.visible = true
			var tgt := base_n if lvl >= 2 else maxi(6, int(base_n / 2))
			if g.amount != tgt:
				g.amount = tgt
			g.emitting = true
