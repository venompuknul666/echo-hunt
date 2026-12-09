extends Node3D
# Abandoned House: first Echo Hunt location (graybox).
#
# Plan view, metres (X east, Z south). Wall thickness 0.2, ceiling 2.8.
#
#   x: 0        5       9              14
# z=0  +--------+-------+---------------+
#      | KITCHEN| BATH  |    BEDROOM    |
# z=5  +--[ ]---+--[ ]--+------[ ]------+
#      |          CORRIDOR              |
# z=7  +--[ ]-------------[ ]-----------+
#      | HALL [ ] LIVING ROOM           |
# z=12 +--------+-----------------------+

const LevelBuilder := preload("res://scripts/levels/level_builder.gd")
const Door := preload("res://scripts/world/door.gd")
const Item := preload("res://scripts/world/item.gd")
const LightSwitch := preload("res://scripts/world/light_switch.gd")
const HidingSpot := preload("res://scripts/world/hiding_spot.gd")
const FLOOR_LAMP := Vector3(4.6, 0.0, 11.4)

const DOOR_W := 1.1
const LIGHT_Y := 2.45

# Room rectangles: Rect2(x, z, width, depth), measured to wall centre lines.
const KITCHEN := Rect2(0, 0, 5, 5)
const BATH := Rect2(5, 0, 4, 5)
const BEDROOM := Rect2(9, 0, 5, 5)
const CORRIDOR := Rect2(0, 5, 14, 2)
const HALL := Rect2(0, 7, 4, 5)
const LIVING := Rect2(4, 7, 10, 5)
const HOUSE := Rect2(0, 0, 14, 12)

var _b
var _rng := RandomNumberGenerator.new()
var _flicker: Array[OmniLight3D] = []
var _flicker_base: Array[float] = []
var _flicker_timer := 0.0

func _ready() -> void:
	_rng.seed = 1337
	_b = LevelBuilder.new(self)
	_build_environment()
	_build_shell()
	_build_hall()
	_build_living()
	_build_kitchen()
	_build_bath()
	_build_bedroom()
	_build_corridor()
	_build_decor()
	_build_doors()
	_b.finish()
	_build_lights()
	_build_switches()
	_build_items()

func get_spawn_position() -> Vector3:
	return $PlayerSpawn.position

func get_spawn_yaw() -> float:
	return $PlayerSpawn.rotation.y

func _process(delta: float) -> void:
	_flicker_timer -= delta
	if _flicker_timer > 0.0:
		return
	_flicker_timer = 0.07
	for i in _flicker.size():
		var dip := _rng.randf() < 0.06
		_flicker[i].light_energy = _flicker_base[i] * (0.15 if dip else _rng.randf_range(0.85, 1.0))

# ------------------------------------------------------------------ setup

func _build_environment() -> void:
	var env := Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color.BLACK
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color(0.13, 0.14, 0.18)
	env.ambient_light_energy = 1.0
	env.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	env.fog_enabled = true
	env.fog_light_color = Color(0.02, 0.025, 0.03)
	env.fog_density = 0.03
	var we := WorldEnvironment.new()
	we.name = "WorldEnvironment"
	we.environment = env
	add_child(we)

	var spawn := Marker3D.new()
	spawn.name = "PlayerSpawn"
	spawn.position = Vector3(2.0, 0.05, 10.3) # hall, facing north (-Z)
	add_child(spawn)

