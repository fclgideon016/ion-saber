class_name DataLoader
extends RefCounted
## Editor-Umbau (MR7): gemeinsamer Ordner-Loader für die Datenbanken.
## Lädt alle .tres aus einem res://-Ordner export-sicher (.remap-Suffix wird
## abgeschnitten), alphabetisch sortiert für deterministische Reihenfolge.

static func load_dir(dir_path: String) -> Array[Resource]:
	var out: Array[Resource] = []
	var dir := DirAccess.open(dir_path)
	if dir == null:
		push_error("DataLoader: Ordner nicht lesbar: %s" % dir_path)
		return out
	var names: Array[String] = []
	dir.list_dir_begin()
	var fname := dir.get_next()
	while fname != "":
		if not dir.current_is_dir() and (fname.ends_with(".tres") or fname.ends_with(".tres.remap")):
			names.append(fname.trim_suffix(".remap"))
		fname = dir.get_next()
	dir.list_dir_end()
	names.sort()
	for n in names:
		var res: Resource = load(dir_path + "/" + n)
		if res != null:
			out.append(res)
		else:
			push_error("DataLoader: Ressource nicht ladbar: %s/%s" % [dir_path, n])
	return out
