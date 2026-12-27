class_name ActionBar
extends Control
## Die vier Fähigkeiten unten in der Mitte, mit Abklingzeit.

const CELL := Vector2(116, 54)
const GAP := 6.0

var player: Player


func _ready() -> void:
	set_anchors_preset(Control.PRESET_CENTER_BOTTOM)
	var width := CELL.x * 4 + GAP * 3
	offset_left = -width / 2.0
	offset_right = width / 2.0
	offset_top = -102.0
	offset_bottom = offset_top + CELL.y
	mouse_filter = Control.MOUSE_FILTER_IGNORE


func _process(_delta: float) -> void:
	queue_redraw()


func _draw() -> void:
	if player == null or not is_instance_valid(player):
		return
	var font := ThemeDB.fallback_font
	var skills: Array = Skills.CLASSES[player.klass].skills
	for i in skills.size():
		var skill: Dictionary = skills[i]
		var rect := Rect2(Vector2(i * (CELL.x + GAP), 0), CELL)
		var open: bool = player.level >= skill.level
		var ready: bool = open and player.mana >= skill.mana
		draw_rect(rect, Color(0.12, 0.11, 0.1, 0.85))
		var wait := player.cooldown_left(i)
		if wait > 0.0:
			var share: float = clampf(wait / skill.cooldown, 0.0, 1.0)
			draw_rect(Rect2(rect.position, Vector2(CELL.x * share, CELL.y)), Color(0, 0, 0, 0.6))
		draw_rect(rect, Color(0.8, 0.64, 0.3) if ready and wait <= 0.0 else Color(0.4, 0.36, 0.28), false, 2.0)
		var color := Color(0.95, 0.9, 0.75, 1.0 if ready else 0.45)
		draw_string(font, rect.position + Vector2(6, 16), str(i + 1), HORIZONTAL_ALIGNMENT_LEFT, -1, 13, color)
		draw_string(font, rect.position + Vector2(0, 33), skill.name, HORIZONTAL_ALIGNMENT_CENTER, CELL.x, 13, color)
		var below := "%d Mana" % skill.mana if open else "ab Stufe %d" % skill.level
		draw_string(font, rect.position + Vector2(0, 48), below, HORIZONTAL_ALIGNMENT_CENTER, CELL.x, 11, color)
