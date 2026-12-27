class_name Player
extends CharacterBody3D
## Bewegung rechnet der jeweilige Spieler selbst, Werte und Treffer der Host.

const SPEED := 5.5
const DODGE_SPEED := 13.0
const DODGE_TIME := 0.22
const DODGE_COOLDOWN := 0.8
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
var klass := "warrior"
var gold := 0
var talents := PackedInt32Array([0, 0, 0, 0])

# Nur auf dem Host
var respawn_timer := 0.0
var _server_attack_ready := 0
var _server_skill_ready := [0, 0, 0, 0]
var _guard_until := 0

var _attack_timer := 0.0
var _skill_ready := [0, 0, 0, 0]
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


## Summe aus Ausrüstung, Klasse und Talenten.
func bonus(key: String) -> float:
	var data: Dictionary = Skills.CLASSES[klass]
	var total := float(data.get(key, 0))
	for id in gear:
		total += Items.stat(id, key)
	for i in talents.size():
		total += float(data.talents[i].get(key, 0)) * talents[i]
	return total


func max_hp() -> float:
	return 85.0 + level * 15.0 + bonus("hp")


func max_mana() -> float:
	return MAX_MANA + bonus("mana")


func weapon_type() -> String:
	return Items.ALL[gear[0]].type


func damage() -> float:
	var total := 9.0 + level * 3.0 + bonus("damage")
	# Mit der Waffe der eigenen Klasse trifft man härter.
	return total * 1.2 if weapon_type() == Skills.CLASSES[klass].weapon else total


func skill_damage(factor: float) -> float:
	return damage() * factor * (1.0 + bonus("power") / 100.0)


func attack_range() -> float:
	return Items.stat(gear[0], "range")


func attack_cooldown() -> float:
	return Items.stat(gear[0], "cooldown") * (1.0 - bonus("haste") / 100.0)


func free_points() -> int:
	var spent := 0
	for rank in talents:
		spent += rank
	return level - 1 - spent


func cooldown_left(index: int) -> float:
	return maxf(0.0, (_skill_ready[index] - Time.get_ticks_msec()) / 1000.0)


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
		if Input.is_action_pressed("attack") and _attack_timer <= 0.0 \
				and get_viewport().gui_get_hovered_control() == null:
			attack(aim_direction())
		for i in 4:
			if Input.is_action_pressed("skill%d" % (i + 1)) or (i == 0 and Input.is_action_pressed("spell")):
				use_skill(i, aim_direction(), aim_point())
		if Input.is_action_just_pressed("potion"):
			request_potion.rpc_id(1)
		if Input.is_action_just_pressed("interact"):
			if world.interaction_for(self) == "trade":
				world.hud.open_shop()
			else:
				world.request_interact.rpc_id(1)
	move_and_slide()
	position.y = 0.0


func attack(dir: Vector3) -> void:
	_attack_timer = attack_cooldown()
	_face(dir, 1.0)
	request_attack.rpc_id(1, dir)


func use_skill(index: int, dir: Vector3, point: Vector3) -> void:
	var skill: Dictionary = Skills.CLASSES[klass].skills[index]
	if downed or level < skill.level or mana < skill.mana or cooldown_left(index) > 0.0:
		return
	_skill_ready[index] = Time.get_ticks_msec() + int(skill.cooldown * 1000.0)
	_face(dir, 1.0)
	# Der Sturmangriff bewegt die eigene Figur, das entscheidet der Besitzer selbst.
	if skill.id == "charge":
		_dodge_timer = DODGE_COOLDOWN
		_dodge_dir = dir
	request_skill.rpc_id(1, index, dir, point)


func aim_point() -> Vector3:
	var mouse := get_viewport().get_mouse_position()
	var hit: Variant = Plane(Vector3.UP, 0.0).intersects_ray(
			world.camera.project_ray_origin(mouse), world.camera.project_ray_normal(mouse))
	return position if hit == null else hit


func aim_direction() -> Vector3:
	var dir := aim_point() - position
	dir.y = 0.0
	return dir.normalized() if dir.length() > 0.05 else -model.basis.z


func _face(dir: Vector3, weight: float) -> void:
	model.rotation.y = lerp_angle(model.rotation.y, atan2(-dir.x, -dir.z), minf(1.0, weight))


# --- Anfragen an den Host ---

func _from_owner() -> bool:
	return multiplayer.is_server() and multiplayer.get_remote_sender_id() == peer_id


func _is_owner_request() -> bool:
	return _from_owner() and not downed


@rpc("any_peer", "call_local", "reliable")
func request_attack(dir: Vector3) -> void:
	if not _is_owner_request() or Time.get_ticks_msec() < _server_attack_ready or not dir.is_finite():
		return
	_server_attack_ready = Time.get_ticks_msec() + int(attack_cooldown() * 750)
	play_swing.rpc()
	dir = Vector3(dir.x, 0, dir.z).normalized()
	match weapon_type():
		"bow":
			_shoot("arrow", dir, damage() * 0.9, 0.7)
		"staff":
			_shoot("bolt", dir, damage() * 0.85, 0.65)
		_:
			for enemy: Enemy in get_tree().get_nodes_in_group("enemies"):
				var to: Vector3 = enemy.position - position
				var reach: float = attack_range() + enemy.radius()
				if to.length() < reach and (to.length() < 0.9 or to.normalized().dot(dir) > 0.35):
					enemy.take_damage(damage() * randf_range(0.9, 1.1), dir)