func _build_shell() -> void:
	var wall_hall := Color(0.36, 0.33, 0.27)
	var wall_living := Color(0.34, 0.31, 0.25)
	var wall_kitchen := Color(0.30, 0.34, 0.30)
	var wall_bath := Color(0.30, 0.35, 0.36)
	var wall_bed := Color(0.38, 0.31, 0.30)
	var wall_corr := Color(0.33, 0.31, 0.27)
	var g := DOOR_W
	# Outer walls
	_b.wall(true, 0.0, 0.0, 5.0, [], wall_kitchen)
	_b.wall(true, 0.0, 5.0, 9.0, [], wall_bath)
	_b.wall(true, 0.0, 9.0, 14.0, [], wall_bed)
	_b.wall(true, 12.0, 0.0, 4.0, [], wall_hall)
	_b.wall(true, 12.0, 4.0, 14.0, [], wall_living)
	_b.wall(false, 0.0, 0.0, 5.0, [], wall_kitchen)
	_b.wall(false, 0.0, 5.0, 7.0, [], wall_corr)
	_b.wall(false, 0.0, 7.0, 12.0, [], wall_hall)
	_b.wall(false, 14.0, 0.0, 5.0, [], wall_bed)
	_b.wall(false, 14.0, 5.0, 7.0, [], wall_corr)
	_b.wall(false, 14.0, 7.0, 12.0, [], wall_living)
	# Corridor walls with doorways to kitchen, bathroom, bedroom / hall, living room
	_b.wall(true, 5.0, 0.0, 14.0, [Vector2(2.5, g), Vector2(7.0, g), Vector2(11.5, g)], wall_corr)
	_b.wall(true, 7.0, 0.0, 14.0, [Vector2(2.0, g), Vector2(9.0, g)], wall_corr)
	# Partitions
	_b.wall(false, 5.0, 0.0, 5.0, [], wall_bath)
	_b.wall(false, 9.0, 0.0, 5.0, [], wall_bed)
	_b.wall(false, 4.0, 7.0, 12.0, [Vector2(9.5, g)], wall_hall)
	# Floors, ceilings, collision slabs
	_b.floor_and_ceiling_collision(Rect2(-0.1, -0.1, 14.2, 12.2))
	_b.floor_planks(HALL, Color(0.19, 0.13, 0.09), Color(0.22, 0.15, 0.10), 0.4)
	_b.floor_planks(LIVING, Color(0.25, 0.17, 0.11), Color(0.21, 0.14, 0.09), 0.5)
	_b.floor_planks(CORRIDOR, Color(0.17, 0.12, 0.09), Color(0.20, 0.14, 0.10), 0.5)
	_b.floor_planks(BEDROOM, Color(0.22, 0.19, 0.17), Color(0.20, 0.17, 0.15), 1.0)
	_b.floor_tiles(KITCHEN, Color(0.34, 0.33, 0.28), Color(0.08, 0.08, 0.07), 0.6)
	_b.floor_tiles(BATH, Color(0.36, 0.42, 0.40), Color(0.07, 0.09, 0.09), 0.5)
	for r in [KITCHEN, BATH, BEDROOM, CORRIDOR, HALL, LIVING]:
		_b.ceiling(r, Color(0.27, 0.26, 0.23))
	# Windows (boarded up) on outer walls
	_window(Vector3(2.0, 1.6, 0.11), true)
	_window(Vector3(8.0, 1.6, 0.11), true, 0.8)
	_window(Vector3(11.0, 1.6, 0.11), true)
	_window(Vector3(13.89, 1.6, 2.5), false)
	_window(Vector3(13.89, 1.6, 11.2), false)
	_window(Vector3(8.0, 1.6, 11.89), true)
	_window(Vector3(12.0, 1.6, 11.89), true)

## Boarded window. along_x: window lies in a wall running along X.
func _window(c: Vector3, along_x: bool, w := 1.0) -> void:
	var glass := Color(0.04, 0.06, 0.09)
	var wood := Color(0.17, 0.12, 0.08)
	var h := 0.9
	var gsize := Vector3(w, h, 0.03) if along_x else Vector3(0.03, h, w)
	_b.vis(c, gsize, glass, Vector3.ZERO, 0.4)
	var fs := Vector3(w + 0.12, 0.06, 0.06) if along_x else Vector3(0.06, 0.06, w + 0.12)
	var fv := Vector3(0.06, h + 0.12, 0.06) if along_x else Vector3(0.06, h + 0.12, 0.06)
	_b.vis(c + Vector3(0, h * 0.5 + 0.03, 0), fs, wood)
	_b.vis(c - Vector3(0, h * 0.5 + 0.03, 0), fs, wood)
	var side := Vector3(w * 0.5 + 0.03, 0, 0) if along_x else Vector3(0, 0, w * 0.5 + 0.03)
	_b.vis(c + side, fv, wood)
	_b.vis(c - side, fv, wood)
	# Two planks nailed across at angles
	var n := Vector3(0, 0, 0.03) if along_x else Vector3(0.03, 0, 0)
	if not along_x:
		n = Vector3(-0.03, 0, 0)
	var plank_size := Vector3(w + 0.5, 0.14, 0.03) if along_x else Vector3(0.03, 0.14, w + 0.5)
	_b.vis(c + n * (1.0 if along_x else 1.0) + Vector3(0, 0.15, 0), plank_size, Color(0.24, 0.17, 0.11),
		Vector3(0, 0, 8) if along_x else Vector3(8, 0, 0))
	_b.vis(c + n + Vector3(0, -0.18, 0), plank_size, Color(0.21, 0.15, 0.10),
		Vector3(0, 0, -6) if along_x else Vector3(-6, 0, 0))

