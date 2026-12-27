class_name TalentPanel
extends PanelContainer
## Fähigkeiten ansehen und Talentpunkte verteilen.

signal close_requested

var _player: Player
var _shown := ""
var _box: VBoxContainer


func _ready() -> void:
	visible = false
	set_anchors_and_offsets_preset(Control.PRESET_CENTER)
	grow_horizontal = Control.GROW_DIRECTION_BOTH
	grow_vertical = Control.GROW_DIRECTION_BOTH
	var back := StyleBoxFlat.new()
	back.bg_color = Color(0.17, 0.155, 0.14, 0.97)
	back.border_color = Color(0.8, 0.64, 0.3)
	back.set_border_width_all(3)
	back.set_content_margin_all(16)
	add_theme_stylebox_override("panel", back)
	_box = VBoxContainer.new()
	_box.custom_minimum_size.x = 620
	add_child(_box)


func refresh(player: Player) -> void:
	if not visible:
		return
	_player = player
	var state := "%s|%d|%s" % [player.get_instance_id(), player.level, player.talents]
	if state == _shown:
		return
	_shown = state
	for child in _box.get_children():
		_box.remove_child(child)
		child.queue_free()
	var data: Dictionary = Skills.CLASSES[player.klass]
	_line(_box, "%s · Stufe %d" % [data.name, player.level], 24)
	_line(_box, data.info, 14)
	_box.add_child(HSeparator.new())
	for i in data.skills.size():
		var skill: Dictionary = data.skills[i]
		var open: bool = player.level >= skill.level
		var line := _line(_box, "[%d] %s: %s (%d Mana, %s Sek.)%s" % [i + 1, skill.name, skill.text, skill.mana,
				str(skill.cooldown), "" if open else "  ab Stufe %d" % skill.level], 14)
		line.modulate.a = 1.0 if open else 0.45
	_box.add_child(HSeparator.new())
	var points := player.free_points()
	_line(_box, "Talentpunkte frei: %d" % points, 18)
	for i in data.talents.size():
		var talent: Dictionary = data.talents[i]
		var row := HBoxContainer.new()
		_box.add_child(row)
		var rank := player.talents[i]
		_line(row, "%s %d/%d · %s je Punkt" % [talent.name, rank, Skills.MAX_RANK, talent.text], 15) \
				.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		var plus := _button(row, " + ", func() -> void: _player.request_talent.rpc_id(1, i))
		plus.disabled = points <= 0 or rank >= Skills.MAX_RANK
	var buttons := HBoxContainer.new()
	_box.add_child(buttons)
	_button(buttons, "Punkte neu verteilen", func() -> void: _player.request_talent_reset.rpc_id(1))
	_button(buttons, "Schließen (K)", close_requested.emit)


func _line(parent: Node, text: String, size: int) -> Label:
	var label := Label.new()
	label.text = text
	label.add_theme_font_size_override("font_size", size)
	parent.add_child(label)
	return label


func _button(parent: Node, text: String, action: Callable) -> Button:
	var button := Button.new()
	button.text = text
	button.pressed.connect(action)
	parent.add_child(button)
	return button
