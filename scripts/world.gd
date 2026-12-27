class_name World
extends Node3D
## Spielwelt und Regeln. Solo läuft über denselben Weg wie Koop, nur ohne Mitspieler.

signal leave_requested

enum Stage { TALK, SHARDS, GATE, BOSS, DONE }

const PLAYER_SCENE := preload("res://scenes/player.tscn")
const ENEMY_SCENE := preload("res://scenes/enemy.tscn")
const PROJECTILE_SCENE := preload("res://scenes/projectile.tscn")
const PICKUP_SCENE := preload("res://scenes/pickup.tscn")
const AREA_SCENE := preload("res://scenes/area.tscn")

const HALF := 42.0
const FIRE := Vector3(0, 0, 20)
const MIRA := Vector3(3.5, 0, 17)
const GATE := Vector3(0, 0, -18)
const SHARDS: Array[Vector3] = [Vector3(-31, 0, 2), Vector3(31, 0, 0), Vector3(-26, 0, -30)]
const PATHS := [
	[Vector3(0, 0, 20), Vector3(0, 0, -18)],
	[Vector3(-31, 0, 2), Vector3(31, 0, 0)],
	[Vector3(0, 0, -12), Vector3(-26, 0, -30)],
]
const SAFE_RADIUS := 9.0
## Ort und Seltenheit des Inhalts.
const CHESTS := [
	[Vector3(-35, 0, 9), 0], [Vector3(37, 0, -6), 1], [Vector3(-32, 0, -33), 1], [Vector3(9, 0, -36), 2],
]
const RESPAWN_TIME := 45.0
const SPAWNS := [
	["slime", Vector3(-8, 0, 6)], ["slime", Vector3(8, 0, 5)], ["slime", Vector3(-5, 0, -6)],
	["slime", Vector3(6, 0, -8)], ["slime", Vector3(15, 0, 8)],
	["slime", Vector3(-18, 0, 5)], ["slime", Vector3(-24, 0, -1)], ["slime", Vector3(-29, 0, 5)],
	["skeleton", Vector3(-31, 0, -1)],
	["skeleton", Vector3(21, 0, 3)], ["skeleton", Vector3(27, 0, -4)], ["skeleton", Vector3(32, 0, 4)],
	["slime", Vector3(-17, 0, -22)], ["slime", Vector3(-22, 0, -29)], ["slime", Vector3(-27, 0, -25)],
	["skeleton", Vector3(-29, 0, -31)],
	["golem", Vector3(0, 0, -29)],
]

var hosting := true
var player_name := "Held"
var player_klass := "warrior"
var session_info := ""

var stage: int = Stage.TALK:
	set(value):
		stage = value
		_apply_state()
var shard_mask := 0:
	set(value):
		shard_mask = value
		_apply_state()

var chest_mask := 0:
	set(value):
		chest_mask = value
		_apply_state()

var _chest_lids: Array[Node3D] = []
var _respawns: Array[Dictionary] = []
var _shard_nodes: Array[Node3D] = []
var _gate: StaticBody3D
var _fire_light: OmniLight3D
var _save_timer := 10.0

@onready var camera: Camera3D = $Camera
@onready var players: Node3D = $Players
@onready var entities: Node3D = $Entities
@onready var hud: Hud = $Hud


func _ready() -> void:
	$PlayerSpawner.spawn_function = _create_player
	$EntitySpawner.spawn_function = _create_entity
	_build_scenery()
	hud.setup(self)
	if not hosting:
		return
	var data := SaveGame.read("world")
	shard_mask = clampi(int(data.get("shards", 0)), 0, 7)
	chest_mask = clampi(int(data.get("chests", 0)), 0, (1 << CHESTS.size()) - 1)
	stage = clampi(int(data.get("stage", 0)), 0, Stage.DONE)
	for i in SPAWNS.size():
		if SPAWNS[i][0] != "golem" or stage != Stage.DONE:
			spawn_enemy(SPAWNS[i][0], SPAWNS[i][1], i)
	multiplayer.peer_disconnected.connect(_on_peer_disconnected)
	_add_player(1, _character_data())


func local_player() -> Player:
	return players.get_node_or_null(str(multiplayer.get_unique_id()))


func _process(delta: float) -> void:
	var player := local_player()
	if player != null:
		var target := player.position + camera.basis.z * 45.0
		if camera.position.distance_to(target) > 15.0:
			camera.position = target
		camera.position = camera.position.lerp(target, minf(1.0, delta * 8.0))
	var time := Time.get_ticks_msec() * 0.001
	_fire_light.light_energy = 2.2 + sin(time * 9.0) * 0.25 + sin(time * 23.0) * 0.15
	for shard in _shard_nodes:
		shard.rotation.y = time
	_save_timer -= delta
	if _save_timer <= 0.0:
		_save_timer = 10.0
		save_character()


