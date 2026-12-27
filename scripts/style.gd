class_name Style
## Farben und Rahmen der Oberfläche: dunkles Violett mit Goldrand.

const BACK := Color(0.09, 0.06, 0.13, 0.92)
const GOLD := Color(0.86, 0.66, 0.32)
const GOLD_DIM := Color(0.48, 0.36, 0.22)
const TEXT := Color(0.96, 0.93, 0.86)
const PURPLE := Color(0.62, 0.3, 0.95)


static func box(back := BACK, border := GOLD_DIM, margin := 8.0) -> StyleBoxFlat:
	var style := StyleBoxFlat.new()
	style.bg_color = back
	style.border_color = border
	style.set_border_width_all(2)
	style.set_corner_radius_all(6)
	style.set_content_margin_all(margin)
	return style


static func theme() -> Theme:
	var result := Theme.new()
	for type: String in ["Button", "OptionButton"]:
		result.set_stylebox("normal", type, box(Color(0.16, 0.1, 0.24, 0.95), GOLD_DIM, 6))
		result.set_stylebox("hover", type, box(Color(0.27, 0.15, 0.42, 0.98), GOLD, 6))
		result.set_stylebox("pressed", type, box(Color(0.36, 0.18, 0.55), GOLD, 6))
		result.set_stylebox("disabled", type, box(Color(0.12, 0.1, 0.14, 0.8), Color(0.3, 0.26, 0.24), 6))
		result.set_stylebox("focus", type, StyleBoxEmpty.new())
		result.set_color("font_color", type, TEXT)
		result.set_color("font_hover_color", type, Color(1, 0.88, 0.55))
	result.set_stylebox("normal", "LineEdit", box(Color(0.05, 0.03, 0.08, 0.95), GOLD_DIM, 6))
	result.set_stylebox("focus", "LineEdit", box(Color.TRANSPARENT, GOLD, 6))
	result.set_stylebox("panel", "PanelContainer", box(BACK, GOLD, 12))
	result.set_stylebox("panel", "PopupMenu", box(BACK, GOLD, 6))
	return result
