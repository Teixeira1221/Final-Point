extends RefCounted
class_name ItemDatabase

const SWORD := "sword"
const LEGACY_FIRE_CHAINS := "fire_chains"
const MAGIC_DRINK := "magic_drink"
const SKULL_ARMOR := "skull_armor"

static func display_name(item_id: String) -> String:
	match item_id:
		SWORD, LEGACY_FIRE_CHAINS:
			return "Espada"
		MAGIC_DRINK:
			return "Magic Drink"
		SKULL_ARMOR:
			return "Skull Armor"
		_:
			return item_id if item_id != "" else "—"


## Placeholder textures; swap paths when final art is ready.
static func icon_texture(item_id: String) -> Texture2D:
	match item_id:
		SWORD, LEGACY_FIRE_CHAINS:
			return load("res://0c30bad4db4419aae6c45b3c01031ac3.png") as Texture2D
		MAGIC_DRINK:
			return load("res://pau 2.png") as Texture2D
		SKULL_ARMOR:
			return load("res://pau 3.png") as Texture2D
		_:
			return null


static func is_weapon(item_id: String) -> bool:
	return item_id == SWORD or item_id == LEGACY_FIRE_CHAINS


static func is_armor(item_id: String) -> bool:
	return item_id == SKULL_ARMOR


static func is_potion(item_id: String) -> bool:
	return item_id == MAGIC_DRINK
