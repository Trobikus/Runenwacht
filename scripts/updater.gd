class_name Updater
extends CanvasLayer
## Holt beim Start das neueste GitHub-Release, ersetzt die eigene EXE und startet neu.

const API := "https://api.github.com/repos/Trobikus/Runenwacht/releases/latest"
const DOWNLOADS := "https://github.com/Trobikus/Runenwacht/releases/download/"
const ASSET := "Runenwacht.exe"
const HEADERS := ["User-Agent: Runenwacht", "Accept: application/vnd.github+json"]

var _api := API
var _exe := OS.get_executable_path()
var _request: HTTPRequest
var _label: Label
var _bar: ProgressBar
var _size := 0
var _sha := ""
var _loading := false


## Nur in der exportierten EXE, im Editor gibt es nichts zu ersetzen.
static func wanted() -> bool:
	return OS.has_feature("template") and not OS.get_cmdline_user_args().has("--updated")


static func is_newer(tag: String, current: String) -> bool:
	var a := tag.trim_prefix("v").split(".")
	var b := current.split(".")
	for i in maxi(a.size(), b.size()):
		var x := a[i].to_int() if i < a.size() else 0
		var y := b[i].to_int() if i < b.size() else 0
		if x != y:
			return x > y
	return false


func _ready() -> void:
	layer = 20
	visible = false
	# Zum Testen darf die Abfrage auf den eigenen Rechner umgelenkt werden, sonst nirgendwohin.
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--update-api=http://127.0.0.1:"):
			_api = arg.trim_prefix("--update-api=")
	_build_ui()
	_request = HTTPRequest.new()
	_request.timeout = 8.0
	add_child(_request)
	_request.request_completed.connect(_on_release)
	_request.request(_api, HEADERS)


## Ohne Internet oder ohne Release geht es einfach ganz normal weiter.
func _on_release(result: int, code: int, _headers: PackedStringArray, body: PackedByteArray) -> void:
	_request.request_completed.disconnect(_on_release)
	if result != HTTPRequest.RESULT_SUCCESS or code != 200:
		return
	var data: Variant = JSON.parse_string(body.get_string_from_utf8())
	if not data is Dictionary or not is_newer(str(data.get("tag_name", "")), LanDiscovery.version()):
		return
	var allowed := DOWNLOADS if _api == API else _api.get_base_dir() + "/"
	for asset: Variant in data.get("assets", []):
		if str(asset.get("name")) == ASSET and str(asset.get("browser_download_url")).begins_with(allowed):
			_size = int(asset.get("size", 0))
			_sha = str(asset.get("digest", "")).trim_prefix("sha256:")
			_download(str(asset.browser_download_url), str(data.tag_name))


func _download(url: String, tag: String) -> void:
	visible = true
	_label.text = "Neue Version %s wird geladen …" % tag.trim_prefix("v")
	_request.timeout = 0.0
	_request.download_file = _exe + ".new"
	_request.request_completed.connect(_on_downloaded)
	_loading = _request.request(url, HEADERS) == OK
	if not _loading:
		_fail("Der Download ließ sich nicht starten.")


func _process(_delta: float) -> void:
	if _loading and _size > 0:
		_bar.value = 100.0 * _request.get_downloaded_bytes() / _size


func _on_downloaded(result: int, code: int, _headers: PackedStringArray, _body: PackedByteArray) -> void:
	_loading = false
	if result != HTTPRequest.RESULT_SUCCESS or code != 200:
		_fail("Download fehlgeschlagen. Liegt das Spiel in einem Ordner, in den du schreiben darfst?")
		return
	if not _sha.is_empty() and FileAccess.get_sha256(_exe + ".new") != _sha:
		_fail("Die geladene Datei ist beschädigt.")
		return
	_install()


## Windows erlaubt, eine laufende EXE umzubenennen. Danach darf nichts mehr geladen werden.
func _install() -> void:
	var args := PackedStringArray(["--"])
	args.append_array(OS.get_cmdline_user_args())
	args.append("--updated")
	if DisplayServer.get_name() == "headless":
		args.insert(0, "--headless")
	if DirAccess.rename_absolute(_exe, _exe + ".old") != OK:
		_fail("Die alte Version ließ sich nicht ersetzen.")
		return
	if DirAccess.rename_absolute(_exe + ".new", _exe) != OK:
		DirAccess.rename_absolute(_exe + ".old", _exe)
		_fail("Die neue Version ließ sich nicht einsetzen.")
		return
	OS.create_process(_exe, args)
	get_tree().quit()


func _fail(message: String) -> void:
	_loading = false
	DirAccess.remove_absolute(_exe + ".new")
	_label.text = message + "\nDu kannst mit dieser Version weiterspielen."
	_bar.visible = false


func _skip() -> void:
	_request.cancel_request()
	_loading = false
	DirAccess.remove_absolute(_exe + ".new")
	visible = false


func _build_ui() -> void:
	var back := ColorRect.new()
	back.color = Color(0.05, 0.07, 0.09, 0.94)
	back.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(back)
	var center := CenterContainer.new()
	center.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(center)
	var box := VBoxContainer.new()
	box.custom_minimum_size.x = 420
	box.add_theme_constant_override("separation", 12)
	center.add_child(box)
	_label = Label.new()
	_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	box.add_child(_label)
	_bar = ProgressBar.new()
	box.add_child(_bar)
	var skip := Button.new()
	skip.text = "Überspringen"
	skip.pressed.connect(_skip)
	box.add_child(skip)
