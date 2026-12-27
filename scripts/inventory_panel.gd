class_name InventoryPanel
extends Control
## Ausrüstungsfenster nach dem Vorbild von "Die 4te Offenbarung": Steinplatte, Werte links,
## Figur mit Plätzen in der Mitte, Rucksack rechts, alles per Ziehen mit der Maus.

signal close_requested

const SIZE := Vector2(720, 544)
const GOLD := Color(0.8, 0.64, 0.3)
const GOLD_DARK := Color(0.42, 0.32, 0.14)
const TEXT := Color(0.95, 0.9, 0.75)
const COLUMNS := 4
const CELL := 52.0

## Lage der Ausrüstungsplätze, rund sind Schmuck und Kleinteile.
const SLOT_RECTS := {
	"helmet": Rect2(273, 62, 84, 84), "cape": Rect2(158, 152, 76, 100), "armor": Rect2(396, 152, 76, 100),
	"weapon": Rect2(158, 262, 76, 110), "shield": Rect2(396, 262, 76, 110), "legs": Rect2(396, 382, 76, 104),
	"boots": Rect2(318, 414, 68, 68), "gloves": Rect2(154, 386, 48, 48), "amulet": Rect2(208, 386, 48, 48),
	"bracers": Rect2(262, 386, 48, 48), "belt": Rect2(154, 440, 48, 48), "ring": Rect2(208, 440, 48, 48),
	"ring2": Rect2(262, 440, 48, 48),
}
const ROUND: Array[String] = ["gloves", "amulet", "bracers", "belt", "ring", "ring2"]
const DOLL_RECT := Rect2(249, 160, 132, 200)

var _icons: ItemIcons
var _player: Player
var _shown := ""
var _serif: SystemFont
var _stone: ImageTexture
var _stats := {}
var _defense: Label
var _bag_title: Label
var _name_box: Label
var _details: Label


func _ready() -> void:
	visible = false
	set_anchors_preset(Control.PRESET_CENTER)
	offset_left = -SIZE.x / 2.0
	offset_right = SIZE.x / 2.0
	offset_top = -SIZE.y / 2.0
	offset_bottom = SIZE.y / 2.0
	_serif = SystemFont.new()
	_serif.font_names = PackedStringArray(["Palatino Linotype", "Book Antiqua", "Georgia", "Times New Roman"])
	_stone = _make_stone()
	_icons = ItemIcons.new()
	add_child(_icons)

	_text("Ausrüstung", Rect2(200, 8, 320, 44), 32)
	var close := _plate("X", Rect2(668, 12, 38, 36), Color(0.55, 0.12, 0.1))
	close.pressed.connect(close_requested.emit)

	var y := 108.0
	for key: String in ["Schaden", "Leben", "Mana", "Stufe"]:
		_stats[key] = _text("", Rect2(80, y - 22, 68, 28), 20, HORIZONTAL_ALIGNMENT_LEFT)
		_text(key, Rect2(80, y + 2, 68, 18), 12, HORIZONTAL_ALIGNMENT_LEFT).modulate.a = 0.7
		y += 80.0
	_defense = _text("", Rect2(214, 82, 56, 28), 20, HORIZONTAL_ALIGNMENT_LEFT)
	_text("Schutz", Rect2(214, 106, 56, 18), 12, HORIZONTAL_ALIGNMENT_LEFT).modulate.a = 0.7

	_bag_title = _text("", Rect2(496, 62, 208, 24), 17)
	var junk := _plate("Vernichten", Rect2(494, 94, 102, 34), GOLD_DARK)
	junk.tooltip_text = "Gegenstand hierher ziehen: er ist dann weg"
	junk.set_drag_forwarding(Callable(), _can_remove, _remove.bind(false))
	var drop := _plate("Fallen lassen", Rect2(604, 94, 102, 34), GOLD_DARK)
	drop.tooltip_text = "Gegenstand hierher ziehen: er liegt dann am Boden"
	drop.set_drag_forwarding(Callable(), _can_remove, _remove.bind(true))
	_name_box = _text("", Rect2(496, 138, 208, 40), 15)
	_name_box.clip_text = true
	_details = _text("", Rect2(24, 500, 672, 28), 14)
	_details.clip_text = true


