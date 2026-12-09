extends StaticBody3D
class_name HidingSpot
# Wardrobe-like hiding spot; its front faces local +X. One occupant at a time.
@export var size := Vector3(0.6, 2.1, 1.2)
var occupant: Node
var doors_open := false
var _busy := false
var _leaves: Array[Node3D] = []

func _ready() -> void:
	add_to_group("interactable")
	add_to_group("hiding_spot")
	var mat := StandardMaterial3D.new()
	mat.albedo_color = Color(0.17, 0.12, 0.08)
	mat.roughness = 1.0
	for side in [-1.0, 1.0]:
		var pivot := Node3D.new()
		pivot.position = Vector3(size.x * 0.5 + 0.025, 0, side * size.z * 0.5)
		pivot.set_meta("dir", -side)
		pivot.add_child(_box(Vector3(0.03, size.y - 0.15, size.z * 0.5), Vector3(0, size.y * 0.5, -side * size.z * 0.25), mat))
		add_child(pivot)
		_leaves.append(pivot)
	var inner := StandardMaterial3D.new()
	inner.albedo_color = Color(0.05, 0.035, 0.025)
	inner.cull_mode = BaseMaterial3D.CULL_FRONT
	add_child(_box(size - Vector3(0.04, 0.04, 0.04), Vector3(0, size.y * 0.5, 0), inner))

func _box(box_size: Vector3, pos: Vector3, mat: Material) -> MeshInstance3D:
	var mesh := BoxMesh.new()
	mesh.size = box_size
	mesh.material = mat
	var mi := MeshInstance3D.new()
	mi.mesh = mesh
	mi.position = pos
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return mi

func get_prompt() -> String:
	return "Exit" if occupant else "Hide"

func _find_exit(by: Node) -> Variant:
	for d in [size.x * 0.5 + 0.55, size.x * 0.5 + 0.85]:
		for z in [0.0, 0.7, -0.7]:
			var p := global_position + global_basis * Vector3(d, 0.05, z)
			if by.can_stand_at(p):
				return p
	return null

func look_yaw() -> float:
	var f := global_basis * Vector3.RIGHT
	return atan2(-f.x, -f.z)

func interact(by: Node) -> void:
	if _busy or (occupant and occupant != by):
		return
	_busy = true
	if occupant:
		await _swing(true).finished
		var p: Variant = _find_exit(by)
		if p == null:
			by.say("No room to exit")
		else:
			occupant = null
			by.leave_hiding(p)
	else:
		occupant = by
		by.hide_in(self)
		await _swing(true).finished
	await _swing(false).finished
	_busy = false

func _swing(open: bool) -> Tween:
	doors_open = open
	var t := create_tween().set_parallel().set_trans(Tween.TRANS_SINE)
	for l in _leaves:
		t.tween_property(l, "rotation:y", deg_to_rad(95.0) * l.get_meta("dir") if open else 0.0, 0.3)
	return t