func _physics_process(delta: float) -> void:
	if not hosting:
		return
	for player: Player in players.get_children():
		_update_player(player, delta)
	for i in range(_respawns.size() - 1, -1, -1):
		var entry := _respawns[i]
		entry.time -= delta
		if entry.time <= 0.0 and _player_distance(SPAWNS[entry.index][1]) > 14.0:
			spawn_enemy(SPAWNS[entry.index][0], SPAWNS[entry.index][1], entry.index)
			_respawns.remove_at(i)


# --- Spieler ---

func join() -> void:
	register.rpc_id(1, _character_data())


@rpc("any_peer", "reliable")
func register(data: Dictionary) -> void:
	var id := multiplayer.get_remote_sender_id()
	if hosting and not players.has_node(str(id)):
		_add_player(id, data)
		announce.rpc("%s ist beigetreten." % str(data.get("name", "Held")).left(16))


func _add_player(id: int, data: Dictionary) -> void:
	var klass := str(data.get("klass", "warrior"))
	if not Skills.exists(klass):
		klass = "warrior"
	var level := clampi(int(data.get("level", 1)), 1, 50)
	$PlayerSpawner.spawn({
		"id": id,
		"name": str(data.get("name", "Held")).left(16),
		"level": level,
		"klass": klass,
		"talents": _valid_talents(data.get("talents"), klass, level),
		"xp": maxi(0, int(data.get("xp", 0))),
		"potions": clampi(int(data.get("potions", 2)), 0, Player.MAX_POTIONS),
		"gear": _class_gear(_valid_gear(data.get("gear")), klass),
		"bag": _valid_bag(data.get("bag")),
		"pos": FIRE + Vector3(-1.5 if id == 1 else 1.5, 0, 2.0),
	})


func _create_player(data: Dictionary) -> Node:
	var player: Player = PLAYER_SCENE.instantiate()
	player.name = str(data.id)
	player.peer_id = data.id
	player.display_name = data.name
	player.level = data.level
	player.klass = data.klass
	player.talents = data.talents
	player.xp = data.xp
	player.potions = data.potions
	player.gear = data.gear
	player.bag = data.bag
	player.hp = player.max_hp()
	player.position = data.pos
	player.sync_position = data.pos
	player.world = self
	return player


## Talente werden je Klasse gespeichert, damit ein Wechsel nichts löscht.
func _valid_talents(value: Variant, klass: String, level: int) -> PackedInt32Array:
	var result := PackedInt32Array([0, 0, 0, 0])
	var saved: Variant = value.get(klass) if value is Dictionary else null
	var left := level - 1
	if saved is Array:
		for i in mini(saved.size(), 4):
			result[i] = clampi(int(saved[i]), 0, mini(Skills.MAX_RANK, left))
			left -= result[i]
	return result


## Wer noch eine Anfangswaffe trägt, bekommt die seiner Klasse.
func _class_gear(gear: PackedStringArray, klass: String) -> PackedStringArray:
	var starters := Skills.ORDER.map(func(id: String) -> String: return Skills.CLASSES[id].start)
	if gear[0] in starters:
		gear[0] = Skills.CLASSES[klass].start
	return gear


## Spielstände kommen auch vom Mitspieler, deshalb wird jeder Eintrag geprüft.
func _valid_gear(value: Variant) -> PackedStringArray:
	var gear := PackedStringArray(Items.START_GEAR)
	if value is Array:
		for i in mini(value.size(), gear.size()):
			var id := str(value[i])
			if Items.exists(id) and Items.slot_of(id) == Items.SLOTS[i]:
				gear[i] = id
			elif id.is_empty() and Items.SLOTS[i] not in Items.FIXED_SLOTS:
				gear[i] = ""
	return gear


func _valid_bag(value: Variant) -> PackedStringArray:
	var bag := PackedStringArray()
	if value is Array:
		for entry: Variant in value:
			if Items.exists(str(entry)) and bag.size() < Items.BAG_SIZE:
				bag.append(str(entry))
	return bag


func _character_data() -> Dictionary:
	var data := SaveGame.read("character")
	data["name"] = player_name
	data["klass"] = player_klass
	return data


func save_character() -> void:
	var player := local_player()
	if player != null:
		var stored: Variant = SaveGame.read("character").get("talents")
		var talents: Dictionary = stored if stored is Dictionary else {}
		talents[player.klass] = Array(player.talents)
		SaveGame.write("character", {
			"klass": player.klass, "talents": talents,
			"name": player_name, "level": player.level, "xp": player.xp, "potions": player.potions,
			"gear": Array(player.gear), "bag": Array(player.bag),
		})


func _on_peer_disconnected(id: int) -> void:
	var player: Player = players.get_node_or_null(str(id))
	if player != null:
		announce.rpc("%s hat die Partie verlassen." % player.display_name)
		player.queue_free()