## Zeichnet und verdrahtet die Felder nur neu, wenn sich etwas geändert hat.
func refresh(player: Player) -> void:
	if not visible:
		return
	_player = player
	var state := "%s|%s|%s|%d" % [player.get_instance_id(), ",".join(player.gear), ",".join(player.bag), player.level]
	state += str(player.talents)
	if state == _shown:
		return
	_shown = state
	_stats["Schaden"].text = str(roundi(player.damage()))
	_stats["Leben"].text = str(roundi(player.max_hp()))
	_stats["Mana"].text = str(roundi(player.max_mana()))
	_stats["Stufe"].text = str(player.level)
	_defense.text = "%d%%" % mini(60, int(player.bonus("defense")))
	_bag_title.text = "Rucksack %d/%d" % [player.bag.size(), Items.BAG_SIZE]
	_name_box.text = ""
	_details.text = "Ziehen oder Doppelklick legt an, Rechtsklick zeigt die Werte."
	for child in get_children():
		if child.has_meta("field"):
			remove_child(child)
			child.queue_free()

	# Die Figur: Alles, was man auf sie zieht, wird angelegt.
	var doll := _field(DOLL_RECT)
	var picture := TextureRect.new()
	picture.texture = _icons.doll(player.gear, Player.COLORS[0 if player.peer_id == 1 else 1])
	picture.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	picture.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	picture.set_anchors_preset(Control.PRESET_FULL_RECT)
	picture.mouse_filter = Control.MOUSE_FILTER_IGNORE
	doll.add_child(picture)
	doll.set_drag_forwarding(Callable(), _can_equip, _equip)

	for i in Items.SLOTS.size():
		var slot := Items.SLOTS[i]
		var field := _field(SLOT_RECTS[slot])
		var id := player.gear[i]
		if id.is_empty():
			var hint := _label(field, Items.SLOT_NAMES[slot], 11 if slot in ROUND else 14)
			hint.modulate.a = 0.35
			hint.clip_text = true
		else:
			_fill(field, id, {"slot": i})
		field.set_drag_forwarding(_drag.bind({"slot": i}, id), _can_equip, _equip)

	for index in Items.BAG_SIZE:
		var field := _field(Rect2(496 + (index % COLUMNS) * CELL, 186 + (index / COLUMNS) * CELL, CELL - 2, CELL - 2))
		var id := player.bag[index] if index < player.bag.size() else ""
		if not id.is_empty():
			_fill(field, id, {"bag": index})
		field.set_drag_forwarding(_drag.bind({"bag": index}, id), _can_unequip, _unequip)


func _draw() -> void:
	draw_texture_rect(_stone, Rect2(Vector2.ZERO, SIZE), true)
	_frame(Rect2(Vector2.ZERO, SIZE), 4.0)
	_frame(Rect2(226, 8, 268, 44), 2.0, Color(0, 0, 0, 0.45))
	_frame(Rect2(10, 54, 132, 322), 1.0, Color(0, 0, 0, 0.3))
	for i in 4:
		var middle := Vector2(46, 108 + i * 80)
		draw_circle(middle, 27.0, GOLD_DARK)
		draw_circle(middle, 21.0, [Color(0.6, 0.45, 0.25), Color(0.6, 0.16, 0.14), Color(0.18, 0.3, 0.65), Color(0.25, 0.45, 0.2)][i])
		draw_arc(middle, 27.0, 0, TAU, 32, GOLD, 2.0, true)
	var shield := PackedVector2Array([Vector2(160, 70), Vector2(206, 70), Vector2(204, 104), Vector2(183, 128), Vector2(162, 104)])
	draw_colored_polygon(shield, Color(0.55, 0.58, 0.64))
	shield.append(shield[0])
	draw_polyline(shield, GOLD, 3.0, true)
	_frame(DOLL_RECT.grow(8), 5.0, Color(0, 0, 0, 0.55))
	_frame(DOLL_RECT.grow(1), 1.0)
	for slot: String in SLOT_RECTS:
		var rect: Rect2 = SLOT_RECTS[slot]
		if slot in ROUND:
			draw_circle(rect.get_center(), rect.size.x / 2.0, Color(0, 0, 0, 0.55))
			draw_arc(rect.get_center(), rect.size.x / 2.0, 0, TAU, 32, GOLD, 2.0, true)
		else:
			_frame(rect, 2.0, Color(0, 0, 0, 0.55))
	_frame(Rect2(494, 138, 212, 40), 1.0, Color(0, 0, 0, 0.5))
	for index in Items.BAG_SIZE:
		var cell := Rect2(496 + (index % COLUMNS) * CELL, 186 + (index / COLUMNS) * CELL, CELL, CELL)
		draw_rect(cell, Color(0, 0, 0, 0.5))
		draw_rect(cell, GOLD_DARK, false, 1.0)
	_frame(Rect2(18, 498, 684, 32), 1.0, Color(0, 0, 0, 0.5))


func _frame(rect: Rect2, width: float, fill := Color.TRANSPARENT) -> void:
	if fill.a > 0.0:
		draw_rect(rect, fill)
	draw_rect(rect.grow(-width / 2.0), GOLD_DARK, false, width + 1.0)
	draw_rect(rect.grow(-width / 2.0), GOLD, false, maxf(1.0, width - 2.0))


func _fill(field: Control, id: String, source: Dictionary) -> void:
	var picture := TextureRect.new()
	picture.texture = _icons.icon(id)
	picture.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	picture.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	picture.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT, Control.PRESET_MODE_MINSIZE, 3)
	picture.mouse_filter = Control.MOUSE_FILTER_IGNORE
	field.add_child(picture)
	# Seltenheit als farbiger Strich unten.
	var mark := ColorRect.new()
	mark.color = Items.RARITY_COLORS[Items.rarity_of(id)]
	mark.position = Vector2(field.size.x * 0.3, field.size.y - 6.0)
	mark.size = Vector2(field.size.x * 0.4, 3)
	mark.mouse_filter = Control.MOUSE_FILTER_IGNORE
	field.add_child(mark)
	field.mouse_entered.connect(_show_name.bind(id))
	field.mouse_exited.connect(func() -> void: _name_box.text = "")
	field.gui_input.connect(_on_field_input.bind(id, source))


