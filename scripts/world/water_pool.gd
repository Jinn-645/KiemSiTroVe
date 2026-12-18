class_name WaterPool
extends ColorRect
## Biome-Matched Dark Fantasy Pixel-Art Water Surface.

const WATER_SHADER := preload("res://shaders/taopunk_water.gdshader")
const PALETTES := {
	"village": [Color("141a20"), Color("222d33"), Color("394649"), Color("988e7c"), Color("cbb696")],
	"cellar":  [Color("121518"), Color("1d2326"), Color("2c3638"), Color("6c7672"), Color("96a29a")],
	"crypt":   [Color("0f1826"), Color("1a2a3e"), Color("294158"), Color("789cb4"), Color("a8cce0")],
	"citadel": [Color("190e18"), Color("2a1826"), Color("412438"), Color("8e5e74"), Color("bc889a")],
}

func setup(rect_pos: Vector2, rect_size: Vector2, biome: String = "village") -> void:
	position = rect_pos.round()
	size = rect_size.round()
	z_index = -3
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	var sm := ShaderMaterial.new()
	sm.shader = WATER_SHADER
	sm.set_shader_parameter("surface_size", size)
	var pal: Array = PALETTES.get(biome, PALETTES["village"])
	sm.set_shader_parameter("col_deep", pal[0])
	sm.set_shader_parameter("col_mid", pal[1])
	sm.set_shader_parameter("col_shallow", pal[2])
	sm.set_shader_parameter("col_foam", pal[3])
	sm.set_shader_parameter("col_sparkle", pal[4])
	material = sm
