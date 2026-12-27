class_name SaveGame
## Charakter liegt bei jedem Spieler selbst, der Weltfortschritt nur beim Host.

## Eigener Speicherordner pro Profil, damit zwei Fenster auf einem PC testbar sind.
static var profile := ""


static func read(kind: String) -> Dictionary:
	var path := _path(kind)
	if not FileAccess.file_exists(path):
		return {}
	var data: Variant = JSON.parse_string(FileAccess.get_file_as_string(path))
	return data if data is Dictionary else {}


static func write(kind: String, data: Dictionary) -> void:
	var file := FileAccess.open(_path(kind), FileAccess.WRITE)
	if file == null:
		push_warning("Speichern fehlgeschlagen: %s" % error_string(FileAccess.get_open_error()))
		return
	file.store_string(JSON.stringify(data))


static func reset() -> void:
	for kind: String in ["character", "world"]:
		if FileAccess.file_exists(_path(kind)):
			DirAccess.remove_absolute(_path(kind))


static func _path(kind: String) -> String:
	return "user://%s%s.json" % [kind, "" if profile.is_empty() else "_" + profile.validate_filename()]
