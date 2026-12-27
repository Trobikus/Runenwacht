class_name Hud
extends CanvasLayer

const HINTS := {
	"revive": "[E] Aufhelfen",
	"talk": "[E] Mit Mira sprechen",
	"tilda": "[E] Mit Wache Tilda sprechen",
	"trade": "[E] Handeln",
	"gate": "[E] Runentor öffnen",
	"chest": "[E] Truhe öffnen",
}

var world: World
var _overlay: Control
var _portrait: TextureRect
var _portrait_frame: Panel
var _name: Label
var _points: Label
var _hp: ProgressBar
var _mana: ProgressBar
var _zone: Label
var _log: RichTextLabel
var _toast: Label
var _toast_time := 0.0
var _hint: Label
var _dialog: PanelContainer
var _dialog_text: Label
var _dialog_time := 0.0
var _menu: PanelContainer
var _inventory: InventoryPanel
var _talents: TalentPanel
var _shop: ShopPanel
var _journal: JournalPanel
var _actions: ActionBar
var _icons: ItemIcons


func setup(for_world: World) -> void:
	world = for_world
	_overlay = Control.new()
	_overlay.set_anchors_preset(Control.PRESET_FULL_RECT)
	_overlay.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_overlay.draw.connect(_draw_overlay)
	add_child(_overlay)
	_build_status()
	_build_map()
	_build_log()

	var quests := QuestLog.new()
	quests.world = world
	quests.position = Vector2(14, 122)
	add_child(quests)

	_toast = _anchored(Control.PRESET_CENTER_TOP, Vector2(-300, 70), 26)
	_toast.add_theme_color_override("font_color", Color(1, 0.88, 0.5))
	_hint = _anchored(Control.PRESET_CENTER_BOTTOM, Vector2(-300, -170), 22)

	_dialog = PanelContainer.new()
	_dialog.set_anchors_preset(Control.PRESET_CENTER_BOTTOM)
	_dialog.position = Vector2(-300, -232)
	_dialog.custom_minimum_size = Vector2(600, 90)
	_dialog.grow_vertical = Control.GROW_DIRECTION_BEGIN
	_dialog.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_dialog.visible = false
	add_child(_dialog)
	_dialog_text = _label(_dialog, 17)
	_dialog_text.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART

	_actions = ActionBar.new()
	add_child(_actions)
	_talents = TalentPanel.new()
	_talents.close_requested.connect(_set_talents.bind(false))
	add_child(_talents)
	_shop = ShopPanel.new()
	_shop.close_requested.connect(_show_panel.bind(null))
	add_child(_shop)
	_journal = JournalPanel.new()
	_journal.world = world
	_journal.close_requested.connect(_show_panel.bind(null))
	add_child(_journal)
	_inventory = InventoryPanel.new()
	_inventory.close_requested.connect(_set_inventory.bind(false))
	add_child(_inventory)
	_build_menu()


func _build_status() -> void:
	_portrait_frame = Panel.new()
	_portrait_frame.position = Vector2(14, 12)
	_portrait_frame.size = Vector2(92, 92)
	_portrait_frame.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var ring := Style.box(Color(0.16, 0.1, 0.24, 0.95), Style.GOLD)
	ring.set_corner_radius_all(46)
	ring.set_border_width_all(4)
	_portrait_frame.add_theme_stylebox_override("panel", ring)
	add_child(_portrait_frame)
	_portrait = TextureRect.new()
	_portrait.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_portrait.position = Vector2(8, 8)
	_portrait.size = Vector2(76, 76)
	_portrait.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_portrait_frame.add_child(_portrait)
	_icons = ItemIcons.new()
	add_child(_icons)
	_name = _label(self, 17)
	_name.position = Vector2(114, 12)
	_hp = _bar(Vector2(112, 40), Color(0.8, 0.14, 0.2))
	_mana = _bar(Vector2(112, 66), Color(0.14, 0.42, 0.9))
	_points = _label(self, 13)
	_points.position = Vector2(116, 90)
	_points.add_theme_color_override("font_color", Color(1, 0.85, 0.45))


func _build_map() -> void:
	var map := Minimap.new()
	map.world = world
	map.set_anchors_preset(Control.PRESET_TOP_RIGHT)
	map.offset_left = -158.0
	map.offset_right = -14.0
	map.offset_top = 10.0
	map.offset_bottom = 154.0
	add_child(map)
	var plate := PanelContainer.new()
	plate.set_anchors_preset(Control.PRESET_TOP_RIGHT)
	plate.offset_left = -368.0
	plate.offset_right = -166.0
	plate.offset_top = 24.0
	plate.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(plate)
	var lines := VBoxContainer.new()
	plate.add_child(lines)
	_label(lines, 18).text = "Runenwacht"
	_zone = _label(lines, 14)
	if not world.session_info.is_empty():
		var info := _label(lines, 11)
		info.text = world.session_info
		info.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		info.custom_minimum_size.x = 176

	var buttons := VBoxContainer.new()
	buttons.set_anchors_preset(Control.PRESET_TOP_RIGHT)
	buttons.offset_left = -164.0
	buttons.offset_right = -14.0
	buttons.offset_top = 170.0
	buttons.add_theme_constant_override("separation", 6)
	add_child(buttons)
	for entry: Array in [["Inventar [I]", func() -> void: _set_inventory(not _inventory.visible)],
			["Talente [K]", func() -> void: _set_talents(not _talents.visible)],
			["Quests [J]", func() -> void: _toggle_journal()], ["System [Esc]", _toggle_menu]]:
		var button := Button.new()
		button.text = entry[0]
		button.focus_mode = Control.FOCUS_NONE
		button.custom_minimum_size.y = 40
		button.pressed.connect(entry[1])
		buttons.add_child(button)


