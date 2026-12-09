extends RigidBody3D
class_name Item
const LABELS := {"flashlight": "flashlight"}
@export var kind := "flashlight"
var taken := false

func _ready() -> void:
	add_to_group("interactable")
	collision_layer = 2
	collision_mask = 1
	_add_box(Vector3(0.05, 0.05, 0.2), Vector3.ZERO, Color(0.15, 0.15, 0.17), 0.0)
	_add_box(Vector3(0.08, 0.08, 0.04), Vector3(0, 0, -0.11), Color(0.9, 0.8, 0.4), 0.5)
	var shape := BoxShape3D.new()
	shape.size = Vector3(0.08, 0.08, 0.26)
	var cs := CollisionShape3D.new()
	cs.shape = shape
	add_child(cs)

func _add_box(size: Vector3, pos: Vector3, color: Color, emission: float) -> void:
	var mesh := BoxMesh.new()
	mesh.size = size
	var mat := StandardMaterial3D.new()
	mat.albedo_color = color
	mat.roughness = 1.0
	if emission > 0.0:
		mat.emission_enabled = true
		mat.emission = color
		mat.emission_energy_multiplier = emission
	mesh.material = mat
	var mi := MeshInstance3D.new()
	mi.mesh = mesh
	mi.position = pos
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(mi)

func get_prompt() -> String:
	return "Pick up " + LABELS.get(kind, kind)

func interact(by: Node) -> void:
	if not taken and by.pick_up({"kind": kind}):
		taken = true
		queue_free()
