@tool
extends Marker2D
## Node điểm đánh dấu có thể kéo thả, nhân bản (Ctrl+D), xóa (Del) và chỉnh thông số trực tiếp
## trong Godot 2D Editor cho tất cả 11 phòng của Kiếm Sĩ Trở Về (Demo 75%).
## Tự động hiện nhãn màu trong Editor và hoàn toàn tàng hình khi chạy game!

@export_enum("enemy", "port", "checkpoint", "balcony", "gift", "note", "npc", "lantern")
var marker_kind: String = "enemy":
	set(value):
		marker_kind = value
		queue_redraw()

@export_enum("goblin", "spore", "eye", "bone", "shield", "wizard", "bat", "elite_goblin", "elite_shield", "blade_duelist", "stone_sentinel", "talisman_phantom", "bronze_warden", "minion", "spearman", "gunboy")
var species: String = "goblin":
	set(value):
		species = value
		queue_redraw()

@export var target_room: String = "":
	set(value):
		target_room = value
		queue_redraw()

@export_enum("none", "seal", "crack", "latch", "back", "bridge", "bell", "sky", "floor", "lift")
var lock_kind: String = "none":
	set(value):
		lock_kind = value
		queue_redraw()

@export_enum("none", "life", "focus", "echo", "slam", "mark", "end")
var gift_kind: String = "none":
	set(value):
		gift_kind = value
		queue_redraw()

@export var npc_id: String = "":
	set(value):
		npc_id = value
		queue_redraw()

@export_multiline var note_text: String = "":
	set(value):
		note_text = value
		queue_redraw()

func _ready() -> void:
	gizmo_extents = 14.0
	if Engine.is_editor_hint():
		z_index = 45
		queue_redraw()

func _draw() -> void:
	if not Engine.is_editor_hint():
		return
	var col := Color("ff5c72")
	var box := Rect2(-12.0, -32.0, 24.0, 32.0)
	var tag := ""
	match marker_kind:
		"enemy":
			col = Color("ff5c72")
			box = Rect2(-11.0, -30.0, 22.0, 30.0)
			tag = "QUÁI: " + species
		"port":
			col = Color("ffda70")
			box = Rect2(-18.0, -54.0, 36.0, 54.0)
			tag = "CỬA → " + target_room + ("" if (lock_kind.is_empty() or lock_kind == "none") else " [%s]" % lock_kind)
		"checkpoint":
			col = Color("68f2ea")
			box = Rect2(-13.0, -42.0, 26.0, 42.0)
			tag = "ĐÈN TRẤN HỒN"
		"balcony":
			col = Color("76e4ff")
			box = Rect2(-13.0, -42.0, 26.0, 42.0)
			tag = "ĐÈN BAN CÔNG"
		"gift":
			col = Color("56f2b4") if gift_kind != "end" else Color("ff9e58")
			box = Rect2(-14.0, -36.0, 28.0, 36.0)
			tag = "CỔNG KẾT DEMO" if gift_kind == "end" else ("VẬT PHẨM: " + gift_kind)
		"note":
			col = Color("ffe6a6")
			box = Rect2(-11.0, -22.0, 22.0, 22.0)
			tag = "GHI CHÉP"
		"npc":
			col = Color("ffb85c")
			box = Rect2(-13.0, -40.0, 26.0, 40.0)
			tag = "NPC: " + (npc_id if not npc_id.is_empty() else name)
		"lantern":
			col = Color("54f2f8")
			box = Rect2(-11.0, -52.0, 22.0, 24.0)
			tag = "ĐÈN POGO"

	# Khung hình chiếu vị trí + chân đế chạm mặt đất (y = 0)
	draw_rect(box, Color(col.r, col.g, col.b, 0.22), true)
	draw_rect(box, Color(col.r, col.g, col.b, 0.92), false, 1.5)
	draw_line(Vector2(-8.0, 0.0), Vector2(8.0, 0.0), col, 2.0)
	draw_circle(Vector2.ZERO, 3.0, col)

	# Nhãn chữ rõ nét phía trên khung trong Godot 2D Editor
	var f: Font = ThemeDB.fallback_font
	if f != null and not tag.is_empty():
		var fsz := 10
		var tsize: Vector2 = f.get_string_size(tag, HORIZONTAL_ALIGNMENT_LEFT, -1, fsz)
		var pill := Rect2(-tsize.x * 0.5 - 5.0, box.position.y - 16.0, tsize.x + 10.0, 14.0)
		draw_rect(pill, Color(0.05, 0.07, 0.12, 0.88), true)
		draw_rect(pill, Color(col.r, col.g, col.b, 0.85), false, 1.0)
		draw_string(f, Vector2(pill.position.x + 5.0, pill.position.y + 11.0), tag, HORIZONTAL_ALIGNMENT_LEFT, -1, fsz, col)
