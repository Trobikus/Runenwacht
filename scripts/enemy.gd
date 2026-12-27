class_name Enemy
extends CharacterBody3D
## Gegner denken nur auf dem Host, beim Mitspieler werden sie nur dargestellt.

enum State { IDLE, CHASE, WINDUP, RECOVER }

const TYPES := {
	"slime": {"name": "Schleim", "hp": 30.0, "speed": 2.6, "damage": 8.0, "range": 1.4,
			"aggro": 7.0, "windup": 0.5, "recover": 0.9, "xp": 12, "radius": 0.45, "push": 0.7},
	"skeleton": {"name": "Skelett", "hp": 55.0, "speed": 3.3, "damage": 13.0, "range": 1.8,
			"aggro": 8.5, "windup": 0.55, "recover": 0.8, "xp": 22, "radius": 0.4, "push": 0.4},
	"golem": {"name": "Runengolem", "hp": 420.0, "speed": 2.1, "damage": 30.0, "range": 3.4,
			"aggro": 10.0, "windup": 1.0, "recover": 1.3, "xp": 150, "radius": 1.0, "push": 0.0},
}
const LEASH := 16.0

var type := "slime"
var home := Vector3.ZERO
var spawn_index := -1
var world: World

var sync_position := Vector3.ZERO
var sync_facing := 0.0
var hp := 1.0
var state := State.IDLE

var _timer := 0.0
var _stun := 0.0
var _slow := 0.0
var _wander_target := Vector3.ZERO
var _summoned := false
var _dead := false
var _anim := randf() * TAU
var _flash := 0.0
var _last_hp := 0.0
var _telegraph: MeshInstance3D

@onready var model: Node3D = $Model


func _ready() -> void:
	add_to_group("enemies")
	_wander_target = home
	_last_hp = hp
	var shape: CapsuleShape3D = $Shape.shape
	shape.radius = radius()
	shape.height = maxf(1.4, radius() * 2.0)
	_build_model()


func stats() -> Dictionary:
	return TYPES[type]


func radius() -> float:
	return stats().radius


func _physics_process(delta: float) -> void:
	if world.hosting:
		_think(delta)
		sync_position = position
		sync_facing = model.rotation.y
	else:
		if position.distance_to(sync_position) > 4.0:
			position = sync_position
		position = position.lerp(sync_position, minf(1.0, delta * 14.0))
		model.rotation.y = lerp_angle(model.rotation.y, sync_facing, minf(1.0, delta * 14.0))
	_animate(delta)


## Nur auf dem Host. Der Golem lässt sich nur halb so lange aufhalten.
func apply_effects(stun: float, slow: float) -> void:
	var share := 0.5 if type == "golem" else 1.0
	_stun = maxf(_stun, stun * share)
	_slow = maxf(_slow, slow * share)


func _think(delta: float) -> void:
	_slow -= delta
	if _stun > 0.0:
		_stun -= delta
		velocity = Vector3.ZERO
		return
	_timer -= delta * (0.6 if _slow > 0.0 else 1.0)
	var target := world.nearest_target(position)
	var distance := position.distance_to(target.position) if target != null else INF
	var move := Vector3.ZERO
	match state:
		State.IDLE:
			if distance < stats().aggro:
				state = State.CHASE
			elif position.distance_to(_wander_target) > 0.5 and _timer > 0.0:
				move = position.direction_to(_wander_target) * stats().speed * 0.45
			elif _timer <= -1.5:
				_timer = 4.0
				_wander_target = home + Vector3(randf_range(-2, 2), 0, randf_range(-2, 2))
		State.CHASE:
			if target == null or distance > stats().aggro * 2.0 or position.distance_to(home) > LEASH:
				state = State.IDLE
				_timer = 8.0
				_wander_target = home
				hp = stats().hp
			elif distance < stats().range * 0.85:
				state = State.WINDUP
				_timer = stats().windup
			else:
				move = position.direction_to(target.position) * stats().speed
		State.WINDUP:
			if _timer <= 0.0:
				_strike()
				state = State.RECOVER
				_timer = stats().recover
		State.RECOVER:
			if _timer <= 0.0:
				state = State.CHASE
	move.y = 0.0
	velocity = move * (0.5 if _slow > 0.0 else 1.0)
	if move.length() > 0.1:
		model.rotation.y = lerp_angle(model.rotation.y, atan2(-move.x, -move.z), minf(1.0, delta * 8.0))
	elif state == State.WINDUP and target != null:
		var to := target.position - position
		model.rotation.y = lerp_angle(model.rotation.y, atan2(-to.x, -to.z), minf(1.0, delta * 5.0))
	move_and_slide()
	position.y = 0.0


func _strike() -> void:
	for player: Player in get_tree().get_nodes_in_group("players"):
		if player.position.distance_to(position) <= stats().range:
			player.take_damage(stats().damage * randf_range(0.9, 1.1))


