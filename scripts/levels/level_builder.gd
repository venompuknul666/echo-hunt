extends RefCounted
# Procedural graybox helpers shared by all levels.
#
# Visual boxes are merged into one mesh per material (few draw calls on weak
# phones). Collision is built from simple BoxShape3D nodes.
# Call finish() once, after everything has been added.

const WALL_H := 2.8
const WALL_T := 0.2
const DOOR_H := 2.1
const BASEBOARD := Color(0.13, 0.10, 0.08)
const DOOR_FRAME := Color(0.19, 0.13, 0.09)

var root: Node3D
var structure: StaticBody3D # walls, floor and ceiling collision
var _surfaces := {}         # material key -> {st, color, emission}

func _init(p_root: Node3D) -> void:
	root = p_root
	structure = StaticBody3D.new()
	structure.name = "Structure"
	root.add_child(structure)

# ---------------------------------------------------------------- primitives

static func _euler(deg: Vector3) -> Vector3:
	return Vector3(deg_to_rad(deg.x), deg_to_rad(deg.y), deg_to_rad(deg.z))

func vis(center: Vector3, size: Vector3, color: Color, rot_deg := Vector3.ZERO,
		emission := 0.0, parent := Transform3D.IDENTITY) -> void:
	var key := "%s_%s" % [color.to_html(true), emission]
	if not _surfaces.has(key):
		var st := SurfaceTool.new()
		st.begin(Mesh.PRIMITIVE_TRIANGLES)
		_surfaces[key] = {"st": st, "color": color, "emission": emission}
	var box := BoxMesh.new()
	box.size = size
	var local := Transform3D(Basis.from_euler(_euler(rot_deg)), center)
	_surfaces[key]["st"].append_from(box, 0, parent * local)

func solid(center: Vector3, size: Vector3, rot_deg := Vector3.ZERO,
		body: StaticBody3D = null) -> void:
	var shape := BoxShape3D.new()
	shape.size = size
	var cs := CollisionShape3D.new()
	cs.shape = shape
	cs.transform = Transform3D(Basis.from_euler(_euler(rot_deg)), center)
	(body if body else structure).add_child(cs)

## Visible and solid box in level coordinates.
func box(center: Vector3, size: Vector3, color: Color) -> void:
	vis(center, size, color)
	solid(center, size)

# ----------------------------------------------------------------- furniture

func new_furniture(node_name: String, pos: Vector3, yaw_deg := 0.0,
		body: StaticBody3D = null) -> StaticBody3D:
	var f := body if body else StaticBody3D.new()
	f.name = node_name
	f.position = pos
	f.rotation.y = deg_to_rad(yaw_deg)
	root.add_child(f)
	return f

## One part of a piece of furniture, in the furniture's local space.
func part(f: StaticBody3D, local_center: Vector3, size: Vector3, color: Color,
		collide := true, rot_deg := Vector3.ZERO, emission := 0.0) -> void:
	vis(local_center, size, color, rot_deg, emission, f.transform)
	if collide:
		solid(local_center, size, rot_deg, f)

# --------------------------------------------------------------------- walls

## A wall with doorways. horizontal: runs along X at z = fixed; otherwise
## along Z at x = fixed. gaps: Array of Vector2(center, width).
func wall(horizontal: bool, fixed: float, a: float, b: float, gaps: Array, color: Color) -> void:
	var sorted := gaps.duplicate()
	sorted.sort_custom(func(p: Vector2, q: Vector2) -> bool: return p.x < q.x)
	var cursor := a - WALL_T * 0.5
	for g: Vector2 in sorted:
		var s := g.x - g.y * 0.5
		var e := g.x + g.y * 0.5
		_segment(horizontal, fixed, cursor, s, 0.0, WALL_H, color, true)
		_segment(horizontal, fixed, s, e, DOOR_H, WALL_H, color, false) # lintel
		_door_frame(horizontal, fixed, s, e)
		cursor = e
	_segment(horizontal, fixed, cursor, b + WALL_T * 0.5, 0.0, WALL_H, color, true)

func _pos(horizontal: bool, fixed: float, along: float, y: float) -> Vector3:
	return Vector3(along, y, fixed) if horizontal else Vector3(fixed, y, along)

func _size(horizontal: bool, length: float, h: float, thick: float) -> Vector3:
	return Vector3(length, h, thick) if horizontal else Vector3(thick, h, length)

