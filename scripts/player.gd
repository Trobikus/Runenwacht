class_name Player
extends CharacterBody3D
## Bewegung rechnet der jeweilige Spieler selbst, Werte und Treffer der Host.

const SPEED := 5.5
const DODGE_SPEED := 13.0
const DODGE_TIME := 0.22
const DODGE_COOLDOWN := 0.8
const SPELL_COOLDOWN := 0.5
const SPELL_COST := 25.0
const MAX_MANA := 100.0
const MAX_POTIONS := 9
const COLORS: Array[Color] = [Color(0.25, 0.45, 0.8), Color(0.75, 0.3, 0.3)]

var peer_id := 1
var display_name := ""
var world: World

# Vom Besitzer gesendet
var sync_position := Vector3.ZERO
var sync_facing := 0.0
var dodging := false

# Vom Host gesendet
var hp := 100.0
var mana := MAX_MANA
var level := 1
var xp := 0
var potions := 2
var downed := false
# Immer als Ganzes neu zuweisen, sonst merken weder Modell noch Netzwerk die Änderung.
var gear := PackedStringArray(Items.START_GEAR):
	set(value):
		gear = value
		_rebuild_gear()
var bag := PackedStringArray()

# Nur auf dem Host
var respawn_timer := 0.0
var _server_attack_ready := 0
var _server_spell_ready := 0

var _attack_timer := 0.0
var _spell_timer := 0.0
var _dodge_timer := 0.0
var _dodge_dir := Vector3.ZERO
var _sword: Node3D
var _worn: Node3D
var _step := 0.0

@onready var model: Node3D = $Model


func _enter_tree() -> void:
	$MotionSync.set_multiplayer_authority(peer_id)


func _ready() -> void:
	add_to_group("players")
	_build_model()


func is_local() -> bool:
	return peer_id == multiplayer.get_unique_id()


func bonus(key: String) -> float:
	var total := 0.0
	for id in gear:
		total += Items.stat(id, key)
	return total


func max_hp() -> float:
	return 85.0 + level * 15.0 + bonus("hp")


func max_mana() -> float:
	return MAX_MANA + bonus("mana")


func damage() -> float:
	return 9.0 + level * 3.0 + bonus("damage")


func attack_range() -> float:
	return Items.stat(gear[0], "range")


func attack_cooldown() -> float:
	return Items.stat(gear[0], "cooldown")


func xp_needed() -> int:
	return 40 * level


func _physics_process(delta: float) -> void:
	if is_local():
		_control(delta)
		sync_position = position
		sync_facing = model.rotation.y
	else:
		if position.distance_to(sync_position) > 4.0:
			position = sync_position
		velocity = (sync_position - position) / delta
		position = position.lerp(sync_position, minf(1.0, delta * 18.0))
		model.rotation.y = lerp_angle(model.rotation.y, sync_facing, minf(1.0, delta * 18.0))
	_animate(delta)


func _control(delta: float) -> void:
	_attack_timer -= delta
	_spell_timer -= delta
	_dodge_timer -= delta
	dodging = _dodge_timer > DODGE_COOLDOWN - DODGE_TIME
	velocity = Vector3.ZERO
	if downed:
		return
	var free := not world.hud.blocks_input()
	var input := Input.get_vector("move_left", "move_right", "move_up", "move_down") if free else Vector2.ZERO
	var dir := Vector3(input.x, 0, input.y).rotated(Vector3.UP, world.camera.rotation.y)
	if dodging:
		velocity = _dodge_dir * DODGE_SPEED
	else:
		velocity = dir * (SPEED + bonus("speed"))
		if dir.length() > 0.1 and _attack_timer <= 0.0:
			_face(dir, delta * 14.0)
	if free:
		if Input.is_action_just_pressed("dodge") and _dodge_timer <= 0.0:
			_dodge_timer = DODGE_COOLDOWN
			_dodge_dir = dir.normalized() if dir.length() > 0.1 else -model.basis.z
		if Input.is_action_pressed("attack") and _attack_timer <= 0.0:
			attack(aim_direction())
		if Input.is_action_pressed("spell") and _spell_timer <= 0.0 and mana >= SPELL_COST:
			cast(aim_direction())
		if Input.is_action_just_pressed("potion"):
			request_potion.rpc_id(1)
		if Input.is_action_just_pressed("interact"):
			world.request_interact.rpc_id(1)
	move_and_slide()
	position.y = 0.0