# ------------------------------------------------------------------ props

func _chair(pos: Vector3, yaw: float) -> void:
	# Local: back of the chair at +Z.
	var wood := Color(0.20, 0.14, 0.09)
	var f: StaticBody3D = _b.new_furniture("Chair", pos, yaw)
	_b.part(f, Vector3(0, 0.45, 0), Vector3(0.45, 0.06, 0.45), wood)
	_b.part(f, Vector3(0, 0.7, 0.2), Vector3(0.45, 0.5, 0.05), wood)
	_b.part(f, Vector3(0, 0.2, 0), Vector3(0.40, 0.4, 0.40), wood, true) # keeps legs solid
	for sx in [-1, 1]:
		for sz in [-1, 1]:
			_b.part(f, Vector3(sx * 0.2, 0.2, sz * 0.2), Vector3(0.05, 0.4, 0.05), wood, false)

func _fallen_chair(pos: Vector3, yaw: float) -> void:
	var wood := Color(0.20, 0.14, 0.09)
	var f: StaticBody3D = _b.new_furniture("FallenChair", pos, yaw)
	_b.part(f, Vector3(-0.2, 0.225, 0), Vector3(0.06, 0.45, 0.45), wood, false)
	_b.part(f, Vector3(0.05, 0.03, 0), Vector3(0.5, 0.05, 0.45), wood, false)
	_b.part(f, Vector3(0.22, 0.15, 0.18), Vector3(0.05, 0.3, 0.05), wood, false, Vector3(0, 0, 20))
	_b.part(f, Vector3(0.22, 0.15, -0.18), Vector3(0.05, 0.3, 0.05), wood, false, Vector3(0, 0, 20))
	_b.solid(Vector3(0, 0.225, 0), Vector3(0.7, 0.45, 0.45), Vector3.ZERO, f)

func _table(pos: Vector3, size: Vector2, yaw := 0.0, color := Color(0.22, 0.15, 0.10)) -> void:
	var f: StaticBody3D = _b.new_furniture("Table", pos, yaw)
	_b.part(f, Vector3(0, 0.72, 0), Vector3(size.x, 0.06, size.y), color)
	for sx in [-1, 1]:
		for sz in [-1, 1]:
			_b.part(f, Vector3(sx * (size.x * 0.5 - 0.06), 0.35, sz * (size.y * 0.5 - 0.06)),
				Vector3(0.07, 0.7, 0.07), color * 0.8, false)
	_b.solid(Vector3(0, 0.35, 0), Vector3(size.x - 0.1, 0.7, size.y - 0.1), Vector3.ZERO, f)

func _crate(pos: Vector3, size: Vector3, yaw: float, color := Color(0.26, 0.20, 0.13)) -> void:
	var f: StaticBody3D = _b.new_furniture("Crate", pos, yaw)
	_b.part(f, Vector3(0, size.y * 0.5, 0), size, color)

# ------------------------------------------------------------------ rooms

