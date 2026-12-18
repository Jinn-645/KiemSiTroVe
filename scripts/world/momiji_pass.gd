extends Node2D
## Momiji Pass. All positions are in gameplay pixels. Props use a bottom-centre pivot.
const Layout = preload("res://scripts/world/momiji_layout.gd")
const RELICS = preload("res://assets/environment/momiji/relics.png")
const VALLEY = preload("res://assets/environment/momiji/valley.png")
const KIT = preload("res://assets/environment/momiji/architecture.png")
const DETAIL = preload("res://assets/environment/momiji/accents.png")
const REGIONS := {
	"brace": Rect2(632, 519, 273, 476),
	"maple": Rect2(10, 14, 424, 388),
	"torii": Rect2(439, 35, 381, 365),
	"pine": Rect2(825, 14, 420, 388),
	"hall": Rect2(10, 433, 430, 392),
	"stone_lamp": Rect2(544, 447, 198, 376),
	"banner": Rect2(946, 430, 201, 393),
	"beam": Rect2(426, 1022, 402, 71),
	"grass": Rect2(867, 864, 360, 342),
	"branch": Rect2(8, 69, 510, 391),
	"roof": Rect2(527, 71, 548, 384),
	"lamp": Rect2(1208, 11, 195, 492),
	"fence": Rect2(14, 672, 482, 239),
	"rope": Rect2(539, 659, 466, 241),
	"rock": Rect2(1027, 586, 500, 341),
}
const EXTRAS := ["branch", "roof", "lamp", "fence", "rope", "rock"]
var sky: Sprite2D
var foothills := Node2D.new()
var canopy := Node2D.new()
var pendants: Array[Sprite2D] = []
var breeze := 0.0
var paint := CanvasItemMaterial.new()
var mist := ShaderMaterial.new()
var mist_for_beams := ShaderMaterial.new()

func _ready() -> void:
	paint.light_mode = CanvasItemMaterial.LIGHT_MODE_UNSHADED
	mist.shader = preload("res://shaders/momiji_mist.gdshader")
	mist_for_beams.shader = mist.shader
	mist_for_beams.set_shader_parameter("haze", 0.22)
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	sky = Sprite2D.new()
	sky.name = "DawnOverTheLake"
	sky.centered = false
	sky.texture = VALLEY
	sky.scale = Vector2(0.5, 0.5)
	sky.position = Vector2(0, -1)
	sky.z_index = -90
	sky.material = paint
	add_child(sky)
	foothills.name = "MistGrove"
	canopy.name = "Foreground"
	add_child(foothills)
	add_child(canopy)
	# The far grove spans 640 + 0.62 * camera travel. Keep the centre of each vista open.
	for tree in [[-12,318,200],[175,333,119],[259,333,79],[549,320,144],[625,312,117],
			[896,340,172],[1004,332,108],[1165,328,151],[1476,340,230],[1577,303,200]]:
		var s := _prop("pine",tree[0],tree[1],tree[2],-61,tree[0] % 2 == 0,foothills)
		s.material = mist
	for i in range(Layout.FLOOR.size() - 1):
		var a := Vector2(Layout.FLOOR[i][0],Layout.FLOOR[i][1])
		var b := Vector2(Layout.FLOOR[i+1][0],Layout.FLOOR[i+1][1])
		if b.x > a.x:
			_pave(a,b)
	for item in Layout.DECKS:
		_beam(item[0],item[1],item[2])
	_arrange_pass()
	_wind()

func _prop(id: String, x: float, y: float, width: float, depth: int = -20, mirror := false, holder: Node2D = self) -> Sprite2D:
	var bounds: Rect2 = REGIONS[id]
	var sprite := Sprite2D.new()
	sprite.name = id.capitalize()
	sprite.texture = RELICS if id == "brace" else (DETAIL if id in EXTRAS else KIT)
	sprite.region_enabled = true
	sprite.region_rect = bounds
	sprite.region_filter_clip_enabled = true
	sprite.scale = Vector2.ONE * (width / bounds.size.x)
	sprite.offset.y = -bounds.size.y * 0.5
	sprite.flip_h = mirror
	sprite.position = Vector2(x,y)
	sprite.z_index = depth
	sprite.material = paint
	holder.add_child(sprite)
	return sprite

