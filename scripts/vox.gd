class_name Vox
extends RefCounted
## Sammelt Würfel in einem Raster und baut daraus ein einziges Mesh.

const FACES := [
	[Vector3i(1, 0, 0), Vector3(1, 0, 0), Vector3(0, 1, 0), Vector3(0, 0, 1)],
	[Vector3i(-1, 0, 0), Vector3(0, 0, 0), Vector3(0, 0, 1), Vector3(0, 1, 0)],
	[Vector3i(0, 1, 0), Vector3(0, 1, 0), Vector3(0, 0, 1), Vector3(1, 0, 0)],
	[Vector3i(0, -1, 0), Vector3(0, 0, 0), Vector3(1, 0, 0), Vector3(0, 0, 1)],
	[Vector3i(0, 0, 1), Vector3(0, 0, 1), Vector3(1, 0, 0), Vector3(0, 1, 0)],
	[Vector3i(0, 0, -1), Vector3(0, 0, 0), Vector3(0, 1, 0), Vector3(1, 0, 0)],
]

static var _materials := {}

var unit: float
var glow: float
var _cells := {}
var _clear := false


func _init(cube_size := 0.1, glow_strength := 0.0) -> void:
	unit = cube_size
	glow = glow_strength


## Jede Kante ist mindestens einen Würfel dick.
func box(center: Vector3, size: Vector3, color: Color) -> Vox:
	var from := Vector3i(((center - size / 2.0) / unit).round())
	var to := Vector3i(((center + size / 2.0) / unit).round()).max(from + Vector3i.ONE)
	for x in range(from.x, to.x):
		for y in range(from.y, to.y):
			for z in range(from.z, to.z):
				_fill(Vector3i(x, y, z), color)
	return self


func ball(center: Vector3, radius: float, color: Color, height_scale := 1.0) -> Vox:
	var reach := Vector3i.ONE * ceili(radius / unit)
	var middle := Vector3i((center / unit).round())
	for x in range(middle.x - reach.x, middle.x + reach.x):
		for y in range(middle.y - reach.y, middle.y + reach.y):
			for z in range(middle.z - reach.z, middle.z + reach.z):
				var offset := (Vector3(x, y, z) + Vector3.ONE * 0.5) * unit - center
				offset.y /= height_scale
				if offset.length() <= radius:
					_fill(Vector3i(x, y, z), color)
	return self


## Stehender Kegel oder Säule, "base" ist die Mitte der Unterseite.
func cone(base: Vector3, bottom: float, top: float, height: float, color: Color) -> Vox:
	var layers := maxi(1, roundi(height / unit))
	var floor_y := roundi(base.y / unit)
	var reach := ceili(maxf(bottom, top) / unit)
	var mid_x := roundi(base.x / unit)
	var mid_z := roundi(base.z / unit)
	for layer in layers:
		var radius := maxf(unit * 0.75, lerpf(bottom, top, (layer + 0.5) / layers))
		for x in range(mid_x - reach, mid_x + reach):
			for z in range(mid_z - reach, mid_z + reach):
				if Vector2((x + 0.5) * unit - base.x, (z + 0.5) * unit - base.z).length() <= radius:
					_fill(Vector3i(x, floor_y + layer, z), color)
	return self


func place(parent: Node3D, pos := Vector3.ZERO) -> MeshInstance3D:
	var node := MeshInstance3D.new()
	node.mesh = mesh()
	node.position = pos
	if _clear:
		node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(node)
	return node


## Nur sichtbare Außenflächen werden erzeugt.
func mesh() -> ArrayMesh:
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	for cell: Vector3i in _cells:
		for face: Array in FACES:
			if _cells.has(cell + face[0]):
				continue
			quad(tool, Vector3(face[0]), (Vector3(cell) + face[1]) * unit,
					face[2] * unit, face[3] * unit, _cells[cell])
	tool.set_material(material(glow, _clear))
	return tool.commit()


static func quad(tool: SurfaceTool, normal: Vector3, corner: Vector3, u: Vector3, v: Vector3, color: Color) -> void:
	var points: Array[Vector3] = [corner, corner + u, corner + u + v, corner + v]
	for i: int in [0, 2, 1, 0, 3, 2]:
		tool.set_normal(normal)
		tool.set_color(color)
		tool.add_vertex(points[i])


static func material(glow_strength := 0.0, clear := false) -> StandardMaterial3D:
	var key := "%s|%s" % [glow_strength, clear]
	if not _materials.has(key):
		var m := StandardMaterial3D.new()
		m.vertex_color_use_as_albedo = true
		m.vertex_color_is_srgb = true
		m.roughness = 0.9
		if clear:
			m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
			m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		elif glow_strength > 0.0:
			# Leuchtende Würfel zeigen ihre Farbe unabhängig vom Licht.
			m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		_materials[key] = m
	return _materials[key]


## Leichte Helligkeitsunterschiede, damit man die einzelnen Würfel erkennt.
func _fill(cell: Vector3i, color: Color) -> void:
	if color.a < 1.0:
		_clear = true
		_cells[cell] = color
		return
	var shade := (posmod(cell.x * 73 + cell.y * 179 + cell.z * 283, 7) - 3) * 0.018
	_cells[cell] = color.lightened(shade) if shade > 0.0 else color.darkened(-shade)
