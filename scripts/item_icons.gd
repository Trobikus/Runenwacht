class_name ItemIcons
extends Node
## Rendert aus den Voxel-Modellen die Bilder fürs Inventar.

var _cache := {}
var _doll: SubViewport
var _doll_key := ""


func icon(id: String) -> Texture2D:
	if not _cache.has(id):
		var model := Node3D.new()
		Items.build(model, id, Color(0.25, 0.45, 0.8))
		var slot := Items.slot_of(id)
		var from := Vector3(0.45, 0.35, -1.0)
		if slot == "weapon":
			model.rotation = Vector3(PI / 2.0, 0, -PI / 4.0)
			from = Vector3(0, 0, -1)
		elif slot == "cape":
			from = Vector3(0.3, 0.25, 1.0)
		var box := Items.bounds(model)
		var viewport := _viewport(Vector2i(96, 96))
		viewport.add_child(model)
		var size: float = maxf(box.size.length() * (0.8 if slot == "weapon" else 0.95), 0.25)
		_camera(viewport, model.transform * box.get_center(), from, size)
		_cache[id] = viewport
	return _cache[id].get_texture()


## Die eigene Figur mit allem, was sie gerade trägt.
func doll(gear: PackedStringArray, color: Color) -> Texture2D:
	var key := ",".join(gear) + color.to_html()
	if key != _doll_key:
		_doll_key = key
		if _doll != null:
			_doll.queue_free()
		_doll = _viewport(Vector2i(264, 400))
		var model := Node3D.new()
		_doll.add_child(model)
		Items.build_body(model)
		var hand := Node3D.new()
		hand.position = Vector3(0.48, 0.65, -0.1)
		hand.rotation.x = -0.75
		model.add_child(hand)
		for i in gear.size():
			if Items.exists(gear[i]):
				Items.build(hand if i == 0 else model, gear[i], color, Items.SLOTS[i] == "ring2")
		_camera(_doll, Vector3(0, 1.05, 0), Vector3(-0.3, 0.25, -1.0), 2.5)
	return _doll.get_texture()


func _viewport(size: Vector2i) -> SubViewport:
	var viewport := SubViewport.new()
	viewport.size = size
	viewport.own_world_3d = true
	viewport.transparent_bg = true
	viewport.msaa_3d = Viewport.MSAA_4X
	viewport.render_target_update_mode = SubViewport.UPDATE_ONCE
	add_child(viewport)
	var environment := Environment.new()
	environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	environment.ambient_light_color = Color(0.8, 0.82, 0.9)
	environment.ambient_light_energy = 0.6
	var holder := WorldEnvironment.new()
	holder.environment = environment
	viewport.add_child(holder)
	var sun := DirectionalLight3D.new()
	sun.rotation = Vector3(-0.7, PI - 0.5, 0)
	sun.light_energy = 0.8
	viewport.add_child(sun)
	return viewport


func _camera(viewport: SubViewport, target: Vector3, from: Vector3, size: float) -> void:
	var camera := Camera3D.new()
	camera.projection = Camera3D.PROJECTION_ORTHOGONAL
	camera.size = size
	viewport.add_child(camera)
	camera.look_at_from_position(target + from.normalized() * 6.0, target)