## Nur auf dem Host. Zu zweit halten Gegner mehr aus.
func take_damage(amount: float, dir: Vector3) -> void:
	if _dead:
		return
	amount /= 1.0 + 0.5 * (get_tree().get_nodes_in_group("players").size() - 1)
	hp -= amount
	world.show_text.rpc(position, str(roundi(amount)), Color(1, 1, 0.8))
	move_and_collide(dir * stats().push)
	position.y = 0.0
	if state == State.IDLE:
		state = State.CHASE
	if type == "golem" and not _summoned and hp < stats().hp * 0.5:
		_summoned = true
		for x: float in [-5.0, 5.0]:
			world.spawn_enemy("slime", home + Vector3(x, 0, 3), -1)
	if hp <= 0.0:
		_dead = true
		world.on_enemy_killed(self)
		queue_free()


# --- Aussehen ---

func _build_model() -> void:
	match type:
		"slime":
			var green := Color(0.35, 0.8, 0.4)
			Vox.new(0.1).box(Vector3(0, 0.25, 0), Vector3(1.0, 0.5, 0.8), green) \
					.box(Vector3(0, 0.25, 0), Vector3(0.8, 0.5, 1.0), green) \
					.box(Vector3(0, 0.6, 0), Vector3(0.6, 0.2, 0.6), green.lightened(0.15)).place(model)
			var eyes := Vox.new(0.1)
			for x: float in [-0.2, 0.2]:
				eyes.box(Vector3(x, 0.4, -0.52), Vector3(0.2, 0.2, 0.06), Color(0.08, 0.1, 0.1))
			eyes.place(model, Vector3(0, 0, -0.03))
		"skeleton":
			var bone := Color(0.88, 0.86, 0.76)
			var body := Vox.new(0.1)
			body.box(Vector3(0, 0.9, 0), Vector3(0.2, 0.6, 0.2), bone.darkened(0.3))
			for y: float in [0.85, 1.05]:
				body.box(Vector3(0, y, 0), Vector3(0.6, 0.1, 0.4), bone.darkened(0.1))
			body.box(Vector3(0, 0.6, 0), Vector3(0.4, 0.1, 0.2), bone)
			body.box(Vector3(0, 1.45, 0), Vector3(0.6, 0.5, 0.6), bone)
			for x: float in [-0.15, 0.15]:
				body.box(Vector3(x, 0.3, 0), Vector3(0.1, 0.6, 0.1), bone)
				body.box(Vector3(x * 2.3, 1.05, -0.25), Vector3(0.1, 0.1, 0.6), bone)
			body.place(model)
			var eyes := Vox.new(0.1, 2.0)
			for x: float in [-0.15, 0.15]:
				eyes.box(Vector3(x, 1.45, -0.3), Vector3(0.1, 0.1, 0.1), Color(1, 0.3, 0.2))
			eyes.place(model, Vector3(0, 0, -0.02))
		"golem":
			var stone := Color(0.45, 0.47, 0.54)
			var body := Vox.new(0.2)
			body.box(Vector3(0, 1.6, 0), Vector3(1.6, 1.4, 1.2), stone)
			body.box(Vector3(0, 2.6, 0), Vector3(0.8, 0.6, 0.8), stone.lightened(0.1))
			for x: float in [-1.0, 1.0]:
				body.box(Vector3(x * 1.2, 1.4, 0), Vector3(0.6, 1.6, 0.6), stone.darkened(0.15))
				body.box(Vector3(x * 1.2, 0.5, -0.2), Vector3(0.8, 0.4, 0.8), stone.darkened(0.05))
				body.box(Vector3(x * 0.5, 0.5, 0), Vector3(0.6, 1.0, 0.8), stone.darkened(0.25))
				body.box(Vector3(x * 0.8, 2.4, 0), Vector3(0.4, 0.2, 0.8), Color(0.3, 0.45, 0.25))
			body.place(model)
			var rune := Color(0.35, 0.85, 1.0)
			var glow := Vox.new(0.1, 1.5)
			glow.box(Vector3(0, 1.7, -0.65), Vector3(0.2, 0.6, 0.1), rune)
			glow.box(Vector3(0, 1.8, -0.65), Vector3(0.6, 0.2, 0.1), rune)
			for x: float in [-0.2, 0.2]:
				glow.box(Vector3(x, 2.65, -0.45), Vector3(0.2, 0.1, 0.1), rune)
			glow.place(model)
	var reach: float = stats().range
	_telegraph = Vox.new(0.2).cone(Vector3.ZERO, reach, reach, 0.2, Color(1, 0.2, 0.15, 0.28)).place(self)
	_telegraph.scale.y = 0.1
	_telegraph.position.y = 0.02
	_telegraph.visible = false


func _animate(delta: float) -> void:
	_anim += delta * (9.0 if state == State.CHASE else 3.0)
	_telegraph.visible = state == State.WINDUP
	if hp < _last_hp:
		_flash = 0.12
	_last_hp = hp
	_flash = maxf(0.0, _flash - delta)
	var squash := 1.0 + sin(_anim) * (0.1 if type == "slime" else 0.03)
	if state == State.WINDUP:
		squash = 1.2
	var size := 1.18 if _flash > 0.0 else 1.0
	model.scale = model.scale.lerp(Vector3(size / squash, size * squash, size / squash), minf(1.0, delta * 20.0))