func _build_hall() -> void:
	var wood := Color(0.19, 0.13, 0.09)
	# Front door (solid, boarded): inside face of the south wall.
	_b.vis(Vector3(2.0, 1.05, 11.87), Vector3(1.1, 2.1, 0.05), Color(0.16, 0.10, 0.07))
	_b.vis(Vector3(2.0, 0.7, 11.84), Vector3(1.5, 0.14, 0.03), Color(0.25, 0.18, 0.11), Vector3(0, 0, 7))
	_b.vis(Vector3(2.0, 1.2, 11.84), Vector3(1.5, 0.14, 0.03), Color(0.22, 0.16, 0.10), Vector3(0, 0, -5))
	_b.vis(Vector3(2.0, 1.7, 11.84), Vector3(1.5, 0.14, 0.03), Color(0.25, 0.18, 0.11), Vector3(0, 0, 4))
	_b.vis(Vector3(2.45, 1.0, 11.83), Vector3(0.06, 0.06, 0.08), Color(0.35, 0.3, 0.15))
	# Shoe cabinet and coat stand
	var f: StaticBody3D = _b.new_furniture("ShoeCabinet", Vector3(0.38, 0, 10.8))
	_b.part(f, Vector3(0, 0.5, 0), Vector3(0.55, 1.0, 1.2), wood * 1.1)
	_b.part(f, Vector3(0.285, 0.5, 0), Vector3(0.02, 0.9, 0.02), Color.BLACK, false)
	var c: StaticBody3D = _b.new_furniture("CoatStand", Vector3(3.5, 0, 11.4))
	_b.part(c, Vector3(0, 0.9, 0), Vector3(0.08, 1.8, 0.08), Color(0.15, 0.10, 0.07))
	_b.part(c, Vector3(0, 1.75, 0), Vector3(0.4, 0.05, 0.05), Color(0.15, 0.10, 0.07), false)
	_b.part(c, Vector3(0.05, 1.25, 0.04), Vector3(0.3, 0.7, 0.08), Color(0.12, 0.13, 0.15), false) # old coat
	_fallen_chair(Vector3(1.0, 0, 8.6), 35.0)
	# Mirror, entrance mat
	_b.vis(Vector3(0.11, 1.5, 9.0), Vector3(0.03, 0.9, 0.5), Color(0.12, 0.14, 0.16))
	_b.vis(Vector3(2.0, 0.012, 11.0), Vector3(1.0, 0.024, 0.6), Color(0.14, 0.10, 0.08))