func attack(dir: Vector3) -> void:
	_attack_timer = attack_cooldown()
	_face(dir, 1.0)
	request_attack.rpc_id(1, dir)


func cast(dir: Vector3) -> void:
	_spell_timer = SPELL_COOLDOWN
	_face(dir, 1.0)
	request_spell.rpc_id(1, dir)


func aim_direction() -> Vector3:
	var mouse := get_viewport().get_mouse_position()
	var hit: Variant = Plane(Vector3.UP, 0.7).intersects_ray(
			world.camera.project_ray_origin(mouse), world.camera.project_ray_normal(mouse))
	if hit == null:
		return -model.basis.z
	var dir: Vector3 = hit - position
	dir.y = 0.0
	return dir.normalized() if dir.length() > 0.05 else -model.basis.z


func _face(dir: Vector3, weight: float) -> void:
	model.rotation.y = lerp_angle(model.rotation.y, atan2(-dir.x, -dir.z), minf(1.0, weight))


# --- Anfragen an den Host ---

func _is_owner_request() -> bool:
	return multiplayer.is_server() and multiplayer.get_remote_sender_id() == peer_id and not downed


@rpc("any_peer", "call_local", "reliable")
func request_attack(dir: Vector3) -> void:
	if not _is_owner_request() or Time.get_ticks_msec() < _server_attack_ready or not dir.is_finite():
		return
	_server_attack_ready = Time.get_ticks_msec() + int(attack_cooldown() * 750)
	play_swing.rpc()
	dir = Vector3(dir.x, 0, dir.z).normalized()
	for enemy: Enemy in get_tree().get_nodes_in_group("enemies"):
		var to: Vector3 = enemy.position - position
		var reach: float = attack_range() + enemy.radius()
		if to.length() < reach and (to.length() < 0.9 or to.normalized().dot(dir) > 0.35):
			enemy.take_damage(damage() * randf_range(0.9, 1.1), dir)


@rpc("any_peer", "call_local", "reliable")
func request_spell(dir: Vector3) -> void:
	if not _is_owner_request() or Time.get_ticks_msec() < _server_spell_ready \
			or mana < SPELL_COST or not dir.is_finite():
		return
	_server_spell_ready = Time.get_ticks_msec() + int(SPELL_COOLDOWN * 750)
	mana -= SPELL_COST
	dir = Vector3(dir.x, 0, dir.z).normalized()
	world.spawn_entity({"kind": "projectile", "pos": position + dir * 0.6, "dir": dir, "damage": damage() * 1.6})


@rpc("any_peer", "call_local", "reliable")
func request_potion() -> void:
	if not _is_owner_request() or potions <= 0 or hp >= max_hp():
		return
	potions -= 1
	hp = minf(max_hp(), hp + max_hp() * 0.5)
	world.show_text.rpc(position, "+Leben", Color(0.5, 1, 0.5))


@rpc("any_peer", "call_local", "reliable")
func request_equip(index: int) -> void:
	if not _is_owner_request() or index < 0 or index >= bag.size():
		return
	var id := bag[index]
	var slot := Items.SLOTS.find(Items.slot_of(id))
	var second := Items.SLOTS.find("ring2")
	if Items.slot_of(id) == "ring" and not gear[slot].is_empty() and gear[second].is_empty():
		slot = second
	var next_bag := bag.duplicate()
	if gear[slot].is_empty():
		next_bag.remove_at(index)
	else:
		next_bag[index] = gear[slot]
	var next_gear := gear.duplicate()
	next_gear[slot] = id
	bag = next_bag
	gear = next_gear
	_clamp_stats()


@rpc("any_peer", "call_local", "reliable")
func request_unequip(slot: int) -> void:
	# Ohne Waffe oder Kleidung läuft niemand herum.
	if not _is_owner_request() or slot < 0 or slot >= gear.size() or gear[slot].is_empty() \
			or Items.SLOTS[slot] in Items.FIXED_SLOTS or bag.size() >= Items.BAG_SIZE:
		return
	var next_bag := bag.duplicate()
	next_bag.append(gear[slot])
	var next_gear := gear.duplicate()
	next_gear[slot] = ""
	bag = next_bag
	gear = next_gear
	_clamp_stats()


