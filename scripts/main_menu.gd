class_name MainMenu
extends CanvasLayer

signal solo_pressed
signal host_pressed
signal join_pressed(address: String)
signal cancel_pressed

var _name_edit: LineEdit
var _ip_edit: LineEdit
var _class_box: OptionButton
var _class_info: Label
var _status: Label
var _games: VBoxContainer
var _search_label: Label
var _buttons: Array[Button] = []
var _cancel: Button
var _reset: Button
var _found := {}


func _ready() -> void:
	layer = 10
	var back := TextureRect.new()
	back.texture = preload("res://assets/title.jpg")
	back.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	back.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	back.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(back)
	var panel := PanelContainer.new()
	panel.set_anchors_preset(Control.PRESET_BOTTOM_RIGHT)
	panel.offset_left = -384.0
	panel.offset_right = -16.0
	panel.offset_top = -16.0
	panel.offset_bottom = -16.0
	panel.grow_vertical = Control.GROW_DIRECTION_BEGIN
	add_child(panel)
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 5)
	panel.add_child(box)
	_label(box, "Ein Abenteuer für einen oder zwei · Version %s" % LanDiscovery.version(), 13)


	_name_edit = LineEdit.new()
	_name_edit.placeholder_text = "Dein Name"
	_name_edit.max_length = 16
	_name_edit.text = str(SaveGame.read("character").get("name", ""))
	box.add_child(_name_edit)

	_class_box = OptionButton.new()
	for id in Skills.ORDER:
		_class_box.add_item(Skills.CLASSES[id].name)
	box.add_child(_class_box)
	_class_info = _label(box, "", 12)
	_class_info.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_class_box.item_selected.connect(_show_class)
	_class_box.select(maxi(0, Skills.ORDER.find(str(SaveGame.read("character").get("klass", "warrior")))))
	_show_class(_class_box.selected)

	_button(box, "Alleine spielen", solo_pressed.emit)
	_button(box, "Koop-Partie öffnen", host_pressed.emit)
	box.add_child(HSeparator.new())

	_search_label = _label(box, "", 16)
	_games = VBoxContainer.new()
	box.add_child(_games)
	var row := HBoxContainer.new()
	box.add_child(row)
	_ip_edit = LineEdit.new()
	_ip_edit.placeholder_text = "IP des Hosts, z. B. 192.168.0.12"
	_ip_edit.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_ip_edit.text_submitted.connect(func(_t: String) -> void: _join_typed())
	row.add_child(_ip_edit)
	_button(row, "Beitreten", _join_typed)

	_status = _label(box, "", 16)
	_status.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_status.add_theme_color_override("font_color", Color(1, 0.7, 0.5))
	_cancel = _button(box, "Abbrechen", cancel_pressed.emit)
	var foot := HBoxContainer.new()
	box.add_child(foot)
	_reset = _button(foot, "Spielstand zurücksetzen", _on_reset)
	_reset.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_button(foot, "Beenden", func() -> void: get_tree().quit())
	show_menu("")


func player_name() -> String:
	var text := _name_edit.text.strip_edges()
	return text if not text.is_empty() else "Held"


func player_klass() -> String:
	return Skills.ORDER[_class_box.selected]


func _show_class(index: int) -> void:
	_class_info.text = Skills.CLASSES[Skills.ORDER[index]].info


func show_menu(message: String) -> void:
	visible = true
	_found.clear()
	for child in _games.get_children():
		child.queue_free()
	_search_label.text = "Suche Partien im LAN …"
	_reset.text = "Spielstand zurücksetzen"
	_cancel.visible = false
	for b in _buttons:
		b.disabled = false
	show_status(message)


func show_status(message: String) -> void:
	_status.text = message
	_status.visible = not message.is_empty()


func show_connecting(address: String) -> void:
	show_status("Verbinde mit %s …" % address)
	for b in _buttons:
		b.disabled = true
	_cancel.disabled = false
	_cancel.visible = true


func show_game(id: String, address: String, host_name: String, version: String) -> void:
	if _found.has(id):
		return
	_found[id] = address
	_search_label.text = "Gefundene Partien:"
	var button := Button.new()
	button.text = "%s beitreten (%s)" % [host_name, address]
	if version != LanDiscovery.version():
		button.text = "%s spielt Version %s, du hast %s" % [host_name, version, LanDiscovery.version()]
		button.disabled = true
	button.pressed.connect(join_pressed.emit.bind(address))
	_games.add_child(button)


func _join_typed() -> void:
	join_pressed.emit(_ip_edit.text.strip_edges())


func _on_reset() -> void:
	if _reset.text.begins_with("Wirklich"):
		SaveGame.reset()
		_reset.text = "Spielstand zurücksetzen"
		show_status("Charakter und Welt beginnen von vorn.")
	else:
		_reset.text = "Wirklich Charakter und Welt löschen?"


func _label(parent: Node, text: String, size: int) -> Label:
	var label := Label.new()
	label.text = text
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.add_theme_font_size_override("font_size", size)
	parent.add_child(label)
	return label


func _button(parent: Node, text: String, action: Callable) -> Button:
	var button := Button.new()
	button.text = text
	button.pressed.connect(action)
	parent.add_child(button)
	_buttons.append(button)
	return button