func _shoot(style: String, dir: Vector3, amount: float, lifetime: float, pierce := false) -> void:
	world.spawn_entity({"kind": "projectile", "style": style, "pos": position + dir * 0.6, "dir": dir,
			"damage": amount, "lifetime": lifetime, "pierce": pierce})


func _area(at: Vector3, radius: float, color: Color, amount: float, extra := {}) -> void:
	var data := {"kind": "area", "pos": Vector3(at.x, 0, at.z), "radius": radius, "color": color, "damage": amount}
	data.merge(extra)
	world.spawn_entity(data)


@rpc("any_peer", "call_local", "reliable")
func request_skill(index: int, dir: Vector3, point: Vector3) -> void:
	if not _is_owner_request() or index < 0 or index > 3 or not dir.is_finite() or not point.is_finite():
		return
	var skill: Dictionary = Skills.CLASSES[klass].skills[index]
	var now := Time.get_ticks_msec()
	if level < skill.level or mana < skill.mana or now < _server_skill_ready[index]:
		return
	_server_skill_ready[index] = now + int(skill.cooldown * 750)
	mana -= skill.mana
	dir = Vector3(dir.x, 0, dir.z).normalized()
	point = position + (point - position).limit_length(10.0)
	play_swing.rpc()
	match skill.id:
		"whirl":
			_area(position, 3.0, Color(0.95, 0.95, 1.0), skill_damage(1.4))
		"charge":
			for step: float in [1.2, 2.8]:
				_area(position + dir * step, 1.2, Color(1.0, 0.75, 0.3), skill_damage(0.8), {"stun": 1.2})
		"quake":
			_area(point, 3.2, Color(0.75, 0.5, 0.25), skill_damage(2.6), {"delay": 0.35, "stun": 1.5})
		"fireball":
			_shoot("fire", dir, skill_damage(1.7), 1.4)
		"frost":
			_area(position, 3.8, Color(0.55, 0.85, 1.0), skill_damage(0.9), {"slow": 4.0})
		"meteor":
			_area(point, 3.0, Color(1.0, 0.4, 0.1), skill_damage(3.2), {"delay": 0.9})
		"triple":
			for angle: float in [-0.22, 0.0, 0.22]:
				_shoot("arrow", dir.rotated(Vector3.UP, angle), skill_damage(0.9), 0.7)
		"pierce":
			_shoot("arrow", dir, skill_damage(2.2), 0.9, true)
		"rain":
			_area(point, 3.2, Color(0.8, 0.7, 0.45), skill_damage(0.8), {"delay": 0.3, "ticks": 4})
		"guard", "heal", "herbs":
			_support(skill.id)


## Wirkt auf den Zaubernden und alle Gefährten in der Nähe.
func _support(id: String) -> void:
	for ally: Player in get_tree().get_nodes_in_group("players"):
		if ally.downed or ally.position.distance_to(position) > 8.0:
			continue
		if id == "guard":
			ally.guard(6.0)
			world.show_text.rpc(ally.position, "Geschützt", Color(0.6, 0.8, 1.0))
		else:
			var share := 0.4 if id == "heal" else 0.22
			ally.hp = minf(ally.max_hp(), ally.hp + ally.max_hp() * share * (1.0 + bonus("healing") / 100.0))
			world.show_text.rpc(ally.position, "+Leben", Color(0.5, 1, 0.5))


func guard(seconds: float) -> void:
	_guard_until = Time.get_ticks_msec() + int(seconds * 1000.0)


@rpc("any_peer", "call_local", "reliable")
func request_talent(index: int) -> void:
	# Talente darf man auch am Boden verteilen.
	if not _from_owner() or index < 0 or index >= talents.size() or free_points() <= 0 \
			or talents[index] >= Skills.MAX_RANK:
		return
	var next := talents.duplicate()
	next[index] += 1
	talents = next


@rpc("any_peer", "call_local", "reliable")
func request_talent_reset() -> void:
	if not _from_owner():
		return
	talents = PackedInt32Array([0, 0, 0, 0])
	_clamp_stats()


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


@rpc("any_peer", "call_local", "reliable")
func request_buy(id: String) -> void:
	if not _is_owner_request() or position.distance_to(World.TRADER) > 4.0:
		return
	if id == "potion":
		if gold >= Quests.POTION_PRICE and potions < MAX_POTIONS:
			gold -= Quests.POTION_PRICE
			potions += 1
	elif id in Quests.STOCK and gold >= Quests.price(id) and add_item(id):
		gold -= Quests.price(id)


## Die Kennung wird mitgeschickt, damit nie das falsche Stück verkauft wird.
@rpc("any_peer", "call_local", "reliable")
func request_sell(index: int, id: String) -> void:
	if not _is_owner_request() or position.distance_to(World.TRADER) > 4.0 \
			or index < 0 or index >= bag.size() or bag[index] != id:
		return
	var next_bag := bag.duplicate()
	next_bag.remove_at(index)
	bag = next_bag
	gold += Quests.sell_price(id)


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
	if Time.get_ticks_msec() < _guard_until:
		amount *= 0.5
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
