class_name ShopPanel
extends PanelContainer
## Kaufen und Verkaufen bei Händler Borin.

signal close_requested

var _player: Player
var _shown := ""
var _box: VBoxContainer


func _ready() -> void:
	visible = false
	set_anchors_and_offsets_preset(Control.PRESET_CENTER)
	grow_horizontal = Control.GROW_DIRECTION_BOTH
	grow_vertical = Control.GROW_DIRECTION_BOTH
	_box = VBoxContainer.new()
	_box.custom_minimum_size.x = 760
	add_child(_box)


func refresh(player: Player) -> void:
	if not visible:
		return
	var state := "%s|%d|%d|%s" % [player.get_instance_id(), player.gold, player.potions, player.bag]
	if state == _shown:
		return
	_player = player
	_shown = state
	for child in _box.get_children():
		_box.remove_child(child)
		child.queue_free()
	_line(_box, "Händler Borin · Dein Gold: %d" % player.gold, 22)
	_box.add_child(HSeparator.new())
	var columns := HBoxContainer.new()
	columns.add_theme_constant_override("separation", 24)
	_box.add_child(columns)

	var buy := _column(columns, "Kaufen")
	var full := player.potions >= Player.MAX_POTIONS
	_row(buy, "Heiltrank (%d/%d)" % [player.potions, Player.MAX_POTIONS], "%d Gold" % Quests.POTION_PRICE,
			full or player.gold < Quests.POTION_PRICE, func() -> void: _player.request_buy.rpc_id(1, "potion"), "")
	for id in Quests.STOCK:
		_row(buy, Items.get_name_of(id), "%d Gold" % Quests.price(id),
				player.gold < Quests.price(id) or player.bag.size() >= Items.BAG_SIZE,
				func() -> void: _player.request_buy.rpc_id(1, id), Items.describe(id))

	var sell := _column(columns, "Verkaufen (Rucksack)")
	if player.bag.is_empty():
		_line(sell, "Nichts zu verkaufen.", 14)
	for i in player.bag.size():
		var id := player.bag[i]
		_row(sell, Items.get_name_of(id), "+%d" % Quests.sell_price(id), false,
				func() -> void: _player.request_sell.rpc_id(1, i, id), Items.describe(id))

	var close := Button.new()
	close.text = "Schließen (Esc)"
	close.pressed.connect(close_requested.emit)
	_box.add_child(close)


func _column(parent: Node, title: String) -> VBoxContainer:
	var outer := VBoxContainer.new()
	outer.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	parent.add_child(outer)
	_line(outer, title, 17)
	var scroll := ScrollContainer.new()
	scroll.custom_minimum_size.y = 360
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	outer.add_child(scroll)
	var list := VBoxContainer.new()
	list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	scroll.add_child(list)
	return list


func _row(parent: Node, text: String, action: String, disabled: bool, on_press: Callable, tip: String) -> void:
	var row := HBoxContainer.new()
	row.tooltip_text = tip
	parent.add_child(row)
	var label := _line(row, text, 14)
	label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	label.tooltip_text = tip
	label.mouse_filter = Control.MOUSE_FILTER_PASS
	var button := Button.new()
	button.text = action
	button.custom_minimum_size.x = 90
	button.disabled = disabled
	button.pressed.connect(on_press)
	row.add_child(button)


func _line(parent: Node, text: String, size: int) -> Label:
	var label := Label.new()
	label.text = text
	label.add_theme_font_size_override("font_size", size)
	parent.add_child(label)
	return label