func _build_living() -> void:
	var fabric := Color(0.20, 0.23, 0.20)
	# Sofa against the south wall
	var s: StaticBody3D = _b.new_furniture("Sofa", Vector3(8.0, 0, 11.4))
	_b.part(s, Vector3(0, 0.22, 0), Vector3(2.2, 0.44, 0.9), fabric)
	_b.part(s, Vector3(0, 0.7, 0.35), Vector3(2.2, 0.5, 0.2), fabric * 0.9)
	_b.part(s, Vector3(-1.0, 0.4, 0), Vector3(0.2, 0.55, 0.9), fabric * 0.8)
	_b.part(s, Vector3(1.0, 0.4, 0), Vector3(0.2, 0.55, 0.9), fabric * 0.8)
	_b.part(s, Vector3(0.3, 0.47, -0.05), Vector3(0.6, 0.06, 0.6), fabric * 1.2, false) # cushion
	# Armchair facing east
	var a: StaticBody3D = _b.new_furniture("Armchair", Vector3(11.9, 0, 11.1), -75.0)
	_b.part(a, Vector3(0, 0.22, 0), Vector3(0.9, 0.44, 0.9), fabric * 0.9)
	_b.part(a, Vector3(0, 0.7, 0.35), Vector3(0.9, 0.5, 0.2), fabric * 0.8)
	_b.part(a, Vector3(-0.4, 0.4, 0), Vector3(0.15, 0.5, 0.9), fabric * 0.7)
	_b.part(a, Vector3(0.4, 0.4, 0), Vector3(0.15, 0.5, 0.9), fabric * 0.7)
	_table(Vector3(8.0, 0, 9.6), Vector2(1.2, 0.6), 5.0, Color(0.18, 0.12, 0.08))
	_b.vis(Vector3(8.0, 0.012, 9.6), Vector3(3.0, 0.024, 2.0), Color(0.22, 0.10, 0.09), Vector3(0, 5, 0)) # rug
	# Dead TV on a stand, east wall
	var t: StaticBody3D = _b.new_furniture("TVStand", Vector3(13.65, 0, 9.5))
	_b.part(t, Vector3(0, 0.25, 0), Vector3(0.5, 0.5, 1.6), Color(0.14, 0.10, 0.07))
	_b.part(t, Vector3(0.05, 0.85, 0), Vector3(0.1, 0.7, 1.2), Color(0.03, 0.03, 0.035))
	_b.part(t, Vector3(-0.005, 0.85, 0.1), Vector3(0.01, 0.55, 0.01), Color(0.1, 0.1, 0.11), false, Vector3(0, 0, 25))
	# Bookshelf on the north wall (clear of both doorways)
	var bs: StaticBody3D = _b.new_furniture("Bookshelf", Vector3(5.8, 0, 7.3))
	_b.part(bs, Vector3(0, 1.0, 0), Vector3(1.5, 2.0, 0.4), Color(0.17, 0.12, 0.08))
	for i in 4:
		_b.part(bs, Vector3(0, 0.3 + i * 0.5, -0.19), Vector3(1.4, 0.3, 0.03),
			Color(0.3, 0.14, 0.12) if i % 2 == 0 else Color(0.14, 0.2, 0.24), false)
	# Dining corner
	_table(Vector3(11.6, 0, 8.5), Vector2(1.3, 0.8), 0.0)
	_chair(Vector3(11.6, 0, 9.35), 180.0)
	_chair(Vector3(10.7, 0, 8.5), 90.0)
	_fallen_chair(Vector3(12.9, 0, 8.7), -50.0)
	# Floor lamp (decoration)
	var l: StaticBody3D = _b.new_furniture("FloorLamp", FLOOR_LAMP)
	_b.part(l, Vector3(0, 0.03, 0), Vector3(0.3, 0.06, 0.3), Color(0.12, 0.09, 0.06))
	_b.part(l, Vector3(0, 0.8, 0), Vector3(0.05, 1.6, 0.05), Color(0.12, 0.09, 0.06))
	_b.part(l, Vector3(0, 1.62, 0), Vector3(0.34, 0.28, 0.34), Color(0.55, 0.45, 0.25), false, Vector3.ZERO, 0.6)
	# Pictures: crooked
	_b.vis(Vector3(6.5, 1.6, 11.88), Vector3(0.6, 0.45, 0.03), Color(0.15, 0.10, 0.07), Vector3(0, 0, 9))
	_b.vis(Vector3(6.5, 1.6, 11.86), Vector3(0.5, 0.35, 0.02), Color(0.13, 0.17, 0.15), Vector3(0, 0, 9))
	_b.vis(Vector3(13.88, 1.7, 7.9), Vector3(0.03, 0.4, 0.55), Color(0.15, 0.10, 0.07), Vector3(-14, 0, 0))

func _build_kitchen() -> void:
	var wood := Color(0.24, 0.20, 0.15)
	var top := Color(0.30, 0.30, 0.28)
	var n: StaticBody3D = _b.new_furniture("CounterNorth", Vector3(1.85, 0, 0.4))
	_b.part(n, Vector3(0, 0.44, 0), Vector3(3.5, 0.88, 0.6), wood)
	_b.part(n, Vector3(0, 0.9, 0), Vector3(3.54, 0.04, 0.64), top, false)
	_b.part(n, Vector3(-0.5, 0.925, 0), Vector3(0.7, 0.02, 0.45), Color(0.06, 0.06, 0.06), false) # sink
	_b.part(n, Vector3(0.8, 0.925, 0), Vector3(0.6, 0.02, 0.5), Color(0.04, 0.04, 0.04), false)  # stove
	var w: StaticBody3D = _b.new_furniture("CounterWest", Vector3(0.4, 0, 2.1))
	_b.part(w, Vector3(0, 0.44, 0), Vector3(0.6, 0.88, 2.8), wood)
	_b.part(w, Vector3(0, 0.9, 0), Vector3(0.64, 0.04, 2.84), top, false)
	var up: StaticBody3D = _b.new_furniture("WallCupboard", Vector3(1.5, 0, 0.3))
	_b.part(up, Vector3(0, 1.85, 0), Vector3(2.4, 0.7, 0.35), wood * 0.9)
	_b.part(up, Vector3(0.6, 1.85, 0.19), Vector3(0.9, 0.6, 0.02), wood * 0.7, false, Vector3(0, 25, 0)) # hanging door
	var fr: StaticBody3D = _b.new_furniture("Fridge", Vector3(4.5, 0, 0.5))
	_b.part(fr, Vector3(0, 0.9, 0), Vector3(0.8, 1.8, 0.75), Color(0.42, 0.42, 0.38))
	_b.part(fr, Vector3(0.3, 1.1, 0.385), Vector3(0.04, 0.5, 0.02), Color(0.1, 0.1, 0.1), false)
	_table(Vector3(3.4, 0, 2.8), Vector2(1.2, 0.9))
	_chair(Vector3(3.4, 0, 3.7), 180.0)
	_fallen_chair(Vector3(1.4, 0, 3.6), 110.0)
	_b.vis(Vector3(3.3, 0.78, 2.8), Vector3(0.3, 0.03, 0.3), Color(0.35, 0.34, 0.3), Vector3(0, 20, 0)) # plate