func _segment(horizontal: bool, fixed: float, s: float, e: float, y0: float, y1: float,
		color: Color, baseboard: bool) -> void:
	var length := e - s
	if length < 0.01:
		return
	var mid := (s + e) * 0.5
	var yc := (y0 + y1) * 0.5
	var sz := _size(horizontal, length, y1 - y0, WALL_T)
	var c := _pos(horizontal, fixed, mid, yc)
	vis(c, sz, color)
	solid(c, sz)
	if baseboard:
		for side in [-1.0, 1.0]:
			var off: float = side * (WALL_T * 0.5 + 0.02)
			vis(_pos(horizontal, fixed + off, mid, 0.07),
				_size(horizontal, length, 0.14, 0.04), BASEBOARD)

func _door_frame(horizontal: bool, fixed: float, s: float, e: float) -> void:
	var t := WALL_T + 0.06
	for edge in [s, e]:
		vis(_pos(horizontal, fixed, edge, DOOR_H * 0.5), _size(horizontal, 0.08, DOOR_H, t), DOOR_FRAME)
	vis(_pos(horizontal, fixed, (s + e) * 0.5, DOOR_H - 0.04),
		_size(horizontal, e - s + 0.08, 0.08, t), DOOR_FRAME)

# ------------------------------------------------------------ floors/ceilings

## rect = Rect2(x, z, width, depth). Planks run along Z, alternating colors.
func floor_planks(rect: Rect2, a: Color, b: Color, strip: float) -> void:
	var x := rect.position.x
	var i := 0
	while x < rect.end.x - 0.001:
		var w := minf(strip, rect.end.x - x)
		vis(Vector3(x + w * 0.5, -0.05, rect.position.y + rect.size.y * 0.5),
			Vector3(w, 0.1, rect.size.y), a if i % 2 == 0 else b)
		x += w
		i += 1

func floor_tiles(rect: Rect2, base: Color, grout: Color, step: float) -> void:
	vis(Vector3(rect.position.x + rect.size.x * 0.5, -0.05, rect.position.y + rect.size.y * 0.5),
		Vector3(rect.size.x, 0.1, rect.size.y), base)
	var x := rect.position.x + step
	while x < rect.end.x - 0.05:
		vis(Vector3(x, 0.004, rect.position.y + rect.size.y * 0.5), Vector3(0.03, 0.008, rect.size.y), grout)
		x += step
	var z := rect.position.y + step
	while z < rect.end.y - 0.05:
		vis(Vector3(rect.position.x + rect.size.x * 0.5, 0.004, z), Vector3(rect.size.x, 0.008, 0.03), grout)
		z += step

func ceiling(rect: Rect2, color: Color) -> void:
	vis(Vector3(rect.position.x + rect.size.x * 0.5, WALL_H + 0.05, rect.position.y + rect.size.y * 0.5),
		Vector3(rect.size.x, 0.1, rect.size.y), color)

## Invisible solid slabs under the floor and over the ceiling (single shapes:
## no seams for the player to catch on).
func floor_and_ceiling_collision(rect: Rect2) -> void:
	var c := Vector2(rect.position.x + rect.size.x * 0.5, rect.position.y + rect.size.y * 0.5)
	solid(Vector3(c.x, -0.25, c.y), Vector3(rect.size.x, 0.5, rect.size.y))
	solid(Vector3(c.x, WALL_H + 0.25, c.y), Vector3(rect.size.x, 0.5, rect.size.y))

# -------------------------------------------------------------------- output

## Creates the merged MeshInstance3D nodes. Call once at the end.
func finish() -> void:
	for key: String in _surfaces:
		var entry: Dictionary = _surfaces[key]
		var mat := StandardMaterial3D.new()
		mat.albedo_color = entry["color"]
		mat.roughness = 1.0
		if entry["emission"] > 0.0:
			mat.emission_enabled = true
			mat.emission = entry["color"]
			mat.emission_energy_multiplier = entry["emission"]
		var mesh: ArrayMesh = entry["st"].commit()
		mesh.surface_set_material(0, mat)
		var mi := MeshInstance3D.new()
		mi.name = "Mesh_" + key
		mi.mesh = mesh
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		root.add_child(mi)
	_surfaces.clear()
