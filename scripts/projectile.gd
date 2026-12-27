class_name Projectile
extends Node3D
## Fliegt überall gleich, Treffer zählt nur der Host.

const SPEED := 13.0
const LIFETIME := 1.4

var dir := Vector3.FORWARD
var damage := 10.0
var world: World
var _age := 0.0


func _ready() -> void:
	Vox.new(0.1, 3.0).ball(Vector3.ZERO, 0.24, Color(1, 0.55, 0.15)).place(self, Vector3(0, 0.8, 0))
	var light := OmniLight3D.new()
	light.light_color = Color(1, 0.6, 0.25)
	light.omni_range = 4.0
	light.position.y = 1.0
	add_child(light)


func _physics_process(delta: float) -> void:
	var from := position
	position += dir * SPEED * delta
	_age += delta
	if not world.hosting:
		return
	for enemy: Enemy in get_tree().get_nodes_in_group("enemies"):
		if enemy.position.distance_to(position) < enemy.radius() + 0.35:
			enemy.take_damage(damage, dir)
			queue_free()
			return
	var up := Vector3.UP * 0.8
	var query := PhysicsRayQueryParameters3D.create(from + up, position + up, 1)
	if _age > LIFETIME or not get_world_3d().direct_space_state.intersect_ray(query).is_empty():
		queue_free()
