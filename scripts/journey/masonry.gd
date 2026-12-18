extends Node2D
## Narrow stairs & solid terrain embankments share a smooth collision line for stable running in either direction.
var start:Vector2
var finish:Vector2
var ford:bool=false
var solid_fill:bool=false
var fill_bottom:float=360.0
var style:String="stone"

func _palette()->Array:
	# Calibrated directly to the 6-biome baked terrain.png blocks for seamless masonry integration.
	match style:
		"moss":
			return [Color("49423a"),Color("766858"),Color("b8a388"),Color("2c2724")]
		"wood":
			return [Color("3a2920"),Color("664734"),Color("a77c58"),Color("221612")]
		"cellar":
			return [Color("352f31"),Color("564c4d"),Color("8c7d78"),Color("201b1e")]
		"crypt":
			return [Color("2d3849"),Color("4c5e74"),Color("92a8be"),Color("1c2330")]
		"citadel":
			return [Color("3d2938"),Color("67485c"),Color("ac8799"),Color("251722")]
		_:
			return [Color("334052"),Color("55677c"),Color("9cb2c6"),Color("1f2735")]

func _draw():
	var steps:=maxi(1,roundi(absf(finish.x-start.x)/(12.0 if ford else 9.0)))
	var pal:=_palette()
	var base:Color=pal[0]
	var face:Color=pal[1]
	var edge:Color=pal[2]
	var mortar:Color=pal[3]
	if ford:
		# Tapered stepped embankment matching each room's exact biome stone, drawn flush (+2px) with terrace top.
		var moss_col:=Color("5d6e44") if style=="moss" else (Color("6e3242") if style=="citadel" else Color("496874"))
		for i in steps:
			var a:=start.lerp(finish,i/float(steps)).round()
			var b:=start.lerp(finish,(i+1.0)/steps).round()
			var x:=minf(a.x,b.x)
			var y:=roundf((a.y+b.y)*0.5)+2.0
			var w:=maxf(2.0,absf(b.x-a.x))
			var h:=maxf(6.0,minf(344.0-y,18.0))
			draw_rect(Rect2(x,y,w,h),base.darkened(0.10+0.05*(i%3)))
			draw_rect(Rect2(x,y,w,minf(4.0,h)),face.darkened(0.08*(i%3)))
			draw_line(Vector2(x,y),Vector2(x+w,y),edge.darkened(0.14),1.1)
			draw_line(Vector2(x,y+4.0),Vector2(x+w,y+4.0),mortar,1.0)
			if h>10.0:
				draw_line(Vector2(x,y+10.0),Vector2(x+w,y+10.0),mortar,1.0)
				draw_line(Vector2(x,y+4.0),Vector2(x,y+h),mortar,1.0)
			if i%2==0 and y<304:
				draw_line(Vector2(x+1,y+1),Vector2(x+w-1,y+1),moss_col,1.0)
		return
	var bot:float=minf(fill_bottom,maxf(start.y,finish.y)+2.0) if solid_fill else 0.0
	if solid_fill:
		var poly:=PackedVector2Array([start,finish,Vector2(finish.x,bot),Vector2(start.x,bot)])
		draw_colored_polygon(poly,base.darkened(0.14))
	for i in steps:
		var a:=start.lerp(finish,i/float(steps)).round()
		var b:=start.lerp(finish,(i+1.0)/steps).round()
		var x:=minf(a.x,b.x)
		var y:=roundf((a.y+b.y)/2.0)
		var w:=maxf(2.0,absf(b.x-a.x))
		var h:=maxf(4.0,bot-y) if solid_fill else 16.0
		# Main carved stone block below tread
		draw_rect(Rect2(x,y,w,h),base.darkened(0.06*(i%3)))
		# Sunlit stone top cap matching the baked masonry lip
		draw_rect(Rect2(x,y,w,minf(4.0,h)),face.darkened(0.05*(i%3)))
		draw_line(Vector2(x,y),Vector2(x+w,y),edge,1.2)
		# Crisp dark shadow seam under cap & vertical stone joint
		if h>4.5:
			draw_line(Vector2(x,y+4.0),Vector2(x+w,y+4.0),mortar,1.0)
		if solid_fill and h>10.0:
			# Subtle staggered ashlar courses matching adjacent baked terrain tiles
			var course_y:int=int(y)+11
			var row_idx:=0
			while course_y<int(bot)-2:
				draw_line(Vector2(x,course_y),Vector2(x+w,course_y),mortar,1.0)
				if (i+row_idx)%2==0:
					draw_line(Vector2(x+1,course_y+1),Vector2(x+w-1,course_y+1),face.darkened(0.22),1.0)
				course_y+=8
				row_idx+=1
			draw_line(Vector2(x,y+4.0),Vector2(x,bot),mortar.darkened(0.1),1.0)
		elif not solid_fill:
			draw_rect(Rect2(x-1,y-1,w+2,2),Color("192032"))
			draw_line(Vector2(x,y),Vector2(x+w-1,y),edge,1.3)
			draw_rect(Rect2(x+2,y+8,maxf(1.0,w-3),5),base.lightened(0.11))
	if not solid_fill:
		for off in [12,15]:
			draw_line(start+Vector2(0,off),finish+Vector2(0,off),edge.darkened(0.38) if off==12 else Color("171e34"),2)
