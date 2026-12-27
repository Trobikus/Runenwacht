class_name Hud
extends CanvasLayer

const HINTS := {
	"revive": "[E] Aufhelfen",
	"talk": "[E] Mit Mira sprechen",
	"gate": "[E] Runentor öffnen",
	"chest": "[E] Truhe öffnen",
}

var world: World
var _overlay: Control
var _hp: ProgressBar
var _mana: ProgressBar
var _xp: ProgressBar
var _stats: Label
var _objective: Label
var _toast: Label
var _toast_time := 0.0
var _hint: Label
var _dialog: PanelContainer
var _dialog_text: Label
var _dialog_time := 0.0
var _menu: PanelContainer
var _inventory: InventoryPanel
var _talents: TalentPanel
var _actions: ActionBar


func setup(for_world: World) -> void:
	world = for_world
	_overlay = Control.new()
	_overlay.set_anchors_preset(Control.PRESET_FULL_RECT)
	_overlay.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_overlay.draw.connect(_draw_overlay)
	add_child(_overlay)

	var bars := VBoxContainer.new()
	bars.position = Vector2(20, 16)
	bars.custom_minimum_size.x = 260
	bars.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(bars)
	_stats = _label(bars, 18)
	_hp = _bar(bars, Color(0.8, 0.22, 0.22), 20)
	_mana = _bar(bars, Color(0.25, 0.45, 0.9), 14)
	_xp = _bar(bars, Color(0.85, 0.7, 0.25), 8)

	_objective = _anchored(Control.PRESET_CENTER_TOP, Vector2(-300, 16), 20)
	_toast = _anchored(Control.PRESET_CENTER_TOP, Vector2(-300, 90), 26)
	_toast.add_theme_color_override("font_color", Color(1, 0.88, 0.5))
	_hint = _anchored(Control.PRESET_CENTER_BOTTOM, Vector2(-300, -240), 22)
	var keys := _anchored(Control.PRESET_CENTER_BOTTOM, Vector2(-300, -34), 14)
	keys.text = "WASD Laufen · Linksklick Angriff · 1–4 Fähigkeiten · Leertaste Rolle · Q Trank · E Aktion · I Inventar · K Talente · Esc Menü"
	keys.modulate.a = 0.65
	var info := _anchored(Control.PRESET_TOP_RIGHT, Vector2(-620, 16), 14)
	info.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	info.text = world.session_info

	_dialog = PanelContainer.new()
	_dialog.set_anchors_preset(Control.PRESET_CENTER_BOTTOM)
	_dialog.position = Vector2(-320, -210)
	_dialog.custom_minimum_size = Vector2(640, 90)
	_dialog.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_dialog.visible = false
	add_child(_dialog)
	_dialog_text = _label(_dialog, 18)
	_dialog_text.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART

	_actions = ActionBar.new()
	add_child(_actions)
	_talents = TalentPanel.new()
	_talents.close_requested.connect(_set_talents.bind(false))
	add_child(_talents)
	_inventory = InventoryPanel.new()
	_inventory.close_requested.connect(_set_inventory.bind(false))
	add_child(_inventory)

	_menu = PanelContainer.new()
	_menu.set_anchors_and_offsets_preset(Control.PRESET_CENTER)
	_menu.grow_horizontal = Control.GROW_DIRECTION_BOTH
	_menu.grow_vertical = Control.GROW_DIRECTION_BOTH
	_menu.visible = false
	add_child(_menu)
	var box := VBoxContainer.new()
	box.custom_minimum_size.x = 260
	_menu.add_child(box)
	var resume := Button.new()
	resume.text = "Weiterspielen"
	resume.pressed.connect(_toggle_menu)
	box.add_child(resume)
	var leave := Button.new()
	leave.text = "Speichern und zum Hauptmenü"
	leave.pressed.connect(func() -> void: world.leave_requested.emit())
	box.add_child(leave)


func blocks_input() -> bool:
	return _menu.visible or _inventory.visible or _talents.visible


func toast(text: String) -> void:
	_toast.text = text
	_toast_time = 4.0


func dialog(speaker: String, text: String) -> void:
	_dialog_text.text = "%s: %s" % [speaker, text]
	_dialog.visible = true
	_dialog_time = 4.0 + text.length() * 0.045


func _unhandled_input(event: InputEvent) -> void:
	if world.local_player() == null:
		return
	if event.is_action_pressed("menu"):
		if _inventory.visible:
			_set_inventory(false)
		elif _talents.visible:
			_set_talents(false)
		else:
			_toggle_menu()
	elif event.is_action_pressed("inventory") and not _menu.visible:
		_set_inventory(not _inventory.visible)
	elif event.is_action_pressed("talents") and not _menu.visible:
		_set_talents(not _talents.visible)


func _toggle_menu() -> void:
	_menu.visible = not _menu.visible
	_update_pause()


func _set_talents(open: bool) -> void:
	_talents.visible = open
	if open:
		_inventory.visible = false
	_update_pause()


