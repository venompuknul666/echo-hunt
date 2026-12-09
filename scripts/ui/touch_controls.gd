extends CanvasLayer
# Multitouch: each finger is tracked by its own index.

const RADIUS := 90.0
const SENS := [0.002, 0.004, 0.007]

var player: CharacterBody3D
var _prompt := Label.new()
var _stick_id := -1
var _look_id := -1
var _origin := Vector2.ZERO
var _sens := 1
var _buttons := {} # name -> Panel (background and hit area)
var _labels := {} # name -> Label (text)

func _ready() -> void:
	for n in ["RUN", "CROUCH", "EQUIP", "DROP", "USE", "PICKUP", "SENS", "SLOT1", "SLOT2", "SLOT3"]:
		var b := Panel.new()
		b.size = Vector2(110, 70) if n.begins_with("SLOT") else Vector2(140, 100)
		b.mouse_filter = Control.MOUSE_FILTER_IGNORE
		var style := StyleBoxFlat.new()
		style.bg_color = Color(0.12, 0.14, 0.18, 0.8)
		style.border_color = Color(0.8, 0.85, 0.9)
		style.set_border_width_all(3)
		style.set_corner_radius_all(20)
		b.add_theme_stylebox_override("panel", style)
		var text := Label.new()
		text.text = n
		text.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		text.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		text.add_theme_font_size_override("font_size", 24)
		b.add_child(text)
		text.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		add_child(b)
		_buttons[n] = b
		_labels[n] = text
	_prompt.set_anchors_and_offsets_preset(Control.PRESET_CENTER)
	_prompt.position.y += 70
	_prompt.add_theme_font_size_override("font_size", 28)
	add_child(_prompt)
	get_viewport().size_changed.connect(_layout)
	_layout()
	_refresh()

func _process(_delta: float) -> void:
	_prompt.text = _prompt_text()
	_refresh()

func _prompt_text() -> String:
	if player.notice != "":
		return player.notice
	if player.hidden_in:
		return "USE: " + player.hidden_in.get_prompt()
	if player.target:
		return "USE: " + player.target.get_prompt()
	return "PICK UP: " + player.pickable.get_prompt() if player.pickable else ""

func _layout() -> void:
	var view := get_viewport().get_visible_rect().size
	var area := Rect2(Vector2.ZERO, view)
	if OS.has_feature("android"): # keep clear of notches
		var win := Vector2(DisplayServer.window_get_size())
		var safe := Rect2(DisplayServer.get_display_safe_area())
		if win.x > 0 and win.y > 0:
			area = area.intersection(Rect2(safe.position * view / win, safe.size * view / win))
	var e := area.end
	_buttons["RUN"].position = e - Vector2(170, 130)
	_buttons["CROUCH"].position = e - Vector2(330, 130)
	_buttons["EQUIP"].position = e - Vector2(170, 250)
	_buttons["PICKUP"].position = e - Vector2(490, 250)
	_buttons["DROP"].position = e - Vector2(490, 130)
	for i in 3:
		_buttons["SLOT%d" % (i + 1)].position = Vector2(area.get_center().x - 175 + i * 120, area.position.y + 20)
	_buttons["USE"].position = e - Vector2(330, 250)
	_buttons["SENS"].position = Vector2(e.x - 170, area.position.y + 30)

func _refresh() -> void:
	_labels["RUN"].text = "RUN: ON" if player.sprinting else "RUN: OFF"
	_buttons["RUN"].modulate = Color.YELLOW if player.sprinting else Color.WHITE
	_labels["CROUCH"].text = "STAND" if player.crouching else "CROUCH"
	_labels["PICKUP"].text = "PICK UP"
	_buttons["PICKUP"].modulate = Color.WHITE if player.pickable else Color(1, 1, 1, 0.35)
	_labels["SENS"].text = "SENS %d" % (_sens + 1)
	for i in 3:
		var n := "SLOT%d" % (i + 1)
		_labels[n].add_theme_font_size_override("font_size", 18)
		_labels[n].text = player.inventory[i].kind.left(6).to_upper() if i < player.inventory.size() else "-"
		_buttons[n].modulate = Color.YELLOW if i == player.selected and i < player.inventory.size() else Color.WHITE

func _notification(what: int) -> void:
	# A lost release event must not leave the player walking.
	if what == NOTIFICATION_APPLICATION_FOCUS_OUT or what == NOTIFICATION_APPLICATION_PAUSED:
		_stick_id = -1
		_look_id = -1
		if player:
			player.move_input = Vector2.ZERO

func _input(event: InputEvent) -> void:
	if event is InputEventScreenTouch:
		if event.pressed:
			_press(event.index, event.position)
		elif event.index == _stick_id:
			_stick_id = -1
			player.move_input = Vector2.ZERO
		elif event.index == _look_id:
			_look_id = -1
	elif event is InputEventScreenDrag:
		if event.index == _stick_id:
			player.move_input = ((event.position - _origin) / RADIUS).limit_length(1.0)
		elif event.index == _look_id:
			player.look(event.relative)

func _press(id: int, pos: Vector2) -> void:
	for n in _buttons:
		if _buttons[n].get_rect().has_point(pos):
			_action(n)
			return
	if pos.x < get_viewport().get_visible_rect().size.x * 0.4 and _stick_id == -1:
		_stick_id = id
		_origin = pos
	elif _look_id == -1:
		_look_id = id

func _action(n: String) -> void:
	match n:
		"RUN": # toggle; running while crouched stands up first
			if player.crouching:
				player.toggle_crouch()
			if not player.crouching:
				player.sprinting = not player.sprinting
		"CROUCH": player.toggle_crouch()
		"EQUIP": player.use_equipment()
		"DROP": player.drop()
		"PICKUP": player.take()
		"USE": player.use()
		"SLOT1", "SLOT2", "SLOT3": player.select(n.right(1).to_int() - 1)
		"SENS":
			_sens = (_sens + 1) % SENS.size()
			player.sensitivity = SENS[_sens]
	_refresh()
