class_name QuestLog
extends Control
## Aufgaben der Geschichte mit Häkchen, links unter den Lebensbalken.

const WIDTH := 270.0

var world: World
var _shown := ""


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE


func _process(_delta: float) -> void:
	var state := "%d|%d|%s" % [world.stage, world.shard_mask, world.side]
	if state != _shown:
		_shown = state
		queue_redraw()


func _entries() -> Array:
	var entries := _story()
	for i in Quests.SIDE.size():
		var quest: Dictionary = Quests.SIDE[i]
		var progress: int = world.side[i]
		if progress >= 0 and progress <= quest.goal:
			var line: String = "Zurück zu Tilda" if progress == quest.goal else "%s %d/%d" % [quest.task, progress, quest.goal]
			entries.append([quest.name, [[line, progress == quest.goal]]])
	return entries


func _story() -> Array:
	var stage := world.stage
	if stage == World.Stage.TALK:
		return [["Ein Ruf aus dem Norden", [["Sprich mit Mira am Lagerfeuer", false]]]]
	if stage == World.Stage.DONE:
		return [["Das Tal ist sicher", [["Spiele frei weiter", true]]]]
	var shards: Array = []
	var places := ["Splitter im Westwald", "Splitter auf dem Friedhof", "Splitter im Sumpf"]
	for i in 3:
		shards.append([places[i], world.shard_mask & (1 << i) != 0])
	return [["Die verlorenen Splitter", shards], ["Die Bedrohung erwacht", [
			["Öffne das Runentor", stage >= World.Stage.BOSS], ["Besiege den Runengolem", false]]]]


func _draw() -> void:
	var font := ThemeDB.fallback_font
	var entries := _entries()
	var height := 40.0
	for entry: Array in entries:
		height += 26.0 + entry[1].size() * 22.0
	draw_style_box(Style.box(), Rect2(0, 0, WIDTH, height))
	draw_string(font, Vector2(12, 23), "Quests", 0, -1, 17, Style.TEXT)
	draw_line(Vector2(8, 32), Vector2(WIDTH - 8, 32), Style.GOLD_DIM, 1.0)
	var y := 52.0
	for entry: Array in entries:
		draw_string(font, Vector2(12, y), entry[0], 0, -1, 15, Color(1, 0.82, 0.35))
		y += 22.0
		for line: Array in entry[1]:
			draw_rect(Rect2(22, y - 11, 11, 11), Style.GOLD, false, 1.5)
			if line[1]:
				draw_polyline(PackedVector2Array([Vector2(23, y - 6), Vector2(27, y - 2), Vector2(35, y - 13)]),
						Color(0.5, 0.95, 0.5), 2.5)
			draw_string(font, Vector2(42, y), line[0], 0, -1, 13, Color(Style.TEXT, 0.6 if line[1] else 1.0))
			y += 22.0
		y += 4.0
