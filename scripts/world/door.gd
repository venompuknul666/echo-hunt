extends AnimatableBody3D
# Hinged door. Hinge is at the node origin, the leaf extends along local +X.
# Interactable contract (group "interactable"): get_prompt() and interact(by).
@export var width := 1.0
@export var open_angle := 90.0
var is_open := false
var _closed_yaw := 0.0
var _tween: Tween

func _ready() -> void:
	add_to_group("interactable")
	_closed_yaw = rotation.y
	var size := Vector3(width, 2.05, 0.04)
	var mesh := BoxMesh.new()
	mesh.size = size
	var mat := StandardMaterial3D.new()
	mat.albedo_color = Color(0.2, 0.14, 0.09)
	mat.roughness = 1.0
	mesh.material = mat
	var mi := MeshInstance3D.new()
	mi.mesh = mesh
	mi.position = Vector3(width * 0.5, size.y * 0.5, 0)
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(mi)
	var shape := BoxShape3D.new()
	shape.size = size
	var cs := CollisionShape3D.new()
	cs.shape = shape
	cs.position = mi.position
	add_child(cs)

func get_prompt() -> String:
	return "Close door" if is_open else "Open door"

func interact(_by: Node) -> void:
	set_open(not is_open)

func set_open(value: bool) -> void:
	if value == is_open or (_tween and _tween.is_running()):
		return
	is_open = value
	_tween = create_tween().set_process_mode(Tween.TWEEN_PROCESS_PHYSICS).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	_tween.tween_property(self, "rotation:y", _closed_yaw + (deg_to_rad(open_angle) if value else 0.0), 0.5)
