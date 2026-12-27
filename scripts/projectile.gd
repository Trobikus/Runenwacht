class_name Projectile
extends Node3D
## Fliegt überall gleich, Treffer zählt nur der Host.

const STYLES := {"fire": 13.0, "bolt": 14.0, "arrow": 19.0}

var dir := Vector3.FORWARD
var style := "fire"
var damage := 10.0
var lifetime := 1.4
var pierce := false
var world: World
var _age := 0.0
var _hit: Array[Enemy] = []


func _ready() -> void:
	rotation.y = atan2(-dir.x, -dir.z)
	if style == "arrow":
		Vox.new(0.06).box(Vector3(0, 0.8, 0), Vector3(0.06, 0.06, 0.66), Color(0.6, 0.42, 0.24)) \
				.box(Vector3(0, 0.8, -0.39), Vector3(0.12, 0.12, 0.12), Color(0.85, 0.9, 0.95)) \
				.box(Vector3(0, 0.8, 0.36), Vector3(0.18, 0.06, 0.12), Color(0.9, 0.3, 0.3)).place(self)
		return
	var color := Color(1, 0.55, 0.15) if style == "fire" else Color(0.55, 0.65, 1.0)
	Vox.new(0.08, 3.0).ball(Vector3.ZERO, 0.24 if style == "fire" else 0.16, color).place(self, Vector3(0, 0.8, 0))
	var light := OmniLight3D.new()
	light.light_color = color
	light.omni_range = 4.0
	light.position.y = 1.0
	add_child(light)


func _physics_process(delta: float) -> void:
	var from := position
	position += dir * float(STYLES[style]) * delta
	_age += delta
	if not world.hosting:
		return
	for enemy: Enemy in get_tree().get_nodes_in_group("enemies"):
		if enemy not in _hit and enemy.position.distance_to(position) < enemy.radius() + 0.35:
			_hit.append(enemy)
			enemy.take_damage(damage, dir)
			if not pierce:
				queue_free()
				return
	var up := Vector3.UP * 0.8
	var query := PhysicsRayQueryParameters3D.create(from + up, position + up, 1)
	if _age > lifetime or not get_world_3d().direct_space_state.intersect_ray(query).is_empty():
		queue_free()
