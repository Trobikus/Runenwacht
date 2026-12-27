class_name Minimap
extends Control
## Runde Übersichtskarte um die eigene Figur, gedreht wie die Kamera.

const RADIUS := 72.0
const REACH := 30.0

var world: World


func _ready() -> void:
	custom_minimum_size = Vector2.ONE * RADIUS * 2.0
	mouse_filter = Control.MOUSE_FILTER_IGNORE


func _process(_delta: float) -> void:
	queue_redraw()


func _draw() -> void:
	var player := world.local_player()
	if player == null:
		return
	var mid := Vector2.ONE * RADIUS
	draw_circle(mid, RADIUS, Color(0.13, 0.2, 0.17, 0.95))
	for path: Array in World.PATHS:
		var steps := 40
		for i in steps:
			_dot(player, (path[0] as Vector3).lerp(path[1], float(i) / steps), Color(0.55, 0.47, 0.6), 3.0)
	_dot(player, World.FIRE, Color(1, 0.6, 0.2), 5.0)
	_dot(player, World.MIRA, Color(1, 0.9, 0.3), 3.0)
	_dot(player, World.GATE, Style.PURPLE, 5.0)
	_dot(player, World.TRADER, Color(0.4, 0.75, 1.0), 3.0)
	_dot(player, World.TILDA, Color(1, 0.9, 0.3), 3.0)
	for i in World.SHARDS.size():
		if not world.shard_mask & (1 << i):
			_dot(player, World.SHARDS[i], Color(0.8, 0.55, 1.0), 4.0)
	for enemy: Enemy in get_tree().get_nodes_in_group("enemies"):
		_dot(player, enemy.position, Color(0.95, 0.3, 0.25), 2.5)
	for other: Player in get_tree().get_nodes_in_group("players"):
		if other != player:
			_dot(player, other.position, Color(0.4, 0.9, 0.5), 4.0)
	_dot(player, player.position, Color.WHITE, 4.0)
	draw_arc(mid, RADIUS, 0, TAU, 64, Style.GOLD, 4.0)
	draw_string(ThemeDB.fallback_font, Vector2(0, 12), "N", HORIZONTAL_ALIGNMENT_CENTER, RADIUS * 2, 13, Style.TEXT)


func _dot(player: Player, at: Vector3, color: Color, size: float) -> void:
	var offset := Vector2(at.x - player.position.x, at.z - player.position.z)
	offset = offset.rotated(world.camera.rotation.y) * (RADIUS / REACH)
	if offset.length() < RADIUS - size - 2.0:
		draw_circle(Vector2.ONE * RADIUS + offset, size, color)