func _update_player(player: Player, delta: float) -> void:
	if player.downed:
		player.respawn_timer -= delta
		if player.respawn_timer <= 0.0 or _all_downed_for(player):
			player.downed = false
			player.hp = player.max_hp()
			player.potions = maxi(player.potions, 1)
			player.teleport.rpc(FIRE + Vector3(randf_range(-2, 2), 0, 2))
		return
	player.mana = minf(player.max_mana(), player.mana + delta * (9.0 + player.bonus("regen")))
	if player.position.distance_to(FIRE) < 5.0:
		player.hp = minf(player.max_hp(), player.hp + delta * 12.0)
	for i in SHARDS.size():
		if not shard_mask & (1 << i) and player.position.distance_to(SHARDS[i]) < 1.5:
			shard_mask |= 1 << i
			announce.rpc("%s hat einen Runensplitter gefunden!" % player.display_name)
			_advance_shards()
			_save_world()


## Liegen alle am Boden, geht es nach kurzer Pause am Lagerfeuer weiter.
func _all_downed_for(player: Player) -> bool:
	for other: Player in players.get_children():
		if not other.downed:
			return false
	return player.respawn_timer < 11.0


func on_player_downed(player: Player) -> void:
	player.respawn_timer = 15.0
	announce.rpc("%s ist am Boden!" % player.display_name)


func nearest_target(from: Vector3) -> Player:
	var best: Player = null
	for player: Player in players.get_children():
		if player.downed or player.position.distance_to(FIRE) < SAFE_RADIUS:
			continue
		if best == null or from.distance_to(player.position) < from.distance_to(best.position):
			best = player
	return best


func _player_distance(from: Vector3) -> float:
	var best := INF
	for player: Player in players.get_children():
		best = minf(best, from.distance_to(player.position))
	return best


# --- Gegner und Objekte ---

func spawn_enemy(type: String, pos: Vector3, index: int) -> void:
	spawn_entity({"kind": "enemy", "type": type, "pos": pos, "index": index})


func spawn_entity(data: Dictionary) -> void:
	$EntitySpawner.spawn(data)


func _create_entity(data: Dictionary) -> Node:
	var node: Node3D
	match data.kind:
		"enemy":
			var enemy: Enemy = ENEMY_SCENE.instantiate()
			enemy.type = data.type
			enemy.home = data.pos
			enemy.spawn_index = data.index
			enemy.hp = enemy.stats().hp
			enemy.sync_position = data.pos
			enemy.world = self
			node = enemy
		"projectile":
			var projectile: Projectile = PROJECTILE_SCENE.instantiate()
			projectile.dir = data.dir
			projectile.damage = data.damage
			projectile.style = data.style
			projectile.lifetime = data.lifetime
			projectile.pierce = data.pierce
			projectile.world = self
			node = projectile
		"area":
			var area: Area = AREA_SCENE.instantiate()
			for key: String in ["radius", "color", "damage", "delay", "ticks", "stun", "slow"]:
				if data.has(key):
					area.set(key, data[key])
			area.world = self
			node = area
		"potion", "loot":
			var pickup: Pickup = PICKUP_SCENE.instantiate()
			pickup.item = data.get("item", "")
			pickup.owner_id = data.get("owner", 0)
			pickup.blocked_id = data.get("blocked", 0)
			pickup.world = self
			node = pickup
	node.position = data.pos
	return node


func on_enemy_killed(enemy: Enemy) -> void:
	for player: Player in players.get_children():
		player.gain_xp(enemy.stats().xp)
	_drop_loot(enemy)
	if enemy.type == "golem":
		stage = Stage.DONE
		_save_world()
		announce.rpc("Der Runengolem ist besiegt! Das Tal ist wieder sicher.")
		return
	if randf() < 0.3:
		spawn_entity.call_deferred({"kind": "potion", "pos": enemy.position})
	if enemy.spawn_index >= 0:
		_respawns.append({"index": enemy.spawn_index, "time": RESPAWN_TIME})


## Jeder Spieler bekommt seine eigene Beute, niemand muss streiten.
func _drop_loot(enemy: Enemy) -> void:
	for player: Player in players.get_children():
		var item := ""
		match enemy.type:
			"slime":
				if randf() < 0.2:
					item = Items.random_of(1 if randf() < 0.1 else 0)
			"skeleton":
				if randf() < 0.4:
					item = Items.random_of(1 if randf() < 0.25 else 0)
			"golem":
				item = "golem_hammer"
		if not item.is_empty():
			var offset := Vector3(-0.9 if player.peer_id == 1 else 0.9, 0, 0.6)
			spawn_entity.call_deferred({"kind": "loot", "pos": enemy.position + offset, "item": item,
					"owner": player.peer_id})


func _open_chest(index: int) -> void:
	chest_mask |= 1 << index
	_save_world()
	for player: Player in players.get_children():
		var item := Items.random_of(CHESTS[index][1])
		if player.add_item(item):
			announce.rpc_id(player.peer_id, "Aus der Truhe: %s (Taste I)" % Items.get_name_of(item))
		else:
			spawn_entity({"kind": "loot", "pos": CHESTS[index][0] + Vector3(0, 0, 1.4), "item": item,
					"owner": player.peer_id})