func _show_name(id: String) -> void:
	_name_box.text = Items.get_name_of(id)
	_name_box.add_theme_color_override("font_color", Items.RARITY_COLORS[Items.rarity_of(id)])


func _on_field_input(event: InputEvent, id: String, source: Dictionary) -> void:
	if not (event is InputEventMouseButton and event.pressed):
		return
	if event.button_index == MOUSE_BUTTON_RIGHT:
		_details.text = "%s · %s · %s · %s" % [Items.get_name_of(id), Items.SLOT_NAMES[Items.slot_of(id)],
				Items.RARITY_NAMES[Items.rarity_of(id)], Items.describe(id)]
	elif event.button_index == MOUSE_BUTTON_LEFT and event.double_click:
		if source.has("bag"):
			_player.request_equip.rpc_id(1, source.bag)
		else:
			_player.request_unequip.rpc_id(1, source.slot)


func _drag(at: Vector2, source: Dictionary, id: String) -> Variant:
	if id.is_empty():
		return null
	var preview := Control.new()
	var picture := TextureRect.new()
	picture.texture = _icons.icon(id)
	picture.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	picture.size = Vector2(64, 64)
	picture.position = Vector2(-32, -32)
	preview.add_child(picture)
	set_drag_preview(preview)
	return source.duplicate()


func _can_equip(_at: Vector2, data: Variant) -> bool:
	return data is Dictionary and data.has("bag")


func _equip(_at: Vector2, data: Variant) -> void:
	_player.request_equip.rpc_id(1, data.bag)


func _can_unequip(_at: Vector2, data: Variant) -> bool:
	return data is Dictionary and data.has("slot") and Items.SLOTS[data.slot] not in Items.FIXED_SLOTS


func _unequip(_at: Vector2, data: Variant) -> void:
	_player.request_unequip.rpc_id(1, data.slot)


func _can_remove(at: Vector2, data: Variant) -> bool:
	return _can_equip(at, data) or _can_unequip(at, data)


func _remove(_at: Vector2, data: Variant, to_ground: bool) -> void:
	var index: int = data.get("bag", -1)
	if index < 0:
		# Angelegtes wandert zuerst in den Rucksack und landet dort ganz hinten.
		if _player.bag.size() >= Items.BAG_SIZE:
			return
		index = _player.bag.size()
		_player.request_unequip.rpc_id(1, data.slot)
	if to_ground:
		_player.request_drop.rpc_id(1, index)
	else:
		_player.request_discard.rpc_id(1, index)


func _field(rect: Rect2) -> Control:
	var field := Control.new()
	field.position = rect.position
	field.size = rect.size
	field.set_meta("field", true)
	add_child(field)
	return field


func _label(parent: Control, text: String, font_size: int) -> Label:
	var label := Label.new()
	label.text = text
	label.set_anchors_preset(Control.PRESET_FULL_RECT)
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	label.add_theme_font_override("font", _serif)
	label.add_theme_font_size_override("font_size", font_size)
	label.add_theme_color_override("font_color", TEXT)
	parent.add_child(label)
	return label


func _text(text: String, rect: Rect2, font_size: int, align := HORIZONTAL_ALIGNMENT_CENTER) -> Label:
	var label := Label.new()
	label.text = text
	label.position = rect.position
	label.size = rect.size
	label.horizontal_alignment = align
	label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	label.add_theme_font_override("font", _serif)
	label.add_theme_font_size_override("font_size", font_size)
	label.add_theme_color_override("font_color", TEXT)
	label.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.8))
	label.add_theme_constant_override("outline_size", 4)
	add_child(label)
	return label


func _plate(text: String, rect: Rect2, color: Color) -> Button:
	var button := Button.new()
	button.text = text
	button.position = rect.position
	button.size = rect.size
	button.add_theme_font_override("font", _serif)
	button.add_theme_font_size_override("font_size", 15)
	button.add_theme_color_override("font_color", TEXT)
	for state: String in ["normal", "hover", "pressed"]:
		var style := StyleBoxFlat.new()
		style.bg_color = color.lightened(0.15) if state == "hover" else color
		style.border_color = GOLD
		style.set_border_width_all(2)
		button.add_theme_stylebox_override(state, style)
	button.add_theme_stylebox_override("focus", StyleBoxEmpty.new())
	add_child(button)
	return button


## Eigene Steinstruktur aus Rauschen.
func _make_stone() -> ImageTexture:
	var noise := FastNoiseLite.new()
	noise.seed = 23
	noise.frequency = 0.04
	noise.fractal_octaves = 5
	var image := Image.create(256, 256, false, Image.FORMAT_RGB8)
	for y in 256:
		for x in 256:
			var n := noise.get_noise_2d(x, y) * 0.22 + randf_range(-0.025, 0.025)
			image.set_pixel(x, y, Color(0.25 + n, 0.23 + n, 0.21 + n))
	return ImageTexture.create_from_image(image)
