extends Node2D
## Bản Demo 75%: Tiệm Rèn / Cửa hàng & Linh Thạch được tách bỏ (giữ interface an toàn không lỗi).

const ITEMS: Array = []

static func ensure_defaults(_g) -> void:
	pass

static func bonuses(_g) -> void:
	pass

static func shards(_g) -> int:
	return 0

static func potions(_g) -> int:
	return 0

static func incense(_g) -> int:
	return 0

static func aegis(_g) -> int:
	return 0

static func item_count(_g, _item_id: String) -> int:
	return 0

static func item_cost(_g, _item: Dictionary) -> int:
	return 0

static func add_shards(_g, _amount: int) -> void:
	pass

static func buy_item(_g, _idx: int) -> String:
	return "Cửa hàng không có trong bản Demo 75%"

static func use_quick_potion(_g) -> bool:
	return false

static func try_consume_aegis(_g) -> bool:
	return false

static func try_auto_incense(_g, _need_qi: int) -> bool:
	return false

func build(_world) -> void:
	pass

func tick(_dt: float) -> void:
	pass
