extends SceneTree
# Diagnostic only: render the real Garage Lobby from eight camera positions.
# Run under Xvfb (not --headless). Output: SHOT_DIR or garage-screenshots.
const LEVEL := "res://scenes/levels/garage_lobby.tscn"
const Player := preload("res://scripts/player/player.gd")
# [name, player position (feet), yaw, pitch]. Yaw 0 faces north (-Z), PI/2 west (-X), -PI/2 east (+X), PI south (+Z).
# Positions are based on garage_lobby.gd / lobby_exterior.gd geometry.
var shots := [
  ["01_overview_spawn", null, null, -0.05],
  ["02_rack_workzone", Vector3(3.6, 0.05, 3.2), PI / 2.0, -0.05],
  ["03_board_desk", Vector3(7.0, 0.05, 5.3), -PI / 2.0, -0.05],
  ["04_lockers", Vector3(3.65, 0.05, 6.6), PI, -0.05],
  ["05_crates_closeup", Vector3(3.0, 0.05, 6.9), 2.2, -0.3],
  ["06_ceiling_lamps", Vector3(6.5, 0.05, 5.0), PI / 2.0, 0.5],
  ["07_lintel_above_gate", Vector3(7.5, 0.05, 3.0), 0.0, 0.45],
  ["08_gate_exterior", Vector3(11.5, 0.05, -2.2), 2.07, 0.0],
]
func _initialize() -> void:
  call_deferred("_run")
func _fail(msg: String) -> void:
  push_error(msg)
  print("ERROR: ", msg)
  quit(2)
func _run() -> void:
  var packed := load(LEVEL) as PackedScene
  if packed == null:
    _fail("cannot load " + LEVEL)
    return
  var holder := Node3D.new()
  holder.name = "ShotWorld"
  root.add_child(holder)
  var level = packed.instantiate()
  if level == null or not level.has_method("get_spawn_position"):
    _fail("scene is not the garage lobby: " + str(level))
    return
  holder.add_child(level)
  var player := Player.new()
  holder.add_child(player)
  player.global_position = level.get_spawn_position()
  player.rotation.y = level.get_spawn_yaw()
  player.set_physics_process(false)
  var cam := player._head as Camera3D
  if cam == null:
    _fail("player has no Camera3D head")
    return
  cam.make_current()
  for i in 30:
    await process_frame
  for h in get_nodes_in_group("hud"):
    if h is CanvasItem:
      h.visible = false
  shots[0][1] = player.global_position
  shots[0][2] = player.rotation.y
  var seen := {}
  for s in shots:
    seen["%s|%s|%s" % [s[1], s[2], s[3]]] = true
  if seen.size() != shots.size():
    _fail("camera positions are not unique: %d of %d" % [seen.size(), shots.size()])
    return
  var dir := OS.get_environment("SHOT_DIR")
  if dir == "":
    dir = "garage-screenshots"
  var output_dir := dir if dir.is_absolute_path() else ProjectSettings.globalize_path("res://").path_join(dir)
  var mkdir_err := DirAccess.make_dir_recursive_absolute(output_dir)
  if mkdir_err != OK and mkdir_err != ERR_ALREADY_EXISTS:
    _fail("cannot create screenshot directory: " + output_dir + " (" + error_string(mkdir_err) + ")")
    return
  var saved: Array[String] = []
  for s in shots:
    player.global_position = s[1]
    player.velocity = Vector3.ZERO
    player.rotation.y = s[2]
    cam.rotation.x = s[3]
    for i in 10:
      await process_frame
    await RenderingServer.frame_post_draw
    await RenderingServer.frame_post_draw
    var img := root.get_texture().get_image()
    if img == null or img.is_empty():
      print("ERROR: empty image for ", s[0])
      continue
    if img.get_size() != Vector2i(1280, 720):
      print("ERROR: ", s[0], " is ", img.get_size(), ", expected exactly 1280x720")
      continue
    var path := output_dir.path_join("%s.png" % s[0])
    var err := img.save_png(path)
    if err != OK:
      print("ERROR: cannot save ", path, " (", error_string(err), ")")
      continue
    saved.append(path)
    print("saved ", path, " cam ", cam.global_position, " yaw ", snappedf(s[2], 0.01), " pitch ", s[3])
  print("saved files:")
  for p in saved:
    print("  ", p)
  print("total screenshots: ", saved.size(), " of ", shots.size())
  quit(0 if saved.size() == shots.size() else 1)
