extends CharacterBody3D

const WALK := 2.6
const RUN := 4.4
const CROUCH := 1.3
const USE_DISTANCE := 2.0
const MAX_SLOTS := 3

var move_input := Vector2.ZERO
var sprinting := false
var crouching := false
var target: Node
var pickable: Node
var hidden_in: Node
var inventory: Array[Dictionary] = []
var selected := 0
var notice := ""
var _notice_time := 0.0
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
	_head.make_current()
	_head.position.y = 1.65
	_torch.spot_range = 12.0
	_torch.spot_angle = 28.0
	_torch.light_energy = 2.0
	_torch.visible = false
	_head.add_child(_torch)

func look(delta_px: Vector2) -> void:
	rotate_y(-delta_px.x * sensitivity)
	_head.rotation.x = clampf(_head.rotation.x - delta_px.y * sensitivity, -1.4, 1.4)

func use() -> void:
	if hidden_in:
		hidden_in.interact(self)
	elif target:
		target.interact(self)

func take() -> void:
	if pickable and not hidden_in:
		pickable.interact(self)

func hide_in(spot: Node) -> void:
	hidden_in = spot
	_col.disabled = true
	velocity = Vector3.ZERO
	move_input = Vector2.ZERO
	sprinting = false
	if crouching:
		crouching = false
		_set_height(1.8)
	global_position = spot.global_position + Vector3(0, 0.05, 0)
	rotation.y = spot.look_yaw()
	_head.rotation.x = 0.0
	_update_torch()

func can_stand_at(pos: Vector3) -> bool:
	var query := PhysicsShapeQueryParameters3D.new()
	query.shape = _capsule
	query.transform = Transform3D(Basis(), pos + Vector3(0, _col.position.y, 0))
	query.collision_mask = collision_mask
	query.exclude = [get_rid()]
	return get_world_3d().direct_space_state.intersect_shape(query, 1).is_empty()

func leave_hiding(pos: Vector3) -> void:
	global_position = pos
	velocity = Vector3.ZERO
	move_input = Vector2.ZERO
	hidden_in = null
	_col.disabled = false
	_update_torch()

func say(text: String) -> void:
	notice = text
	_notice_time = 1.5

func pick_up(data: Dictionary) -> bool:
	if inventory.size() >= MAX_SLOTS:
		say("Inventory full")
		return false
	inventory.append(data)
	_update_torch()
	return true

func select(i: int) -> void:
	if i < inventory.size():
		selected = i
		_update_torch()

func use_equipment() -> void:
	if not hidden_in and selected < inventory.size() and inventory[selected].kind == "flashlight":
		inventory[selected].on = not inventory[selected].get("on", false)
		_update_torch()

func drop() -> void:
	if hidden_in or selected >= inventory.size():
		return
	var data: Dictionary = inventory.pop_at(selected)
	selected = clampi(selected, 0, maxi(inventory.size() - 1, 0))
	_update_torch()
	var fwd := -global_basis.z
	fwd.y = 0.0
	fwd = fwd.normalized()
	var from := _head.global_position
	var query := PhysicsRayQueryParameters3D.create(from, from + fwd * 0.9)
	query.exclude = [get_rid()]
	var hit := get_world_3d().direct_space_state.intersect_ray(query)
	var dist := maxf(from.distance_to(hit.position) - 0.25, 0.45) if hit else 0.8
	var item: Item = Item.new()
	item.kind = data.kind
	get_parent().add_child(item)
	item.global_position = Vector3(from.x, 1.0, from.z) + fwd * dist
	item.rotation.y = rotation.y

func _update_torch() -> void:
	_torch.visible = not hidden_in and selected < inventory.size() and inventory[selected].kind == "flashlight" and inventory[selected].get("on", false)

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
	if hidden_in:
		velocity = Vector3.ZERO
	else:
		var speed := CROUCH if crouching else (RUN if sprinting else WALK)
		var dir := transform.basis * Vector3(input.x, 0, input.y)
		velocity.x = dir.x * speed
		velocity.z = dir.z * speed
		velocity.y = 0.0 if is_on_floor() else velocity.y - 9.8 * delta
		move_and_slide()
	_head.position.y = lerpf(_head.position.y, 0.95 if crouching else 1.65, minf(delta * 10.0, 1.0))
	_notice_time -= delta
	if _notice_time <= 0.0:
		notice = ""
	var from := _head.global_position
	var query := PhysicsRayQueryParameters3D.create(from, from - _head.global_basis.z * USE_DISTANCE)
	query.exclude = [get_rid()]
	var hit := get_world_3d().direct_space_state.intersect_ray(query)
	target = null
	pickable = null
	if hit and not hidden_in:
		if hit.collider.is_in_group("interactable"):
			target = hit.collider
		elif hit.collider.is_in_group("pickable"):
			pickable = hit.collider