func _closed_chest_near(pos: Vector3) -> int:
	for i in CHESTS.size():
		if not chest_mask & (1 << i) and pos.distance_to(CHESTS[i][0]) < 2.2:
			return i
	return -1


# --- Quest ---

func objective() -> String:
	match stage:
		Stage.TALK:
			return "Sprich mit Mira am Lagerfeuer"
		Stage.SHARDS:
			return "Finde die Runensplitter (%d/3)" % _shard_count()
		Stage.GATE:
			return "Öffne das Runentor im Norden"
		Stage.BOSS:
			return "Besiege den Runengolem"
	return "Geschafft! Du kannst frei weiterspielen"


## Punkt, auf den der Wegweiser zeigt. INF heißt: kein Ziel.
func objective_position(from: Vector3) -> Vector3:
	match stage:
		Stage.TALK:
			return MIRA
		Stage.SHARDS:
			var best := Vector3.INF
			for i in SHARDS.size():
				if not shard_mask & (1 << i) and (not best.is_finite() \
						or from.distance_to(SHARDS[i]) < from.distance_to(best)):
					best = SHARDS[i]
			return best
		Stage.GATE:
			return GATE
		Stage.BOSS:
			return Vector3(0, 0, -29)
	return Vector3.INF


## Was E gerade tun würde, leer wenn nichts in Reichweite ist.
func interaction_for(player: Player) -> String:
	if player.downed:
		return ""
	for other: Player in players.get_children():
		if other != player and other.downed and other.position.distance_to(player.position) < 2.2:
			return "revive"
	if player.position.distance_to(MIRA) < 2.6:
		return "talk"
	if _closed_chest_near(player.position) >= 0:
		return "chest"
	if stage == Stage.GATE and player.position.distance_to(GATE) < 3.5:
		return "gate"
	return ""


@rpc("any_peer", "call_local", "reliable")
func request_interact() -> void:
	var player: Player = players.get_node_or_null(str(multiplayer.get_remote_sender_id()))
	if not hosting or player == null:
		return
	match interaction_for(player):
		"revive":
			for other: Player in players.get_children():
				if other != player and other.downed:
					other.downed = false
					other.hp = other.max_hp() * 0.4
					announce.rpc("%s hilft %s auf." % [player.display_name, other.display_name])
		"talk":
			_talk(player)
		"chest":
			_open_chest(_closed_chest_near(player.position))
		"gate":
			stage = Stage.BOSS
			_save_world()
			announce.rpc("Das Runentor öffnet sich …")


func _talk(player: Player) -> void:
	var text := ""
	match stage:
		Stage.TALK:
			text = "Gut, dass du da bist! In der Ruine im Norden ist ein Golem erwacht. " \
					+ "Das Tor öffnet sich nur mit drei Runensplittern. Sie liegen im Wald im Westen, " \
					+ "auf dem Friedhof im Osten und im Sumpf im Nordwesten."
			stage = Stage.SHARDS
			_advance_shards()
			_save_world()
		Stage.SHARDS:
			text = "Folge den Wegen. Die Splitter leuchten, du siehst sie schon von Weitem. " \
					+ "Hier am Feuer heilen deine Wunden."
		Stage.GATE:
			text = "Du hast alle Splitter! Geh nach Norden zum Tor."
		Stage.BOSS:
			text = "Achte auf den roten Kreis: Dann schlägt der Golem zu. Roll dich rechtzeitig weg!"
		Stage.DONE:
			text = "Du hast das Tal gerettet. Setz dich ans Feuer, Held."
	if player.potions < 2:
		player.potions = 2
		text += " Und nimm diese Tränke mit."
	say.rpc_id(player.peer_id, "Mira", text)


func _advance_shards() -> void:
	if stage == Stage.SHARDS and shard_mask == 7:
		stage = Stage.GATE


func _shard_count() -> int:
	return (shard_mask & 1) + (shard_mask >> 1 & 1) + (shard_mask >> 2 & 1)


func _save_world() -> void:
	SaveGame.write("world", {"stage": stage, "shards": shard_mask, "chests": chest_mask})


func _apply_state() -> void:
	if _gate == null:
		return
	for i in _shard_nodes.size():
		_shard_nodes[i].visible = not shard_mask & (1 << i)
	for i in _chest_lids.size():
		_chest_lids[i].rotation.x = -1.9 if chest_mask & (1 << i) else 0.0
	var open := stage >= Stage.BOSS
	_gate.visible = not open
	_gate.collision_layer = 0 if open else 1


# --- Meldungen vom Host an alle ---

@rpc("authority", "call_local", "reliable")
func announce(text: String) -> void:
	hud.toast(text)


@rpc("authority", "call_local", "reliable")
func say(speaker: String, text: String) -> void:
	hud.dialog(speaker, text)


