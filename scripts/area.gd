class_name Area
extends Node3D
## Flächenwirkung einer Fähigkeit. Zeigt sich überall gleich, Schaden rechnet nur der Host.

var radius := 3.0
var color := Color.WHITE
var damage := 0.0
var delay := 0.0
var ticks := 1
var stun := 0.0
var slow := 0.0
var world: World
var _age := 0.0
var _done := 0
var _disc: MeshInstance3D


func _ready() -> void:
	_disc = Vox.new(0.25).cone(Vector3.ZERO, radius, radius, 0.25, Color(color, 0.35)).place(self)
	_disc.scale.y = 0.2
	_disc.position.y = 0.03


func _physics_process(delta: float) -> void:
	_age += delta
	var next := delay + _done * 0.45
	if _done < ticks and _age >= next:
		_done += 1
		_burst()
		if world.hosting:
			for enemy: Enemy in get_tree().get_nodes_in_group("enemies"):
				var to := enemy.position - position
				if to.length() <= radius + enemy.radius():
					enemy.apply_effects(stun, slow)
					enemy.take_damage(damage, to.normalized())
	if _done >= ticks and _age > delay + (ticks - 1) * 0.45 + 0.35:
		queue_free()


## Kurz hochfliegende Würfel.
func _burst() -> void:
	var cube := Vox.new(0.18, 1.5).box(Vector3.ZERO, Vector3(0.18, 0.18, 0.18), color).mesh()
	for i in int(radius * 5.0):
		var node := MeshInstance3D.new()
		node.mesh = cube
		var angle := randf() * TAU
		var reach := sqrt(randf()) * radius
		node.position = Vector3(cos(angle) * reach, 0.2, sin(angle) * reach)
		add_child(node)
		var tween := node.create_tween()
		tween.tween_property(node, "position:y", randf_range(0.8, 1.8), 0.3).set_ease(Tween.EASE_OUT)
		tween.tween_property(node, "scale", Vector3.ZERO, 0.1)
		tween.tween_callback(node.queue_free)