@rpc("any_peer", "call_local", "reliable")
func request_discard(index: int) -> void:
	if not _is_owner_request() or index < 0 or index >= bag.size():
		return
	var next_bag := bag.duplicate()
	next_bag.remove_at(index)
	bag = next_bag


## Legt den Gegenstand auf den Boden, damit ihn auch der Mitspieler nehmen kann.
@rpc("any_peer", "call_local", "reliable")
func request_drop(index: int) -> void:
	if not _is_owner_request() or index < 0 or index >= bag.size():
		return
	var next_bag := bag.duplicate()
	var id := next_bag[index]
	next_bag.remove_at(index)
	bag = next_bag
	world.spawn_entity({"kind": "loot", "pos": position, "item": id, "owner": 0, "blocked": peer_id})


# --- Nur auf dem Host ---

func add_item(id: String) -> bool:
	if bag.size() >= Items.BAG_SIZE:
		return false
	var next_bag := bag.duplicate()
	next_bag.append(id)
	bag = next_bag
	return true


func _clamp_stats() -> void:
	hp = minf(hp, max_hp())
	mana = minf(mana, max_mana())

func take_damage(amount: float) -> void:
	if downed or dodging:
		return
	amount *= 1.0 - minf(0.6, bonus("defense") / 100.0)
	hp = maxf(0.0, hp - amount)
	world.show_text.rpc(position, str(roundi(amount)), Color(1, 0.4, 0.35))
	if hp <= 0.0:
		downed = true
		world.on_player_downed(self)


func gain_xp(amount: int) -> void:
	xp += amount
	while xp >= xp_needed():
		xp -= xp_needed()
		level += 1
		hp = max_hp()
		world.show_text.rpc(position, "Stufe %d!" % level, Color(1, 0.85, 0.3))


# --- Vom Host an alle ---

@rpc("any_peer", "call_local", "reliable")
func play_swing() -> void:
	if multiplayer.get_remote_sender_id() != 1:
		return
	_sword.rotation = Vector3(-0.2, 1.3, 0)
	var tween := create_tween()
	tween.tween_property(_sword, "rotation:y", -1.6, 0.14)
	tween.tween_property(_sword, "rotation", Vector3(0.9, 0, 0), 0.16)


@rpc("any_peer", "call_local", "reliable")
func teleport(pos: Vector3) -> void:
	if multiplayer.get_remote_sender_id() == 1:
		position = pos
		sync_position = pos


# --- Aussehen ---

func _color() -> Color:
	return COLORS[0 if peer_id == 1 else 1]


func _build_model() -> void:
	var color := _color()
	Items.build_body(model)
	_worn = Node3D.new()
	model.add_child(_worn)
	_sword = Node3D.new()
	_sword.position = Vector3(0.38, 0.65, -0.1)
	_sword.rotation.x = 0.9
	model.add_child(_sword)
	_rebuild_gear()
	var ring := Vox.new(0.1)
	var ring_color := Color(color.lightened(0.45), 0.75)
	for side: float in [-0.55, 0.55]:
		ring.box(Vector3(side, 0.05, 0), Vector3(0.1, 0.1, 0.8), ring_color)
		ring.box(Vector3(0, 0.05, side), Vector3(0.8, 0.1, 0.1), ring_color)
	ring.place(self)


func _rebuild_gear() -> void:
	if _worn == null:
		return
	for holder: Node3D in [_worn, _sword]:
		for child in holder.get_children():
			holder.remove_child(child)
			child.queue_free()
	for i in gear.size():
		if Items.exists(gear[i]):
			Items.build(_sword if i == 0 else _worn, gear[i], _color(), Items.SLOTS[i] == "ring2")


func _animate(delta: float) -> void:
	var target_tilt := PI / 2.0 if downed else (-0.6 if dodging else 0.0)
	model.rotation.x = lerpf(model.rotation.x, target_tilt, minf(1.0, delta * 14.0))
	if velocity.length() > 0.8 and not downed:
		_step += delta * 12.0
		model.position.y = absf(sin(_step)) * 0.12
	else:
		model.position.y = lerpf(model.position.y, 0.25 if downed else 0.0, minf(1.0, delta * 10.0))
