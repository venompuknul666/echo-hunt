extends Node3D
# Loads the level, then spawns the player and touch controls into it.

const Player := preload("res://scripts/player/player.gd")
const TouchControls := preload("res://scripts/ui/touch_controls.gd")
const HouseScript := preload("res://scripts/levels/abandoned_house.gd")
const HouseScene := preload("res://scenes/levels/abandoned_house.tscn")

func _ready() -> void:
	var house: HouseScript = HouseScene.instantiate()
	add_child(house)
	var player := Player.new()
	add_child(player)
	player.global_position = house.get_spawn_position()
	player.rotation.y = house.get_spawn_yaw()
	var ui := TouchControls.new()
	ui.player = player
	ui.lamp = house.use_lamp
	ui.use_point = house.use_lamp_point
	add_child(ui)
