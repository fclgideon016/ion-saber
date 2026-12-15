class_name ItemsDB
extends RefCounted
## Item-Datenbank (Spec §2.4): lädt die 10 Items aus res://data/items
## (Editor-Umbau MR7: Daten → .tres — Preise/Modifier im Inspektor editierbar).
## Preise sind FINAL in den .tres (Basispreis × PRICE_FACTOR 0,85 eingerechnet,
## Messreihe-1-Beschluss: Items global −15 % statt Einzelpreise anzupassen).

const ITEMS_DIR := "res://data/items"

static var _items: Array[ItemData] = []


static func get_all() -> Array[ItemData]:
	if _items.is_empty():
		_load()
	return _items


static func get_by_id(id: StringName) -> ItemData:
	for item in get_all():
		if item.id == id:
			return item
	push_error("ItemsDB: unbekannte Item-ID %s" % id)
	return null


static func _load() -> void:
	_items.clear()
	for res in DataLoader.load_dir(ITEMS_DIR):
		var item := res as ItemData
		if item != null:
			_items.append(item)
		else:
			push_error("ItemsDB: %s ist kein ItemData" % res.resource_path)