@rpc("authority", "call_local", "unreliable")
func show_text(pos: Vector3, text: String, color: Color) -> void:
	var label := Label3D.new()
	label.text = text
	label.modulate = color
	label.font_size = 64
	label.outline_size = 16
	label.pixel_size = 0.007
	label.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	label.no_depth_test = true
	label.position = pos + Vector3(randf_range(-0.3, 0.3), 1.9, 0)
	add_child(label)
	var tween := label.create_tween()
	tween.tween_property(label, "position:y", 3.1, 0.7)
	tween.parallel().tween_property(label, "modulate:a", 0.0, 0.7).set_ease(Tween.EASE_IN)
	tween.tween_callback(label.queue_free)


# --- Kulisse: fester Seed, damit sie bei beiden Spielern gleich ist ---

func _build_scenery() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 4711
	_build_ground()
	_build_village()
	_build_ruin()
	_build_shards()
	_build_chests()
	for side: Vector3 in [Vector3.LEFT, Vector3.RIGHT, Vector3.FORWARD, Vector3.BACK]:
		var size := Vector3(1, 4, HALF * 2) if side.x != 0.0 else Vector3(HALF * 2, 4, 1)
		_collider(_box_shape(size), side * (HALF - 1.0) + Vector3.UP * 2.0)
	_build_trees(rng)
	_build_graves(rng)
	_apply_state()


func _zone(pos: Vector3) -> String:
	if pos.z < -17.0 and absf(pos.x) < 13.0:
		return "ruin"
	if pos.distance_to(Vector3(-28, 0, 2)) < 15.0:
		return "forest"
	if pos.distance_to(Vector3(29, 0, 0)) < 13.0:
		return "graveyard"
	if pos.distance_to(Vector3(-25, 0, -29)) < 13.0:
		return "swamp"
	return "meadow"


func _path_distance(pos: Vector3) -> float:
	var best := pos.distance_to(FIRE) - 4.0
	for path: Array in PATHS:
		best = minf(best, pos.distance_to(Geometry3D.get_closest_point_to_segment(pos, path[0], path[1])))
	return best


## Boden aus Säulen mit leichten Stufen. Nie höher als 0, damit keine Figur versinkt.
func _build_ground() -> void:
	var colors := {
		"meadow": Color(0.36, 0.55, 0.27), "forest": Color(0.24, 0.42, 0.22),
		"graveyard": Color(0.38, 0.4, 0.36), "swamp": Color(0.27, 0.36, 0.25), "ruin": Color(0.4, 0.39, 0.42),
	}
	var noise := FastNoiseLite.new()
	noise.seed = 7
	noise.frequency = 0.09
	var cells := int(HALF * 4.0)
	var tops := PackedFloat32Array()
	var tints := PackedColorArray()
	tops.resize(cells * cells)
	tints.resize(cells * cells)
	for z in cells:
		for x in cells:
			var n := noise.get_noise_2d(x, z)
			var pos := Vector3(x * 0.5 - HALF + 0.25, 0, z * 0.5 - HALF + 0.25)
			var zone := _zone(pos + Vector3(n, 0, -n) * 4.0)
			var color: Color = colors[zone]
			var top := 0.0 if n > 0.15 else (-0.07 if n > -0.2 else -0.14)
			if _path_distance(pos) + n * 0.8 < 1.2:
				color = Color(0.56, 0.46, 0.32)
				top = -0.14
			elif zone == "ruin":
				top = -0.07 if (x / 4 + z / 4) % 2 == 0 else -0.1
				color = color.darkened(0.08) if (x / 4 + z / 4) % 2 == 0 else color
			var shade := n * 0.1 + (posmod(x * 73 + z * 179, 7) - 3) * 0.012
			tops[z * cells + x] = top
			tints[z * cells + x] = color.lightened(shade) if shade > 0.0 else color.darkened(-shade)
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	for z in cells:
		for x in cells:
			var i := z * cells + x
			var top := tops[i]
			var x0 := x * 0.5 - HALF
			var z0 := z * 0.5 - HALF
			Vox.quad(tool, Vector3.UP, Vector3(x0, top, z0), Vector3(0, 0, 0.5), Vector3(0.5, 0, 0), tints[i])
			# Stufenkanten nur dort, wo der Nachbar tiefer liegt.
			for side: Array in [[1, 0], [-1, 0], [0, 1], [0, -1]]:
				var nx: int = x + side[0]
				var nz: int = z + side[1]
				var low := -0.6 if nx < 0 or nz < 0 or nx >= cells or nz >= cells else tops[nz * cells + nx]
				if low >= top:
					continue
				var normal := Vector3(side[0], 0, side[1])
				var along := Vector3(0, 0, 0.5) if side[0] != 0 else Vector3(0.5, 0, 0)
				var corner := Vector3(x0 + (0.5 if side[0] > 0 else 0.0), low, z0 + (0.5 if side[1] > 0 else 0.0))
				var up := Vector3(0, top - low, 0)
				var flip: bool = side[0] < 0 or side[1] > 0
				Vox.quad(tool, normal, corner, along if flip else up, up if flip else along, tints[i].darkened(0.15))
	tool.set_material(Vox.material())
	var ground := MeshInstance3D.new()
	ground.mesh = tool.commit()
	$Scenery.add_child(ground)


