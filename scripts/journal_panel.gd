class_name JournalPanel
extends PanelContainer
## Questbuch mit allen Aufgaben, Stand und Belohnung.

signal close_requested

var world: World
var _shown := ""
var _box: VBoxContainer


func _ready() -> void:
	visible = false
	set_anchors_and_offsets_preset(Control.PRESET_CENTER)
	grow_horizontal = Control.GROW_DIRECTION_BOTH
	grow_vertical = Control.GROW_DIRECTION_BOTH
	_box = VBoxContainer.new()
	_box.custom_minimum_size.x = 620
	add_child(_box)


func refresh() -> void:
	if not visible:
		return
	var state := "%d|%d|%s" % [world.stage, world.shard_mask, world.side]
	if state == _shown:
		return
	_shown = state
	for child in _box.get_children():
		_box.remove_child(child)
		child.queue_free()
	_line("Questbuch", 22, Style.TEXT)
	_box.add_child(HSeparator.new())
	_line("Hauptgeschichte", 17, Color(1, 0.82, 0.35))
	_line(world.objective(), 14, Style.TEXT)
	_box.add_child(HSeparator.new())
	for i in Quests.SIDE.size():
		var quest: Dictionary = Quests.SIDE[i]
		var progress: int = world.side[i]
		var status := "Noch nicht angenommen. Sprich mit Wache Tilda."
		if progress > quest.goal:
			status = "Erledigt."
		elif progress == quest.goal:
			status = "Fertig! Hol dir die Belohnung bei Tilda."
		elif progress >= 0:
			status = "%s: %d/%d" % [quest.task, progress, quest.goal]
		_line(quest.name, 17, Color(1, 0.82, 0.35) if progress <= quest.goal else Color(0.6, 0.55, 0.45))
		if progress >= 0 and progress <= quest.goal:
			_line(quest.text, 13, Color(Style.TEXT, 0.75))
		_line(status, 14, Style.TEXT)
		_line("Belohnung: %d Gold, %d EXP%s" % [quest.gold, quest.xp, ", ein Gegenstand" if quest.item >= 0 else ""],
				13, Color(Style.TEXT, 0.6))
	var close := Button.new()
	close.text = "Schließen (J)"
	close.pressed.connect(close_requested.emit)
	_box.add_child(close)


func _line(text: String, size: int, color: Color) -> void:
	var label := Label.new()
	label.text = text
	label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	label.add_theme_font_size_override("font_size", size)
	label.add_theme_color_override("font_color", color)
	_box.add_child(label)
