extends Node
## M11: Schreibt die Mechanik-Registry (systems/mechanics.gd) als
## docs/mechanics.json — EINE Quelle für die Docs (gen_data_doc.py liest
## dieses JSON, Fallback: .tres-Parsing).
##
## Aufruf (headless, aus dem Repo-Root) — als SZENE, nicht per --script:
## der --script-Modus registriert keine Autoloads, mechanics.gd braucht
## aber RunState (M11b-Logik):
##   GodotBinary --headless --path . res://tools/dump_mechanics.tscn


func _ready() -> void:
	var categories: Array = []
	for cat in Mechanics.CATEGORY_ORDER:
		categories.append({
			"id": str(cat),
			"label": Mechanics.category_label(cat),
		})
	var entries: Array = []
	for e in Mechanics.entries():
		var params: Dictionary = {}
		for k in e.get("params", {}):
			params[str(k)] = e["params"][k]
		entries.append({
			"kategorie": str(e.get("kategorie", "")),
			"id": str(e.get("id", "")),
			"name": str(e.get("name", "")),
			"text": str(e.get("text", "")),
			"params": params,
			"wirkort": str(e.get("wirkort", "")),
		})
	var dump := {
		"quelle": "systems/mechanics.gd (Mechanics.REGISTRY)",
		"generator": "tools/dump_mechanics.tscn",
		"hinweis": "Automatisch generiert — NICHT von Hand editieren. Registry in systems/mechanics.gd ändern und den Dump neu laufen lassen.",
		"kategorien": categories,
		"eintraege": entries,
	}
	var path := "res://docs/mechanics.json"
	var f := FileAccess.open(path, FileAccess.WRITE)
	if f == null:
		push_error("dump_mechanics: kann %s nicht schreiben" % path)
		get_tree().quit(1)
		return
	f.store_string(JSON.stringify(dump, "\t"))
	f.close()
	print("geschrieben: %s (%d Eintraege, %d Kategorien)" % [path, entries.size(), categories.size()])
	get_tree().quit(0)