func _build_village() -> void:
	var wood := Color(0.45, 0.3, 0.18)
	var logs := Vox.new(0.15)
	for side: float in [-0.45, 0.45]:
		logs.box(Vector3(side, 0.08, 0), Vector3(0.3, 0.15, 0.6), Color(0.5, 0.5, 0.52))
		logs.box(Vector3(0, 0.08, side), Vector3(0.6, 0.15, 0.3), Color(0.5, 0.5, 0.52))
	logs.box(Vector3(0, 0.08, 0), Vector3(0.9, 0.15, 0.3), wood)
	logs.box(Vector3(0, 0.22, 0), Vector3(0.3, 0.15, 0.9), wood.darkened(0.2))
	logs.place($Scenery, FIRE)
	Vox.new(0.15, 2.5).box(Vector3(0, 0.45, 0), Vector3(0.6, 0.3, 0.6), Color(1, 0.45, 0.1)) \
			.box(Vector3(0, 0.75, 0), Vector3(0.3, 0.3, 0.3), Color(1, 0.65, 0.15)) \
			.box(Vector3(0.08, 0.98, 0.08), Vector3(0.15, 0.15, 0.15), Color(1, 0.85, 0.3)).place($Scenery, FIRE)
	_fire_light = OmniLight3D.new()
	_fire_light.light_color = Color(1, 0.62, 0.3)
	_fire_light.omni_range = 9.0
	_fire_light.position = FIRE + Vector3.UP * 1.5
	$Scenery.add_child(_fire_light)
	_collider(_cylinder_shape(0.5), FIRE)
	for house: Array in [[Vector3(-7, 0, 24), 0.0], [Vector3(7.5, 0, 25), 0.0], [Vector3(-8, 0, 16), -PI / 2.0]]:
		var node := Node3D.new()
		node.position = house[0]
		node.rotation.y = house[1]
		$Scenery.add_child(node)
		_build_house(node, wood)
		_collider(_box_shape(Vector3(4, 4, 3.2)), node.position, house[1])
	_build_mira(wood)


func _build_house(node: Node3D, wood: Color) -> void:
	var wall := Color(0.8, 0.72, 0.58)
	var house := Vox.new(0.25)
	house.box(Vector3(0, 1.1, 0), Vector3(4, 2.25, 3.0), wall)
	for x: float in [-1.875, 1.875]:
		for z: float in [-1.375, 1.375]:
			house.box(Vector3(x, 1.1, z), Vector3(0.25, 2.25, 0.25), wood)
	for step in 5:
		house.box(Vector3(0, 2.375 + step * 0.25, 0), Vector3(4.5, 0.25, 3.75 - step * 0.75),
				Color(0.6, 0.26, 0.2).lightened(step % 2 * 0.08))
	house.box(Vector3(1.25, 3.25, 0.5), Vector3(0.5, 1.0, 0.5), Color(0.45, 0.42, 0.42))
	house.box(Vector3(0, 0.75, -1.5), Vector3(0.75, 1.5, 0.25), wood.darkened(0.25))
	house.place(node)
	Vox.new(0.25, 0.8).box(Vector3(1.25, 1.25, -1.5), Vector3(0.5, 0.5, 0.25), Color(1, 0.85, 0.45)) \
			.box(Vector3(-1.25, 1.25, -1.5), Vector3(0.5, 0.5, 0.25), Color(1, 0.85, 0.45)).place(node, Vector3(0, 0, -0.03))


func _build_mira(wood: Color) -> void:
	var mira := Node3D.new()
	mira.position = MIRA
	mira.rotation.y = PI / 2.0
	$Scenery.add_child(mira)
	var robe := Color(0.5, 0.32, 0.6)
	var skin := Color(0.9, 0.72, 0.58)
	var hair := Color(0.86, 0.86, 0.9)
	var body := Vox.new(0.1)
	body.box(Vector3(0, 0.2, 0), Vector3(0.8, 0.4, 0.6), robe.darkened(0.1))
	body.box(Vector3(0, 0.7, 0), Vector3(0.6, 0.6, 0.4), robe)
	body.box(Vector3(0, 1.25, 0), Vector3(0.6, 0.5, 0.6), skin)
	body.box(Vector3(0, 1.55, 0), Vector3(0.6, 0.1, 0.6), hair)
	body.box(Vector3(0, 1.2, 0.3), Vector3(0.6, 0.6, 0.2), hair)
	for x: float in [-0.15, 0.15]:
		body.box(Vector3(x, 1.25, -0.25), Vector3(0.1, 0.1, 0.1), Color(0.12, 0.1, 0.12))
	body.box(Vector3(0.45, 0.85, -0.1), Vector3(0.1, 1.7, 0.1), wood)
	body.place(mira)
	Vox.new(0.1, 1.5).box(Vector3(0.45, 1.8, -0.1), Vector3(0.3, 0.3, 0.3), Color(0.5, 0.9, 1.0)).place(mira)
	_collider(_cylinder_shape(0.4), MIRA)


