extends RefCounted
## Packed animation strips and PixelFX sheets with Object Pooling (CSC13007 w07 / Part 4.4).
## Reuses one-shot AnimatedSprite2D VFX nodes per room holder to eliminate runtime GC/node churn.
const Art = preload("res://scripts/journey/catalog.gd")

static var cache: Dictionary = {}
static var _pools: Dictionary = {} # holder_id -> { fx_key -> Array[AnimatedSprite2D] }
static var pool_hits: int = 0
static var pool_misses: int = 0

static func frames(key: String) -> SpriteFrames:
	if cache.has(key):
		return cache[key]
	var d: Array = Art.FX[key]
	var size: Vector2 = d[0].get_size() / Vector2(d[1], d[2])
	var bank := SpriteFrames.new()
	bank.set_animation_loop("default", false)
	for i in d[3]:
		var cell := AtlasTexture.new()
		cell.atlas = d[0]
		cell.region = Rect2(Vector2(i % d[1], floorf(float(i) / d[1])) * size, size)
		cell.filter_clip = true
		bank.add_frame("default", cell)
	cache[key] = bank
	return bank

static func _ensure_holder_pool(holder: Node) -> Dictionary:
	var hid := holder.get_instance_id()
	if not _pools.has(hid):
		_pools[hid] = {}
		holder.tree_exited.connect(func() -> void: _pools.erase(hid), Object.CONNECT_ONE_SHOT)
	return _pools[hid]

static func _acquire(holder: Node, key: String) -> AnimatedSprite2D:
	var bucket_map := _ensure_holder_pool(holder)
	if bucket_map.has(key):
		var arr: Array = bucket_map[key]
		while not arr.is_empty():
			var node = arr.pop_back()
			if is_instance_valid(node) and not node.is_queued_for_deletion() and node.get_parent() == holder:
				pool_hits += 1
				return node
	pool_misses += 1
	var sprite := AnimatedSprite2D.new()
	sprite.name = "Effect_" + key
	sprite.sprite_frames = frames(key)
	sprite.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	holder.add_child(sprite)
	sprite.animation_finished.connect(func() -> void:
		if not is_instance_valid(sprite):
			return
		sprite.visible = false
		sprite.stop()
		if is_instance_valid(holder):
			var hmap := _ensure_holder_pool(holder)
			if not hmap.has(key):
				hmap[key] = []
			if not hmap[key].has(sprite):
				hmap[key].append(sprite)
	)
	return sprite

static func play(holder: Node, key: String, point: Vector2, duration: float, scale_factor: float = 1.0, depth: int = 6, loop: bool = false) -> AnimatedSprite2D:
	var d: Array = Art.FX[key]
	var size: Vector2 = d[0].get_size() / Vector2(d[1], d[2])
	var sprite: AnimatedSprite2D
	if loop:
		sprite = AnimatedSprite2D.new()
		sprite.name = "Effect_" + key
		sprite.sprite_frames = frames(key).duplicate()
		sprite.sprite_frames.set_animation_loop("default", true)
		sprite.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		holder.add_child(sprite)
	else:
		sprite = _acquire(holder, key)
	sprite.position = point
	sprite.offset = size * 0.5 - Vector2(d[4], d[5])
	sprite.scale = Vector2.ONE * scale_factor
	sprite.flip_h = false
	sprite.modulate = Color.WHITE
	sprite.z_index = depth
	sprite.speed_scale = d[3] / (duration * 5.0)
	sprite.frame = 0
	sprite.visible = true
	sprite.play("default")
	return sprite