func _set_inventory(open: bool) -> void:
	_inventory.visible = open
	if open:
		_talents.visible = false
	_update_pause()


## Nur solo anhalten, im Koop läuft die Welt für den anderen weiter.
func _update_pause() -> void:
	get_tree().paused = blocks_input() and multiplayer.multiplayer_peer is OfflineMultiplayerPeer


func _process(delta: float) -> void:
	_toast_time -= delta
	_toast.modulate.a = clampf(_toast_time, 0.0, 1.0)
	_dialog_time -= delta
	if _dialog_time <= 0.0:
		_dialog.visible = false
	_objective.text = world.objective()
	var player := world.local_player()
	if player != null:
		_stats.text = "%s · Stufe %d · Tränke: %d" % [player.display_name, player.level, player.potions]
		_set_bar(_hp, player.hp, player.max_hp())
		_set_bar(_mana, player.mana, player.max_mana())
		_set_bar(_xp, player.xp, player.xp_needed())
		_hint.text = "Du bist am Boden …" if player.downed else str(HINTS.get(world.interaction_for(player), ""))
		_hint.visible = not _dialog.visible
		_inventory.refresh(player)
		_talents.refresh(player)
		_actions.player = player
		if player.free_points() > 0:
			_stats.text += " · K: %d Talentpunkte" % player.free_points()
	_overlay.queue_redraw()


func _draw_overlay() -> void:
	var font := ThemeDB.fallback_font
	for enemy: Enemy in get_tree().get_nodes_in_group("enemies"):
		var max_hp: float = enemy.stats().hp
		if enemy.hp < max_hp or enemy.type == "golem":
			var big := enemy.type == "golem"
			_draw_bar(enemy.position + Vector3.UP * (3.3 if big else 1.8), enemy.hp / max_hp,
					Color(0.85, 0.25, 0.2), 120.0 if big else 44.0)
	for player: Player in get_tree().get_nodes_in_group("players"):
		if player.is_local():
			continue
		var at := _draw_bar(player.position + Vector3.UP * 2.1, player.hp / player.max_hp(), Color(0.3, 0.8, 0.35), 54.0)
		_overlay.draw_string(font, at + Vector2(-60, -8), player.display_name, HORIZONTAL_ALIGNMENT_CENTER, 120, 15)
	var local := world.local_player()
	if local != null:
		_draw_pointer(local, world.objective_position(local.position), Color(0.5, 0.9, 1))
		for other: Player in get_tree().get_nodes_in_group("players"):
			if other != local:
				_draw_pointer(local, other.position, Color(1, 0.6, 0.5))


func _draw_bar(at: Vector3, ratio: float, color: Color, width: float) -> Vector2:
	var pos := world.camera.unproject_position(at)
	_overlay.draw_rect(Rect2(pos - Vector2(width / 2.0 + 1.0, 4), Vector2(width + 2.0, 8)), Color(0, 0, 0, 0.6))
	_overlay.draw_rect(Rect2(pos - Vector2(width / 2.0, 3), Vector2(width * clampf(ratio, 0.0, 1.0), 6)), color)
	return pos


## Pfeil am Bildrand, solange das Ziel außerhalb des Bildes liegt.
func _draw_pointer(local: Player, target: Vector3, color: Color) -> void:
	if not target.is_finite():
		return
	var rect := _overlay.get_rect().grow(-60.0)
	var to := world.camera.unproject_position(target)
	if rect.has_point(to):
		return
	var dir := (to - world.camera.unproject_position(local.position)).normalized()
	var half := rect.size / 2.0
	var reach := minf(half.x / maxf(absf(dir.x), 0.001), half.y / maxf(absf(dir.y), 0.001))
	var tip := rect.get_center() + dir * reach
	var side := dir.orthogonal() * 12.0
	_overlay.draw_colored_polygon(PackedVector2Array([tip, tip - dir * 26.0 + side, tip - dir * 26.0 - side]), color)


func _label(parent: Node, size: int) -> Label:
	var label := Label.new()
	label.add_theme_font_size_override("font_size", size)
	label.add_theme_constant_override("outline_size", 6)
	label.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.7))
	parent.add_child(label)
	return label


func _anchored(preset: Control.LayoutPreset, offset: Vector2, size: int) -> Label:
	var label := _label(self, size)
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.set_anchors_preset(preset)
	label.offset_left = offset.x
	label.offset_right = offset.x + 600.0
	label.offset_top = offset.y
	label.offset_bottom = offset.y + 30.0
	return label


func _bar(parent: Node, color: Color, height: float) -> ProgressBar:
	var bar := ProgressBar.new()
	bar.show_percentage = false
	bar.custom_minimum_size.y = height
	bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var fill := StyleBoxFlat.new()
	fill.bg_color = color
	fill.set_corner_radius_all(3)
	bar.add_theme_stylebox_override("fill", fill)
	parent.add_child(bar)
	return bar


func _set_bar(bar: ProgressBar, value: float, maximum: float) -> void:
	bar.max_value = maximum
	bar.value = value