func _build_ruin() -> void:
	var stone := Color(0.52, 0.52, 0.57)
	var moss := Color(0.33, 0.45, 0.28)
	var walls := [
		[Vector3(-7, 0, -18), Vector3(10, 2.0, 1)], [Vector3(7, 0, -18), Vector3(10, 2.0, 1)],
		[Vector3(-12, 0, -28.5), Vector3(1, 2.0, 20)], [Vector3(12, 0, -28.5), Vector3(1, 2.0, 20)],
		[Vector3(0, 0, -38.5), Vector3(25, 2.0, 1)],
	]
	for wall: Array in walls:
		var size: Vector3 = wall[1]
		var block := Vox.new(0.5).box(Vector3(0, size.y / 2.0, 0), size, stone)
		var along_x := size.x > size.z
		var length := size.x if along_x else size.z
		for i in int(length / 1.5):
			var at := -length / 2.0 + 0.75 + i * 1.5
			block.box(Vector3(at if along_x else 0.0, size.y + 0.25, 0.0 if along_x else at),
					Vector3(0.5 if along_x else 1.0, 0.5, 1.0 if along_x else 0.5),
					moss if i % 4 == 1 else stone.lightened(0.08))
		block.place($Scenery, wall[0])
		_collider(_box_shape(size + Vector3.UP * 2.0), wall[0] + Vector3.UP * 2.0)
	for pos: Vector3 in [Vector3(-7, 0, -24), Vector3(7, 0, -24), Vector3(-7, 0, -34), Vector3(7, 0, -34)]:
		Vox.new(0.25).box(Vector3(0, 0.25, 0), Vector3(1.5, 0.5, 1.5), stone) \
				.box(Vector3(0, 1.5, 0), Vector3(1.0, 2.0, 1.0), stone.lightened(0.15)) \
				.box(Vector3(0, 2.625, 0), Vector3(1.5, 0.25, 1.5), stone).place($Scenery, pos)
		_collider(_cylinder_shape(0.6), pos)
	_gate = StaticBody3D.new()
	_gate.position = GATE
	$Scenery.add_child(_gate)
	var shape := CollisionShape3D.new()
	shape.shape = _box_shape(Vector3(4, 4, 0.8))
	shape.position.y = 2.0
	_gate.add_child(shape)
	var bars := Vox.new(0.2, 0.8)
	for i in 5:
		bars.box(Vector3(-1.6 + i * 0.8, 1.2, 0), Vector3(0.2, 2.4, 0.2), Color(0.3, 0.7, 0.95))
	bars.place(_gate)
	Vox.new(0.2).box(Vector3(0, 2.3, 0), Vector3(4, 0.2, 0.4), stone.darkened(0.3)).place(_gate)


func _build_shards() -> void:
	var blue := Color(0.4, 0.85, 1)
	for pos in SHARDS:
		var shard := Node3D.new()
		shard.position = pos
		$Scenery.add_child(shard)
		var gem := Vox.new(0.1, 1.8)
		for layer: Array in [[0.55, 0.2], [0.75, 0.4], [0.95, 0.6], [1.15, 0.4], [1.35, 0.2]]:
			gem.box(Vector3(0, layer[0], 0), Vector3(layer[1], 0.2, layer[1]), blue)
		gem.place(shard)
		Vox.new(0.4).box(Vector3(0, 7.8, 0), Vector3(0.4, 12.0, 0.4), Color(0.5, 0.9, 1, 0.2)).place(shard)
		_shard_nodes.append(shard)


func _build_chests() -> void:
	var wood := Color(0.5, 0.32, 0.16)
	var gold := Color(0.95, 0.75, 0.25)
	for chest: Array in CHESTS:
		var node := Node3D.new()
		node.position = chest[0]
		$Scenery.add_child(node)
		var base := Vox.new(0.1).box(Vector3(0, 0.25, 0), Vector3(1.0, 0.5, 0.6), wood)
		for x: float in [-0.35, 0.35]:
			base.box(Vector3(x, 0.25, 0), Vector3(0.1, 0.5, 0.6), gold)
		base.place(node)
		# Der Deckel dreht sich um seine Hinterkante.
		var lid := Node3D.new()
		lid.position = Vector3(0, 0.5, -0.3)
		node.add_child(lid)
		var top := Vox.new(0.1).box(Vector3(0, 0.1, 0.3), Vector3(1.0, 0.2, 0.6), wood.lightened(0.12))
		for x: float in [-0.35, 0.35]:
			top.box(Vector3(x, 0.1, 0.3), Vector3(0.1, 0.2, 0.6), gold)
		top.box(Vector3(0, 0.1, 0.6), Vector3(0.2, 0.2, 0.1), Items.RARITY_COLORS[chest[1]])
		top.place(lid)
		_chest_lids.append(lid)
		_collider(_box_shape(Vector3(1.0, 2, 0.6)), chest[0] + Vector3.UP)