func _build_log() -> void:
	var panel := PanelContainer.new()
	panel.set_anchors_preset(Control.PRESET_BOTTOM_LEFT)
	panel.offset_left = 12.0
	panel.offset_right = 342.0
	panel.offset_top = -126.0
	panel.offset_bottom = -10.0
	panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(panel)
	_log = RichTextLabel.new()
	_log.scroll_following = true
	_log.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_log.add_theme_font_size_override("normal_font_size", 13)
	panel.add_child(_log)
	_write("Willkommen in Runenwacht!", Color(1, 0.82, 0.35))


func _write(text: String, color := Style.TEXT) -> void:
	_log.push_color(color)
	_log.add_text(text + "\n")
	_log.pop()


func _build_menu() -> void:
	_menu = PanelContainer.new()
	_menu.set_anchors_and_offsets_preset(Control.PRESET_CENTER)
	_menu.grow_horizontal = Control.GROW_DIRECTION_BOTH
	_menu.grow_vertical = Control.GROW_DIRECTION_BOTH
	_menu.visible = false
	add_child(_menu)
	var box := VBoxContainer.new()
	box.custom_minimum_size.x = 260
	_menu.add_child(box)
	var keys := _label(box, 14)
	keys.text = "WASD Laufen\nLinksklick Angriff\n1–4 Fähigkeiten\nLeertaste Rolle\nQ Trank · E Aktion\nI Inventar · K Talente · J Questbuch"
	box.add_child(HSeparator.new())
	var resume := Button.new()
	resume.text = "Weiterspielen"
	resume.pressed.connect(_toggle_menu)
	box.add_child(resume)
	var leave := Button.new()
	leave.text = "Speichern und zum Hauptmenü"
	leave.pressed.connect(func() -> void: world.leave_requested.emit())
	box.add_child(leave)


func blocks_input() -> bool:
	return _menu.visible or _inventory.visible or _talents.visible or _shop.visible or _journal.visible


func toast(text: String) -> void:
	_write(text)
	_toast.text = text
	_toast_time = 4.0


func dialog(speaker: String, text: String) -> void:
	_write("%s: %s" % [speaker, text], Color(0.8, 0.65, 1.0))
	_dialog_text.text = "%s: %s" % [speaker, text]
	_dialog.visible = true
	_dialog_time = 4.0 + text.length() * 0.045


func _unhandled_input(event: InputEvent) -> void:
	if world.local_player() == null:
		return
	if event.is_action_pressed("menu"):
		if _inventory.visible or _talents.visible or _shop.visible or _journal.visible:
			_show_panel(null)
		else:
			_toggle_menu()
	elif _menu.visible:
		return
	elif event.is_action_pressed("inventory"):
		_set_inventory(not _inventory.visible)
	elif event.is_action_pressed("talents"):
		_set_talents(not _talents.visible)
	elif event.is_action_pressed("journal"):
		_toggle_journal()


func open_shop() -> void:
	_show_panel(_shop)


func _toggle_menu() -> void:
	_menu.visible = not _menu.visible
	_update_pause()


func _set_talents(open: bool) -> void:
	_show_panel(_talents if open else null)


func _set_inventory(open: bool) -> void:
	_show_panel(_inventory if open else null)


func _toggle_journal() -> void:
	_show_panel(null if _journal.visible else _journal)


## Es ist immer höchstens ein Fenster offen.
func _show_panel(panel: Control) -> void:
	for other: Control in [_inventory, _talents, _shop, _journal]:
		other.visible = other == panel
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
	var player := world.local_player()
	if player != null:
		_name.text = "Lv. %d   %s   %d Gold" % [player.level, player.display_name, player.gold]
		_set_bar(_hp, player.hp, player.max_hp())
		_set_bar(_mana, player.mana, player.max_mana())
		var points := player.free_points()
		_points.text = "K: %d Talentpunkte frei" % points if points > 0 else ""
		var head := AtlasTexture.new()
		head.atlas = _icons.doll(player.gear, Player.COLORS[0 if player.peer_id == 1 else 1])
		head.region = Rect2(52, 58, 160, 160)
		_portrait.texture = head
		_zone.text = world.zone_name(player.position)
		_hint.text = "Du bist am Boden …" if player.downed else str(HINTS.get(world.interaction_for(player), ""))
		_hint.visible = not _dialog.visible
		_inventory.refresh(player)
		_talents.refresh(player)
		# Im Koop läuft die Welt weiter, wer weggeht oder fällt, handelt nicht mehr.
		if _shop.visible and (player.downed or player.position.distance_to(World.TRADER) > 3.5):
			_show_panel(null)
		_shop.refresh(player)
		_journal.refresh()
		_actions.player = player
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


func _bar(at: Vector2, color: Color) -> ProgressBar:
	var bar := ProgressBar.new()
	bar.show_percentage = false
	bar.position = at
	bar.size = Vector2(240, 21)
	bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var fill := Style.box(color, Color.TRANSPARENT, 0)
	bar.add_theme_stylebox_override("fill", fill)
	bar.add_theme_stylebox_override("background", Style.box(Color(0.07, 0.04, 0.1, 0.92), Style.GOLD_DIM, 0))
	add_child(bar)
	var text := _label(bar, 13)
	text.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	text.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	text.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	return bar


func _set_bar(bar: ProgressBar, value: float, maximum: float) -> void:
	bar.max_value = maximum
	bar.value = value
	(bar.get_child(0) as Label).text = "%d / %d" % [ceili(value), ceili(maximum)]