# A continuous sloped silhouette and a vertical course of masonry share the same surface coordinates.
func _pave(a: Vector2,b: Vector2) -> void:
	var n := maxi(1,roundi((b.x-a.x) / 96.0))
	for i in n:
		var p := a.lerp(b,float(i) / n)
		var q := a.lerp(b,float(i+1) / n)
		var bottom := 372.0
		var face := Polygon2D.new()
		face.polygon = PackedVector2Array([p,q,Vector2(q.x,bottom),Vector2(p.x,bottom)])
		var brick := (i + int(a.x/32)) % 3 == 1
		var l := 1058.0 if brick else 47.0
		var r := 1444.0 if brick else 371.0
		var top := 563.0 if brick else 884.0
		var end := 950.0 if brick else 1195.0
		if (i + int(a.x)) % 2 == 1:
			var swap := l
			l = r
			r = swap
		face.uv = PackedVector2Array([Vector2(l,top),Vector2(r,top),
			Vector2(r,minf(end,top+(bottom-q.y)*3.65)),Vector2(l,minf(end,top+(bottom-p.y)*3.65))])
		face.texture = RELICS if brick else KIT
		face.z_index = -6
		face.material = paint
		face.vertex_colors = PackedColorArray([Color.WHITE,Color.WHITE,Color("565470"),Color("565470")])
		add_child(face)

func _beam(x:int,y:int,w:int) -> void:
	var count := ceili(w / 122.0)
	for i in count:
		var a := roundi(x + float(i*w)/count)
		var b := roundi(x + float((i+1)*w)/count)
		var s := _prop("beam",(a+b)*0.5,y,b-a+1,-4)
		s.scale.y = 16.0 / s.region_rect.size.y
		s.offset.y = s.region_rect.size.y * 0.5 - 2.0

func _rail(x: int, y: int, end: int) -> void:
	var n := maxi(1, roundi((end-x)/43.0))
	var step := float(end-x)/n
	for i in n:
		_prop("fence",x+step*(i+0.5),y+2,step+4,-12)

func _lantern(x: float, y: float, w: float) -> void:
	var s := _prop("lamp",x,y,w,-11)
	s.offset.y = s.region_rect.size.y * 0.5
	pendants.append(s)