func _build_trees(rng: RandomNumberGenerator) -> void:
	var trees: Array[Array] = [[], [], []]
	var spots: Array[Vector3] = []
	for i in 900:
		var pos := Vector3(rng.randf_range(-HALF, HALF), 0, rng.randf_range(-HALF, HALF))
		var zone := _zone(pos)
		var border := maxf(absf(pos.x), absf(pos.z)) > HALF - 3.0
		var chance := 0.95 if border else (0.6 if zone == "forest" else (0.25 if zone == "swamp" else 0.12))
		# Immer würfeln, damit die Reihenfolge gleich bleibt.
		var keep := rng.randf() < chance
		var scale_factor := rng.randf_range(0.8, 1.25)
		if not keep or zone == "ruin" or (zone == "graveyard" and not border) or not _is_free(pos, 2.4, spots, 2.2):
			continue
		spots.append(pos)
		trees[0 if scale_factor < 0.95 else (1 if scale_factor < 1.1 else 2)].append(Transform3D(Basis.IDENTITY, pos))
		_collider(_cylinder_shape(0.35), pos)
	for size in 3:
		var transforms: Array[Transform3D] = []
		transforms.assign(trees[size])
		_scatter(_tree_mesh(size), transforms)


func _tree_mesh(size: int) -> ArrayMesh:
	var tree := Vox.new(0.25)
	var leaves := Color(0.18, 0.42, 0.21).lightened(size * 0.03)
	tree.box(Vector3(0, 0.375, 0), Vector3(0.5, 0.75, 0.5), Color(0.4, 0.27, 0.16))
	var widths: Array = [[1.5, 1.0, 0.5], [2.0, 1.5, 1.0, 0.5], [2.0, 2.0, 1.5, 1.0, 0.5]][size]
	for i in widths.size():
		var width: float = widths[i]
		var color := leaves.lightened(i * 0.04)
		var y := 1.0 + i * 0.5
		tree.box(Vector3(0, y, 0), Vector3(width, 0.5, maxf(0.5, width - 0.5)), color)
		tree.box(Vector3(0, y, 0), Vector3(maxf(0.5, width - 0.5), 0.5, width), color)
	return tree.mesh()


func _build_graves(rng: RandomNumberGenerator) -> void:
	var graves: Array[Transform3D] = []
	var spots: Array[Vector3] = []
	for i in 80:
		var pos := Vector3(rng.randf_range(18, 40), 0, rng.randf_range(-11, 11)).round()
		var tilt := rng.randf_range(-0.15, 0.15)
		if _zone(pos) == "graveyard" and _is_free(pos, 1.8, spots, 2.5):
			spots.append(pos)
			graves.append(Transform3D(Basis.IDENTITY, pos + Vector3(0, 0, tilt)))
			_collider(_box_shape(Vector3(0.7, 2, 0.3)), pos + Vector3.UP)
	var stone := Color(0.55, 0.57, 0.6)
	var grave := Vox.new(0.15).box(Vector3(0, 0.38, 0), Vector3(0.75, 0.75, 0.3), stone) \
			.box(Vector3(0, 0.82, 0), Vector3(0.45, 0.15, 0.3), stone) \
			.box(Vector3(0, 0.08, -0.6), Vector3(0.6, 0.15, 0.9), Color(0.32, 0.27, 0.22))
	_scatter(grave.mesh(), graves)


func _is_free(pos: Vector3, path_gap: float, spots: Array[Vector3], gap: float) -> bool:
	if _path_distance(pos) < path_gap or pos.distance_to(FIRE) < 11.0:
		return false
	for spawn: Array in SPAWNS:
		if pos.distance_to(spawn[1]) < 1.6:
			return false
	for chest: Array in CHESTS:
		if pos.distance_to(chest[0]) < 2.5:
			return false
	for spot in spots:
		if pos.distance_to(spot) < gap:
			return false
	return true


func _scatter(mesh: Mesh, transforms: Array[Transform3D]) -> void:
	var multi := MultiMesh.new()
	multi.transform_format = MultiMesh.TRANSFORM_3D
	multi.mesh = mesh
	multi.instance_count = transforms.size()
	for i in transforms.size():
		multi.set_instance_transform(i, transforms[i])
	var node := MultiMeshInstance3D.new()
	node.multimesh = multi
	$Scenery.add_child(node)


func _collider(shape: Shape3D, pos: Vector3, yaw := 0.0) -> void:
	var body := StaticBody3D.new()
	var node := CollisionShape3D.new()
	node.shape = shape
	body.add_child(node)
	body.position = pos
	body.rotation.y = yaw
	$Scenery.add_child(body)


func _box_shape(size: Vector3) -> BoxShape3D:
	var shape := BoxShape3D.new()
	shape.size = size
	return shape


func _cylinder_shape(radius: float) -> CylinderShape3D:
	var shape := CylinderShape3D.new()
	shape.radius = radius
	shape.height = 4.0
	return shape
