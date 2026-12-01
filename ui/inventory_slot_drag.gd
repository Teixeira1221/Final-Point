extends TextureRect

@export var slot_key: String = "weapon"


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_STOP


func _get_drag_data(_at_position: Vector2) -> Variant:
	var idx := _slot_index()
	if idx < 0:
		return null
	var id: String = GameManager.slot_item_ids[idx]
	if id == "":
		return null
	var tex: Texture2D = ItemDatabase.icon_texture(id)
	var preview := TextureRect.new()
	preview.texture = tex
	preview.custom_minimum_size = Vector2(48, 48)
	preview.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	preview.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	set_drag_preview(preview)
	return {"from_slot": slot_key, "from_index": idx}


func _can_drop_data(_at_position: Vector2, data: Variant) -> bool:
	return data is Dictionary and data.has("from_index")


func _drop_data(_at_position: Vector2, data: Variant) -> void:
	if not data is Dictionary:
		return
	var from_i: int = int(data.get("from_index", -1))
	var to_i := _slot_index()
	if from_i < 0 or to_i < 0 or from_i == to_i:
		return
	GameManager.swap_slots(from_i, to_i)


func _slot_index() -> int:
	match slot_key:
		"mask":
			return GameManager.SLOT_MASK
		"consumable":
			return GameManager.SLOT_CONSUMABLE
		"potion":
			return GameManager.SLOT_POTION
		"weapon":
			return GameManager.SLOT_WEAPON
		_:
			return -1
