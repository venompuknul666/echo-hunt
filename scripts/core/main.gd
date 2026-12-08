extends Node3D

const Player := preload("res://scripts/player/player.gd")
const TouchControls := preload("res://scripts/ui/touch_controls.gd")

func _ready() -> void:
	var env := WorldEnvironment.new()
	env.environment = Environment.new()
	env.environment.background_mode = Environment.BG_COLOR
	env.environment.background_color = Color.BLACK
	env.environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.environment.ambient_light_color = Color(0.25, 0.27, 0.35)
	add_child(env)
	# Test room: floor, ceiling, four walls, one low beam to test crouching.
	_box(Vector3(0, -0.1, 0), Vector3(10, 0.2, 10), Color(0.25, 0.18, 0.12))
	_box(Vector3(0, 3.1, 0), Vector3(10, 0.2, 10), Color(0.2, 0.2, 0.2))
	for side in [-1, 1]:
		_box(Vector3(side * 5.1, 1.5, 0), Vector3(0.2, 3, 10), Color(0.4, 0.42, 0.38))
		_box(Vector3(0, 1.5, side * 5.1), Vector3(10, 3, 0.2), Color(0.38, 0.4, 0.36))
	_box(Vector3(0, 1.55, -2), Vector3(10, 0.4, 0.4), Color(0.2, 0.12, 0.08))
	var lamp := OmniLight3D.new()
	lamp.position = Vector3(0, 2.6, 1)
	lamp.omni_range = 7.0
	add_child(lamp)
	var player := Player.new()
	player.position = Vector3(0, 0.05, 3)
	add_child(player)
	var ui := TouchControls.new()
	ui.player = player
	ui.lamp = lamp
	add_child(ui)

func _box(pos: Vector3, size: Vector3, color: Color) -> void:
	var body := StaticBody3D.new()
	body.position = pos
	var mesh := MeshInstance3D.new()
	var box := BoxMesh.new()
	box.size = size
	var mat := StandardMaterial3D.new()
	mat.albedo_color = color
	box.material = mat
	mesh.mesh = box
	var col := CollisionShape3D.new()
	var shape := BoxShape3D.new()
	shape.size = size
	col.shape = shape
	body.add_child(mesh)
	body.add_child(col)
	add_child(body)