func _build_bath() -> void:
	var porcelain := Color(0.50, 0.52, 0.48)
	var tile := Color(0.34, 0.40, 0.39)
	# Tub on the north wall
	var tub: StaticBody3D = _b.new_furniture("Bathtub", Vector3(8.0, 0, 0.5))
	_b.part(tub, Vector3(0, 0.28, 0), Vector3(1.8, 0.56, 0.8), porcelain)
	_b.part(tub, Vector3(0, 0.57, 0), Vector3(1.6, 0.02, 0.6), Color(0.20, 0.13, 0.08), false)
	# Toilet, tank against the west partition
	var wc: StaticBody3D = _b.new_furniture("Toilet", Vector3(5.5, 0, 1.6), -90.0)
	_b.part(wc, Vector3(0, 0.2, -0.1), Vector3(0.4, 0.4, 0.55), porcelain)
	_b.part(wc, Vector3(0, 0.6, 0.27), Vector3(0.4, 0.4, 0.2), porcelain)
	# Sink on the north wall
	var sink: StaticBody3D = _b.new_furniture("Sink", Vector3(6.3, 0, 0.3), 180.0)
	_b.part(sink, Vector3(0, 0.42, 0), Vector3(0.5, 0.84, 0.4), porcelain)
	_b.vis(Vector3(6.3, 1.5, 0.11), Vector3(0.5, 0.7, 0.02), Color(0.14, 0.17, 0.19)) # mirror
	_b.vis(Vector3(6.3, 1.5, 0.12), Vector3(0.02, 0.7, 0.01), Color(0.02, 0.02, 0.02), Vector3(0, 0, 28))
	_crate(Vector3(8.4, 0, 4.4), Vector3(0.45, 0.5, 0.45), 15.0, Color(0.28, 0.22, 0.17)) # laundry basket
	# Wall tiles: lower band on each wall
	_b.vis(Vector3(7.0, 0.6, 0.11), Vector3(3.8, 1.2, 0.02), tile)
	_b.vis(Vector3(8.89, 0.6, 2.5), Vector3(0.02, 1.2, 4.8), tile)
	_b.vis(Vector3(5.11, 0.6, 2.5), Vector3(0.02, 1.2, 4.8), tile)
	_b.vis(Vector3(5.775, 0.6, 4.89), Vector3(1.35, 1.2, 0.02), tile)
	_b.vis(Vector3(8.225, 0.6, 4.89), Vector3(1.35, 1.2, 0.02), tile)

