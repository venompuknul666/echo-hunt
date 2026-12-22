extends SceneTree
# Integration test for the current DOTS projector and the current Abandoned House layout.
var fails := 0
func chk(label: String, ok: bool) -> void:
	print(("OK   " if ok else "FAIL ") + label)
	if not ok:
		fails += 1

func w(frames: int) -> void:
	for i in frames:
		await physics_frame

func items(main: Node) -> Array:
	var result: Array = []
	for child in main.get_children():
		if child is Item and not child.is_queued_for_deletion():
			result.append(child)
		if child is Node:
			for nested in child.get_children():
				if nested is Item and not nested.is_queued_for_deletion():
					result.append(nested)
	return result

func projector_on(node: Node) -> DotsProjector:
	for child in node.find_children("*", "DotsProjector", true, false):
		return child as DotsProjector
	return null

func _initialize() -> void:
	var packed := load("res://scenes/main/main_abandoned_house.tscn") as PackedScene
	if packed == null:
		push_error("Projector test: Abandoned House scene did not load")
		quit(1)
		return
	var main := packed.instantiate()
	root.add_child(main)
	await w(30)

	var player: CharacterBody3D
	for child in main.get_children():
		if child is CharacterBody3D:
			player = child
	if player == null:
		push_error("Projector test: player is missing")
		quit(1)
		return

	var world_projectors := items(main).filter(func(i): return i.kind == "dots")
	chk("one DOTS projector is present on the van counter", world_projectors.size() == 1)
	if world_projectors.is_empty():
		print("FAILS ", fails)
		quit(fails)
		return
	var item: Item = world_projectors[0]
	chk("projector rests on the counter", item.global_position.y > 0.6 and item.global_position.y < 0.9)

	# Targeting and touch-button input are covered by the dedicated player/UI tests.
	# Here, exercise the same inventory API directly so this test isolates projector behaviour.
	var accepted: bool = player.pick_up(item._snapshot())
	chk("projector is accepted into the player's inventory", accepted and player.inventory.size() == 1 and player.inventory[0].kind == "dots")
	item.queue_free()
	await w(2)
	chk("world projector is removed after pickup", items(main).filter(func(i): return i.kind == "dots").is_empty())

	var held := projector_on(player)
	chk("player has the current DotsProjector component", held != null)
	if held == null:
		print("FAILS ", fails)
		quit(fails)
		return
	chk("held projector starts switched off", not held.enabled and held._mmi.multimesh.visible_instance_count == 0)

	# The current map's living room is around x=2.5, z=5.5 (the former 9,9 test point was from an older layout).
	player.global_position = Vector3(2.5, 0.05, 5.5)
	player.velocity = Vector3.ZERO
	player.move_input = Vector2.ZERO
	player._head.rotation.x = 0.0
	await w(3)
	player.use_equipment()
	await w(45)
	print("DEBUG projector pos=", held.global_position, " player=", player.global_position, " enabled=", held.enabled, " scanning=", held._scanning, " cursor=", held._cursor, " pos_count=", held._pos.size(), " exclude_count=", held.exclude.size(), " origin=", held._origin)
	var debug_space: PhysicsDirectSpaceState3D = main.get_world_3d().direct_space_state
	for direction in [Vector3.DOWN, Vector3.UP, Vector3.RIGHT, Vector3.LEFT, Vector3.FORWARD, Vector3.BACK]:
		var debug_query := PhysicsRayQueryParameters3D.new()
		debug_query.from = held.global_position
		debug_query.to = held.global_position + direction * held.max_range
		debug_query.collision_mask = 1
		debug_query.exclude = [player.get_rid()]
		var debug_hit: Dictionary = debug_space.intersect_ray(debug_query)
		print("DEBUG ray ", direction, " hit=", debug_hit.get("collider", null), " point=", debug_hit.get("position", Vector3.ZERO))
	chk("EQUIP switches the projector on", held.enabled and player.inventory[0].get("on", false))

	var count := held._mmi.multimesh.visible_instance_count
	var positions: Array[Vector3] = []
	for i in count:
		positions.append(held._mmi.multimesh.get_instance_transform(i).origin)
	print("projected dots in current living room: ", count, " / ", held.ray_count)
	chk("projector produces a visible point grid", count > 100)

	var within_range := true
	var no_penetration := true
	var sphere := SphereShape3D.new()
	sphere.radius = 0.004
	var space := root.get_world_3d().direct_space_state
	var hemispheres := {"+x": 0, "-x": 0, "+z": 0, "-z": 0, "up": 0, "down": 0}
	for idx in positions.size():
		var point: Vector3 = positions[idx]
		if held.global_position.distance_to(point) > held.max_range + 0.25:
			within_range = false
		if idx < 200:
			# Sample collision checks to keep CI fast on the software renderer.
			var query := PhysicsShapeQueryParameters3D.new()
			query.shape = sphere
			query.transform = Transform3D(Basis(), point)
			query.collision_mask = 1
			query.exclude = [player.get_rid()]
			var contacts := space.collide_shape(query, 8)
			for contact_idx in range(0, contacts.size() - 1, 2):
				if (contacts[contact_idx] as Vector3).distance_to(contacts[contact_idx + 1]) > 0.01:
					no_penetration = false
		var direction: Vector3 = point - held.global_position
		if direction.x > 0.0: hemispheres["+x"] += 1
		else: hemispheres["-x"] += 1
		if direction.z > 0.0: hemispheres["+z"] += 1
		else: hemispheres["-z"] += 1
		if direction.y > 0.0: hemispheres["up"] += 1
		else: hemispheres["down"] += 1
	chk("projected points stay within the configured range", within_range)
	chk("projected points do not penetrate collision geometry", no_penetration)
	print("dots by hemisphere: ", hemispheres)
	chk("projection reaches all six directions", hemispheres.values().all(func(v): return v > 0))

	var previous_count := held._mmi.multimesh.visible_instance_count
	player.rotation.y = 2.0
	await w(20)
	chk("turning the player keeps the world-space projection stable", absi(held._mmi.multimesh.visible_instance_count - previous_count) <= 3)

	player.global_position = Vector3(5.0, 0.05, 9.5)
	player.velocity = Vector3.ZERO
	player.move_input = Vector2.ZERO
	player.rotation.y = 0.0
	await w(3)
	player.drop()
	await w(45)
	var dropped_items := items(main).filter(func(i): return i.kind == "dots")
	chk("dropping creates exactly one world projector", dropped_items.size() == 1 and player.inventory.is_empty())
	if not dropped_items.is_empty():
		var dropped: Item = dropped_items[0]
		var dropped_projector := projector_on(dropped)
		chk("dropped projector preserves its ON state", dropped.data.get("on", false) and dropped_projector != null and dropped_projector.enabled)
		if dropped_projector != null:
			chk("dropped projector continues generating points", dropped_projector._mmi.multimesh.visible_instance_count > 100)
		player.global_position = Vector3(11.0, 0.05, 8.0)
		player.velocity = Vector3.ZERO
		await w(30)
		if dropped_projector != null:
			chk("dropped projector remains active when player moves away", dropped_projector._mmi.multimesh.visible_instance_count > 100)
		var repicked: bool = player.pick_up(dropped._snapshot())
		chk("projector can be picked up again without duplication", repicked and player.inventory.size() == 1 and player.inventory[0].kind == "dots")
		dropped.queue_free()
		await w(2)
		chk("world projector is removed after the second pickup", items(main).filter(func(i): return i.kind == "dots").is_empty())
		if player.inventory.size() == 1:
			chk("re-picked projector remains on", player.inventory[0].get("on", false) and held.enabled)
			player.use_equipment()
			await w(3)
			chk("EQUIP switches the projector off", not held.enabled and not player.inventory[0].get("on", false))

	print("FAILS ", fails)
	quit(fails)
