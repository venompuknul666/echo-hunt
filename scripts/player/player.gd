extends CharacterBody3D

const WALK := 2.6
const RUN := 4.4
const CROUCH := 1.3
const USE_DISTANCE := 2.0

var move_input := Vector2.ZERO
var sprinting := false
var crouching := false
var target: Node
var sensitivity := 0.004
var _head := Camera3D.new()
var _torch := SpotLight3D.new()
var _capsule := CapsuleShape3D.new()
var _col := CollisionShape3D.new()

func _ready() -> void:
	_capsule.radius = 0.3
	_col.shape = _capsule
	add_child(_col)
	_set_height(1.8)
	add_child(_head)
	_head.position.y = 1.65
	_torch.spot_range = 12.0
	_torch.spot_angle = 28.0
	_torch.light_energy = 2.0
	_head.add_child(_torch)

func look(delta_px: Vector2) -> void:
	rotate_y(-delta_px.x * sensitivity)
	_head.rotation.x = clampf(_head.rotation.x - delta_px.y * sensitivity, -1.4, 1.4)

func use() -> void:
	if target:
		target.interact(self)

func toggle_torch() -> void:
	_torch.visible = not _torch.visible

func toggle_crouch() -> void:
	if crouching and test_move(global_transform, Vector3.UP * 0.7):
		return # no headroom
	crouching = not crouching
	if crouching:
		sprinting = false
	_set_height(1.1 if crouching else 1.8)

func _set_height(h: float) -> void:
	_capsule.height = h
	_col.position.y = h / 2.0

func _physics_process(delta: float) -> void:
	var keys := Vector2(
		float(Input.is_physical_key_pressed(KEY_D)) - float(Input.is_physical_key_pressed(KEY_A)),
		float(Input.is_physical_key_pressed(KEY_S)) - float(Input.is_physical_key_pressed(KEY_W)))
	var input := (move_input + keys).limit_length(1.0)
	var speed := CROUCH if crouching else (RUN if sprinting else WALK)
	var dir := transform.basis * Vector3(input.x, 0, input.y)
	velocity.x = dir.x * speed
	velocity.z = dir.z * speed
	velocity.y = 0.0 if is_on_floor() else velocity.y - 9.8 * delta
	move_and_slide()
	_head.position.y = lerpf(_head.position.y, 0.95 if crouching else 1.65, minf(delta * 10.0, 1.0))
	var from := _head.global_position
	var query := PhysicsRayQueryParameters3D.create(from, from - _head.global_basis.z * USE_DISTANCE)
	query.exclude = [get_rid()]
	var hit := get_world_3d().direct_space_state.intersect_ray(query)
	target = hit.collider if hit and hit.collider.is_in_group("interactable") else null