func _build_bedroom() -> void:
	var bed: StaticBody3D = _b.new_furniture("Bed", Vector3(12.5, 0, 1.2))
	_b.part(bed, Vector3(0, 0.175, 0), Vector3(1.5, 0.35, 2.0), Color(0.20, 0.14, 0.09))
	_b.part(bed, Vector3(0, 0.45, 0.05), Vector3(1.4, 0.2, 1.85), Color(0.30, 0.28, 0.24), false)
	_b.part(bed, Vector3(0, 0.6, -0.75), Vector3(0.55, 0.12, 0.3), Color(0.38, 0.36, 0.32), false) # pillow
	_b.part(bed, Vector3(0, 0.5, 0.4), Vector3(1.4, 0.05, 1.0), Color(0.22, 0.12, 0.12), false)    # blanket
	_b.part(bed, Vector3(0, 0.6, -1.05), Vector3(1.6, 1.0, 0.1), Color(0.17, 0.12, 0.08))          # headboard
	var ns: StaticBody3D = _b.new_furniture("Nightstand", Vector3(11.4, 0, 0.4))
	_b.part(ns, Vector3(0, 0.25, 0), Vector3(0.45, 0.5, 0.45), Color(0.19, 0.13, 0.09))
	var wd: StaticBody3D = _b.new_furniture("Wardrobe", Vector3(9.4, 0, 3.2), 0.0, HidingSpot.new())
	_b.part(wd, Vector3(0, 1.05, 0), Vector3(0.6, 2.1, 1.2), Color(0.18, 0.12, 0.08), false)
	_b.solid(Vector3(-0.27, 1.05, 0), Vector3(0.06, 2.1, 1.2), Vector3.ZERO, wd)
	for side in [-1.0, 1.0]:
		_b.solid(Vector3(0, 1.05, side * 0.57), Vector3(0.6, 2.1, 0.06), Vector3.ZERO, wd)
	_b.solid(Vector3(0.32, 1.05, 0), Vector3(0.05, 2.1, 1.2), Vector3.ZERO, wd)
	_b.part(wd, Vector3(0.305, 1.0, 0), Vector3(0.01, 1.9, 0.02), Color.BLACK, false)
	_b.part(wd, Vector3(0.31, 1.0, 0.12), Vector3(0.02, 0.15, 0.03), Color(0.3, 0.25, 0.12), false)
	var dr: StaticBody3D = _b.new_furniture("Dresser", Vector3(13.65, 0, 3.4))
	_b.part(dr, Vector3(0, 0.45, 0), Vector3(0.5, 0.9, 1.2), Color(0.20, 0.14, 0.09))
	_b.part(dr, Vector3(0, 0.55, 0), Vector3(0.52, 0.02, 0.02), Color.BLACK, false)
	_b.vis(Vector3(12.5, 0.012, 2.6), Vector3(2.4, 0.024, 1.6), Color(0.16, 0.11, 0.12), Vector3(0, -8, 0)) # rug
	_crate(Vector3(10.0, 0, 0.5), Vector3(0.5, 0.4, 0.5), 20.0)

func _build_corridor() -> void:
	var f: StaticBody3D = _b.new_furniture("ConsoleTable", Vector3(13.65, 0, 6.0))
	_b.part(f, Vector3(0, 0.4, 0), Vector3(0.4, 0.8, 1.0), Color(0.19, 0.13, 0.09))
	# Fallen picture frame on the floor
	_b.vis(Vector3(5.0, 0.02, 6.1), Vector3(0.6, 0.03, 0.45), Color(0.15, 0.1, 0.07), Vector3(0, 30, 0))
	_b.vis(Vector3(5.0, 0.036, 6.1), Vector3(0.5, 0.01, 0.35), Color(0.12, 0.15, 0.14), Vector3(0, 30, 0))
	# Peeling strip on the wall
	_b.vis(Vector3(10.0, 1.6, 6.89), Vector3(0.5, 1.4, 0.02), Color(0.26, 0.24, 0.2), Vector3(0, 0, 4))

## Hinge position, closed yaw (deg) and opening angle (deg); doors swing into rooms.
func _build_doors() -> void:
	for d in [[Vector3(1.99, 0, 5), 0, 90], [Vector3(6.49, 0, 5), 0, 90], [Vector3(10.99, 0, 5), 0, 90],
			[Vector3(1.49, 0, 7), 0, -90], [Vector3(8.49, 0, 7), 0, -90], [Vector3(4, 0, 8.99), -90, -90]]:
		var door := Door.new()
		door.position = d[0]
		door.rotation.y = deg_to_rad(d[1])
		door.width = DOOR_W - 0.1
		door.open_angle = d[2]
		add_child(door)

