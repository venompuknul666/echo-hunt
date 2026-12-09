extends StaticBody3D
class_name LightSwitch

var light: Light3D

func _ready() -> void:
	add_to_group("interactable")
	var mesh := BoxMesh.new()
	mesh.size = Vector3(0.16, 0.24, 0.04)
	var mat := StandardMaterial3D.new()
	mat.albedo_color = Color(0.42, 0.40, 0.34)
	mat.roughness = 1.0
	mesh.material = mat
	var visual := MeshInstance3D.new()
	visual.mesh = mesh
	visual.position = Vector3(0, 0, 0.025)
	visual.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(visual)
	var shape := BoxShape3D.new()
	shape.size = Vector3(0.2, 0.28, 0.12)
	var collision := CollisionShape3D.new()
	collision.shape = shape
	add_child(collision)

func get_prompt() -> String:
	return "Turn off light" if light and light.visible else "Turn on light"

func interact(_by: Node) -> void:
	if light:
		light.visible = not light.visible
