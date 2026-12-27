class_name ActionBar
extends Control
## Fähigkeiten, Tränke und Erfahrung unten in der Mitte.

const SLOT := 60.0
const GAP := 6.0
const SIZE := Vector2(460, 108)
const COLORS := {
	"whirl": Color(0.85, 0.3, 0.2), "charge": Color(0.9, 0.55, 0.15), "guard": Color(0.3, 0.5, 0.85),
	"quake": Color(0.6, 0.4, 0.2), "fireball": Color(0.95, 0.4, 0.1), "frost": Color(0.25, 0.6, 0.95),
	"heal": Color(0.3, 0.75, 0.35), "meteor": Color(0.8, 0.2, 0.15), "triple": Color(0.35, 0.6, 0.25),
	"pierce": Color(0.6, 0.35, 0.85), "herbs": Color(0.25, 0.65, 0.45), "rain": Color(0.55, 0.5, 0.3),
}

var player: Player


func _ready() -> void:
	set_anchors_preset(Control.PRESET_CENTER_BOTTOM)
	offset_left = -SIZE.x / 2.0
	offset_right = SIZE.x / 2.0
	offset_top = -SIZE.y - 8.0
	offset_bottom = -8.0
	mouse_filter = Control.MOUSE_FILTER_PASS


func _process(_delta: float) -> void:
	queue_redraw()


func _draw() -> void:
	if player == null or not is_instance_valid(player):
		return
	var font := ThemeDB.fallback_font
	var skills: Array = Skills.CLASSES[player.klass].skills
	var left := (SIZE.x - (SLOT * 5 + GAP * 3 + 18.0)) / 2.0
	draw_style_box(Style.box(), Rect2(left - 10, 0, SLOT * 5 + GAP * 3 + 38, SLOT + 22))
	var hovered := ""
	for i in 4:
		var skill: Dictionary = skills[i]
		var rect := Rect2(left + i * (SLOT + GAP), 6, SLOT, SLOT)
		var open: bool = player.level >= skill.level
		var ready: bool = open and player.mana >= skill.mana
		var color: Color = COLORS[skill.id] if open else Color(0.25, 0.23, 0.27)
		draw_rect(rect, color.darkened(0.55))
		_icon(skill.id, rect.get_center(), color.lightened(0.35) if ready else color.darkened(0.1))
		var wait := player.cooldown_left(i)
		if wait > 0.0:
			var share: float = clampf(wait / skill.cooldown, 0.0, 1.0)
			draw_rect(Rect2(rect.position, Vector2(SLOT, SLOT * share)), Color(0, 0, 0, 0.65))
		draw_rect(rect, Style.GOLD if ready and wait <= 0.0 else Style.GOLD_DIM, false, 2.0)
		draw_string_outline(font, rect.position + Vector2(3, SLOT - 4), str(skill.mana), 0, -1, 11, 4, Color.BLACK)
		draw_string(font, rect.position + Vector2(3, SLOT - 4), str(skill.mana), 0, -1, 11, Color(0.6, 0.75, 1))
		draw_string(font, rect.position + Vector2(0, SLOT + 13), str(i + 1), HORIZONTAL_ALIGNMENT_CENTER, SLOT, 13, Style.TEXT)
		if rect.has_point(get_local_mouse_position()):
			hovered = "%s: %s" % [skill.name, skill.text] + ("" if open else " (ab Stufe %d)" % skill.level)
	var potion := Rect2(left + 4 * (SLOT + GAP) + 12, 6, SLOT, SLOT)
	draw_rect(potion, Color(0.18, 0.08, 0.1))
	draw_rect(potion, Style.GOLD_DIM, false, 2.0)
	var at := potion.get_center()
	draw_circle(at + Vector2(0, 6), 14, Color(0.85, 0.15, 0.2) if player.potions > 0 else Color(0.3, 0.2, 0.22))
	draw_rect(Rect2(at + Vector2(-5, -18), Vector2(10, 14)), Color(0.75, 0.78, 0.85))
	draw_rect(Rect2(at + Vector2(-7, -22), Vector2(14, 5)), Color(0.55, 0.35, 0.2))
	draw_string_outline(font, potion.position + Vector2(0, SLOT - 4), str(player.potions), HORIZONTAL_ALIGNMENT_RIGHT, SLOT - 4, 16, 4, Color.BLACK)
	draw_string(font, potion.position + Vector2(0, SLOT - 4), str(player.potions), HORIZONTAL_ALIGNMENT_RIGHT, SLOT - 4, 16, Color.WHITE)
	draw_string(font, potion.position + Vector2(0, SLOT + 13), "Q", HORIZONTAL_ALIGNMENT_CENTER, SLOT, 13, Style.TEXT)
	_experience(font)
	if not hovered.is_empty():
		var width := font.get_string_size(hovered, 0, -1, 14).x + 20.0
		var tip := Rect2((SIZE.x - width) / 2.0, -34, width, 28)
		draw_style_box(Style.box(), tip)
		draw_string(font, tip.position + Vector2(10, 19), hovered, 0, -1, 14, Style.TEXT)