func _arrange_pass() -> void:
	# Braces sit behind traversable planks and the actor, never in the collision plane.
	for stilt in [[249,208,286],[332,208,296],[390,247,296],[459,300,338],[540,264,344],[597,264,344],
			[782,226,286],[871,190,296],[945,190,296],[1022,158,296],[1152,158,296],
			[1218,230,296],[1366,220,296],[1443,220,296],[1522,276,342],[1678,276,342],[1757,220,296],[1835,220,296]]:
		var support := _prop("brace",stilt[0],stilt[2]+2,minf(42, (stilt[2]-stilt[1])*0.59),-22)
		support.scale.y = float(stilt[2]-stilt[1]+2)/support.region_rect.size.y
		support.self_modulate = Color("d1c4c6")
		support.material = mist_for_beams
	# First light. The checkpoint and player stand in the opening of the red gate.
	_prop("maple",-14,263,248,-34)
	_prop("torii",100,260,145,-21)
	_lantern(67,164,10)
	_lantern(133,164,10)
	_prop("rock",5,258,66,-15)
	_prop("stone_lamp",166,260,22,-10)
	_prop("grass",19,260,31,-8)
	_prop("grass",183,264,21,-8,true)
	_prop("grass",257,293,20,-8)
	_prop("grass",379,300,25,-9)
	_prop("banner",288,297,39,-28)
	_prop("stone_lamp",413,298,18,-10)
	_rail(416,296,514)
	_rail(514,258,620)
	_prop("pine",682,264,222,-35)
	_prop("rock",696,261,79,-25)
	_prop("stone_lamp",632,260,23,-10)
	_prop("grass",648,262,28,-8,true)
	# The sky stair: the third, highest beam carries a jade relic.
	_prop("grass",738,261,17,-8)
	_prop("grass",819,295,21,-8)
	_prop("stone_lamp",841,299,23,-11)
	_prop("banner",984,298,35,-23,true)
	_rail(984,296,1160)
	_prop("maple",1204,302,200,-36,true)
	_prop("rock",1220,300,106,-26)
	_prop("grass",1173,299,24,-8)
	_prop("grass",1254,299,26,-8,true)
	_prop("stone_lamp",1010,154,16,-10)
	_prop("stone_lamp",1164,154,16,-10)
	_prop("rope",1087,200,78,-13)
	# The mirror pool and the shrine beyond the arena.
	_prop("grass",1289,297,30,-21)
	_prop("grass",1313,299,22,-9)
	_prop("stone_lamp",1467,298,25,-11)
	_prop("grass",1445,299,26,-7)
	_rail(1496,270,1704)
	_prop("torii",1600,332,254,-40)
	_lantern(1544,169,14)
	_lantern(1656,169,14)
	_prop("stone_lamp",1733,298,25,-12)
	_prop("grass",1757,298,23,-7,true)
	_prop("pine",1884,303,149,-34,true)
	_prop("hall",1989,299,172,-29)
	_prop("rock",1885,302,74,-21,true)
	_prop("grass",1904,300,27,-10)
	_prop("grass",2050,299,30,-9,true)
	_prop("stone_lamp",1930,298,21,-10)
	_prop("stone_lamp",2046,298,21,-10)
	# A close framing plane is kept clear of the playable path.
	_prop("branch",34,98,203,8,false,canopy)
	_prop("branch",688,73,247,8,true,canopy)
	_prop("branch",839,52,189,8,false,canopy)
	_prop("branch",1422,71,211,8,true,canopy)
	_prop("branch",2257,130,258,8,true,canopy)
	for t in [[20,398,103],[145,404,89],[339,396,74],[748,394,89],[964,387,68],[1323,407,100],[1465,387,66],[2024,384,70],[2226,416,120]]:
		_prop("grass",t[0],t[1],t[2],31,t[0]%2==0,canopy).self_modulate = Color("43455b")

func _wind() -> void:
	var leaf := AtlasTexture.new()
	leaf.atlas = DETAIL
	leaf.region = Rect2(333,275,27,20)
	var drift := CPUParticles2D.new()
	drift.name = "MapleDrift"
	drift.texture = leaf
	drift.material = paint
	drift.z_index = 4
	drift.amount = 100
	drift.lifetime = 12.0
	drift.preprocess = 12.0
	drift.emission_shape = CPUParticles2D.EMISSION_SHAPE_RECTANGLE
	drift.emission_rect_extents = Vector2(1250,28)
	drift.position = Vector2(903,-20)
	drift.direction = Vector2(0.6,1.0)
	drift.spread = 22.0
	drift.initial_velocity_min = 20.0
	drift.initial_velocity_max = 33.0
	drift.angular_velocity_min = -135
	drift.angular_velocity_max = 120
	drift.scale_amount_min = 0.10
	drift.scale_amount_max = 0.22
	drift.gravity = Vector2(0,1.7)
	drift.color = Color(1,0.85,0.62,0.87)
	add_child(drift)

func _process(delta:float) -> void:
	var cam := get_viewport().get_camera_2d()
	if cam:
		var x := clampf(cam.get_screen_center_position().x - 320.0, 0.0, 1424.0)
		sky.position.x = roundf(x * 0.69)
		foothills.position.x = roundf(x * 0.38)
		canopy.position.x = roundf(-x * 0.12)
	breeze += delta
	for i in pendants.size():
		pendants[i].rotation = sin(breeze*1.7+i*0.45)*0.06 + 0.025
