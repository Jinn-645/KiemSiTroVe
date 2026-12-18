extends Node2D
## The stairs zigzag up the forecourt. The lower corridor stays open to the crypt.
var actor:YiPlayer
var stage

func build(g):
	stage=g.stage
	actor=g.actor
	# The three promenades turn at discrete landings. Keep the interior arches passable below.
	for leg in [[470,245,557,205],[648,205,716,144],[815,144,868,88],
			[1029,88,1116,32],[1180,32,1236,-26],[1156,-88,1242,-26],
			[989,-143,1059,-88],[739,-193,813,-143],[589,-247,662,-193],
			[439,-310,485,-247],[426,-310,524,-366],
			[745,-366,853,-398],[953,-398,1052,-398]]:
		var upper:=Vector2(leg[0],leg[1])
		var lower:=Vector2(leg[2],leg[3])
		# Keep the pitch below the controller's slope limit.
		if absf(lower.y-upper.y)>(lower.x-upper.x)*0.73:
			upper.x-=15
			lower.x+=14
		stage.walkway(upper,lower)

	z_index=-7
	# Grounded Gothic Monastery courtyard cues: warm lanterns climb left->right to the roofs; cool soul-lanterns & sunken vault lead east to the crypt (NO rustic village wooden signs!).
	_lamp(344, 288)
	for base in [[565,205],[721,144],[878,88],[1070,-88],[704,-193],[545,-247],[727,-366]]:
		_lamp(base[0],base[1])
	stage.paint("arch",1312,-398,106,-9).modulate=Color("a8bfd6")
	# Mark the two switchbacks cleanly with carved Gothic stone bollards and warm lanterns.
	for corner in [Vector2(350,-310),Vector2(1380,-26)]:
		stage.solid(corner.x-7,corner.y-39,Vector2(14,39))
		var bol:Sprite2D=stage.paint("plinth",corner.x,corner.y,20,-4)
		bol.scale.y=38.0/bol.region_rect.size.y
		bol.modulate=Color("8c9eb4")
	_lamp(1348,-26)
	_lamp(392,-310)
	for point in [Vector2(405,-337),Vector2(1312,-441),Vector2(906,-410)]:
		stage.dressing.sparks(point,Vector2(55,17),Color("ffe9a4"),Vector2(9,-18),2.7,17,-3)

func _lamp(x:float,y:float):
	stage.paint("lamp",x,y,21,-8)
	stage.dressing.glow(x,y-24,38,Color("ffd57baf"),-6)

func hint()->String:
	var p:=actor.position
	if p.y>=271:
		if p.x<460:return "Nhảy lên bậc có đèn để đi đường mái   •   Đi dưới vòm tới Hầm mộ"
		return "Đi dưới vòm tới Hầm mộ   •   Cả hai đường đều tới Chính điện"
	if p.y<-338:return "Đi sang phải qua cầu đá tới Mái đền"
	if p.y<-310.5 or (p.x<412 and p.y<-302):return "Rẽ phải lên cầu đá   •   Có lửa nghỉ trước cửa mái"
	if p.y<-28 or (p.y<-20 and p.x>1260):return "Rẽ trái theo dãy đèn vàng lên hành lang trên"
	if p.x>1195 and p.y>100:return "Xuống sân để tới Hầm mộ   •   Đường mái ở tầng trên"
	return "Theo đèn vàng lên cầu thang bên phải"