func _experience(font: Font) -> void:
	var rect := Rect2(36, SIZE.y - 18, SIZE.x - 40, 16)
	draw_style_box(Style.box(), rect.grow(1))
	var share := clampf(float(player.xp) / player.xp_needed(), 0.0, 1.0)
	draw_rect(Rect2(rect.position + Vector2(2, 2), Vector2((rect.size.x - 4) * share, rect.size.y - 4)), Style.PURPLE)
	draw_string(font, rect.position + Vector2(0, 12), "EXP %d / %d" % [player.xp, player.xp_needed()],
			HORIZONTAL_ALIGNMENT_CENTER, rect.size.x, 12, Style.TEXT)
	var mid := Vector2(24, SIZE.y - 10)
	var diamond := PackedVector2Array([mid + Vector2(0, -20), mid + Vector2(20, 0), mid + Vector2(0, 20),
			mid + Vector2(-20, 0), mid + Vector2(0, -20)])
	draw_colored_polygon(diamond.slice(0, 4), Color(0.14, 0.09, 0.2))
	draw_polyline(diamond, Style.GOLD, 2.0)
	draw_string(font, mid + Vector2(-20, 5), str(player.level), HORIZONTAL_ALIGNMENT_CENTER, 40, 15, Color(1, 0.88, 0.55))


func _icon(id: String, c: Vector2, color: Color) -> void:
	match id:
		"whirl":
			for i in 3:
				draw_arc(c, 8.0 + i * 6.0, i * 2.1, i * 2.1 + 3.8, 20, color, 4.0)
		"charge":
			for x: float in [-10.0, 6.0]:
				draw_polyline(PackedVector2Array([c + Vector2(x, -14), c + Vector2(x + 12, 0), c + Vector2(x, 14)]), color, 5.0)
		"guard":
			draw_colored_polygon(PackedVector2Array([c + Vector2(-16, -18), c + Vector2(16, -18), c + Vector2(14, 4),
					c + Vector2(0, 19), c + Vector2(-14, 4)]), color)
			draw_line(c + Vector2(0, -15), c + Vector2(0, 14), color.darkened(0.5), 3.0)
		"quake":
			draw_polyline(PackedVector2Array([c + Vector2(-2, -20), c + Vector2(6, -8), c + Vector2(-6, 2),
					c + Vector2(4, 10), c + Vector2(-2, 20)]), color, 5.0)
			draw_line(c + Vector2(-20, 18), c + Vector2(20, 18), color, 3.0)
		"fireball", "meteor":
			var tail := Vector2(-14, -14) if id == "meteor" else Vector2(-16, 12)
			draw_colored_polygon(PackedVector2Array([c + tail, c + tail.orthogonal() * 0.1 + Vector2(10, -2),
					c + Vector2(2, 10)]), color.darkened(0.2))
			draw_circle(c + Vector2(5, 3), 11, color)
			draw_circle(c + Vector2(7, 1), 5, Color(1, 0.9, 0.5))
		"frost":
			for i in 6:
				var dir := Vector2.from_angle(i * PI / 3.0)
				draw_line(c, c + dir * 19.0, color, 3.0)
				draw_line(c + dir * 11.0, c + dir * 11.0 + dir.rotated(0.8) * 7.0, color, 2.0)
				draw_line(c + dir * 11.0, c + dir * 11.0 + dir.rotated(-0.8) * 7.0, color, 2.0)
		"heal", "herbs":
			draw_rect(Rect2(c + Vector2(-5, -17), Vector2(10, 34)), color)
			draw_rect(Rect2(c + Vector2(-17, -5), Vector2(34, 10)), color)
		"triple", "rain", "pierce":
			var angles: Array = [0.0] if id == "pierce" else ([-0.6, 0.0, 0.6] if id == "triple" else [PI, PI, PI])
			for i in angles.size():
				var dir: Vector2 = Vector2.UP.rotated(angles[i])
				var shift := Vector2((i - 1) * 13.0, (i % 2) * 6.0 - 3.0) if id == "rain" else Vector2.ZERO
				var tip := c + shift + dir * 18.0
				draw_line(c + shift - dir * 16.0, tip, color, 4.0 if id == "pierce" else 2.5)
				draw_colored_polygon(PackedVector2Array([tip + dir * 3.0, tip - dir * 8.0 + dir.orthogonal() * 6.0,
						tip - dir * 8.0 - dir.orthogonal() * 6.0]), color)
