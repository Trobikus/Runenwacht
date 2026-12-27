class_name Pickup
extends Node3D
## Liegende Beute: Heiltrank für alle oder ein Gegenstand für genau einen Spieler.

var item := ""
var owner_id := 0
## Wer etwas hingelegt hat, muss erst weggehen, bevor er es wieder aufheben kann.
var blocked_id := 0
var world: World
var _age := 0.0
var _model: Node3D
var _full_warned := false


func _ready() -> void:
	_model = Node3D.new()
	add_child(_model)
	if item.is_empty():
		Vox.new(0.08, 0.6).box(Vector3(0, 0.28, 0), Vector3(0.32, 0.32, 0.32), Color(0.9, 0.2, 0.3)).place(_model)
		Vox.new(0.08).box(Vector3(0, 0.52, 0), Vector3(0.16, 0.16, 0.16), Color(0.85, 0.85, 0.9)).place(_model)
		return
	# Gefallene Beute sieht nur ihr Besitzer, Hingelegtes sehen alle.
	visible = owner_id == 0 or owner_id == multiplayer.get_unique_id()
	var shape := Node3D.new()
	_model.add_child(shape)
	Items.build(shape, item, Color(0.6, 0.6, 0.65))
	var middle := Items.bounds(shape).get_center()
	shape.position = Vector3(0, 0.55, 0) - middle
	var color: Color = Items.RARITY_COLORS[Items.rarity_of(item)]
	Vox.new(0.2).box(Vector3(0, 1.8, 0), Vector3(0.2, 2.4, 0.2), Color(color, 0.35)).place(self)


func _physics_process(delta: float) -> void:
	_age += delta
	_model.position.y = 0.1 + sin(_age * 3.0) * 0.08
	if not item.is_empty():
		_model.rotation.y = _age * 1.5
	if not world.hosting:
		return
	for player: Player in get_tree().get_nodes_in_group("players"):
		if player.peer_id == blocked_id:
			if player.position.distance_to(position) > 1.6:
				blocked_id = 0
			continue
		if player.downed or player.position.distance_to(position) >= 1.0:
			continue
		if item.is_empty():
			if player.potions >= Player.MAX_POTIONS:
				continue
			player.potions += 1
			world.show_text.rpc(position, "+1 Trank", Color(1, 0.6, 0.65))
		else:
			if owner_id != 0 and player.peer_id != owner_id:
				continue
			if not player.add_item(item):
				if not _full_warned:
					_full_warned = true
					world.announce.rpc_id(player.peer_id, "Dein Inventar ist voll.")
				continue
			world.announce.rpc_id(player.peer_id, "Gefunden: %s (Taste I)" % Items.get_name_of(item))
		queue_free()
		return
	if _age > (60.0 if item.is_empty() else 600.0):
		queue_free()