## Flat, non-colliding clutter and stains. They never block the player.
func _build_decor() -> void:
	var rooms := {HALL: 4, LIVING: 12, KITCHEN: 8, BATH: 5, BEDROOM: 6, CORRIDOR: 5}
	for r: Rect2 in rooms:
		for i in rooms[r]:
			var p := Vector3(
				_rng.randf_range(r.position.x + 0.5, r.end.x - 0.5), 0.0,
				_rng.randf_range(r.position.y + 0.5, r.end.y - 0.5))
			var yaw := _rng.randf_range(0.0, 180.0)
			var paper := Color(0.38, 0.36, 0.31) * _rng.randf_range(0.8, 1.0)
			_b.vis(p + Vector3(0, 0.014, 0), Vector3(0.28, 0.006, 0.2), paper, Vector3(0, yaw, 0))
		for i in maxi(1, rooms[r] / 3):
			var p2 := Vector3(
				_rng.randf_range(r.position.x + 0.6, r.end.x - 0.6), 0.0,
				_rng.randf_range(r.position.y + 0.6, r.end.y - 0.6))
			_b.vis(p2 + Vector3(0, 0.006, 0),
				Vector3(_rng.randf_range(0.5, 1.1), 0.012, _rng.randf_range(0.4, 0.8)),
				Color(0.07, 0.06, 0.05), Vector3(0, _rng.randf_range(0.0, 180.0), 0))
	# Fallen ceiling plaster and a leaning plank (flat enough to walk over)
	_b.vis(Vector3(9.0, 0.02, 9.1), Vector3(0.5, 0.04, 0.4), Color(0.4, 0.38, 0.34), Vector3(0, 20, 0))
	_b.vis(Vector3(2.3, 0.025, 5.6), Vector3(1.2, 0.04, 0.12), Color(0.2, 0.14, 0.09), Vector3(0, 12, 0))

# ----------------------------------------------------------------- lights

func _omni(node_name: String, pos: Vector3, color: Color, energy: float, light_range: float,
		flicker := false) -> OmniLight3D:
	var l := OmniLight3D.new()
	l.name = node_name
	l.position = pos
	l.light_color = color
	l.light_energy = energy
	l.omni_range = light_range
	l.shadow_enabled = false # keeps the house light enough for weak phones
	add_child(l)
	if flicker:
		_flicker.append(l)
		_flicker_base.append(energy)
	return l

# Ceiling bulbs are kept dim and short-ranged: lights have no shadows, so
# short ranges stop them bleeding through walls into neighbouring rooms.
func _build_lights() -> void:
	_omni("HallLight", Vector3(2.0, LIGHT_Y, 9.5), Color(1.0, 0.8, 0.5), 0.5, 4.0)
	_omni("CorridorLightW", Vector3(3.0, LIGHT_Y, 6.0), Color(0.9, 0.85, 0.6), 0.5, 3.0, true)
	_omni("CorridorLightE", Vector3(11.0, LIGHT_Y, 6.0), Color(0.9, 0.85, 0.6), 0.45, 3.0)
	_omni("KitchenLight", Vector3(2.8, LIGHT_Y, 2.5), Color(0.7, 0.9, 0.75), 0.45, 3.6)
	_omni("BedroomLight", Vector3(11.5, LIGHT_Y, 2.5), Color(0.6, 0.65, 1.0), 0.3, 3.4)
	_omni("FloorLampLight", Vector3(4.6, 1.7, 11.4), Color(1.0, 0.75, 0.4), 0.9, 4.2)
	# Bathroom and the east half of the living room stay dark: use the torch.

## Light name, position on the wall face, yaw (deg) so local +Z faces into the room.
func _build_switches() -> void:
	for d in [["HallLight", Vector3(2.9, 1.2, 7.1), 0], ["CorridorLightW", Vector3(3.6, 1.2, 5.1), 0],
			["CorridorLightE", Vector3(10.4, 1.2, 5.1), 0], ["KitchenLight", Vector3(4.3, 1.2, 4.9), 180],
			["BedroomLight", Vector3(12.4, 1.2, 4.9), 180]]:
		var sw := LightSwitch.new()
		sw.name = d[0] + "Switch"
		sw.light = get_node(d[0])
		sw.position = d[1]
		sw.rotation.y = deg_to_rad(d[2])
		add_child(sw)

func _build_items() -> void:
	var torch := Item.new()
	torch.position = Vector3(0.38, 1.04, 10.6)
	torch.rotation.y = deg_to_rad(80)
	add_child(torch)
