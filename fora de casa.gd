extends Node2D

@onready var player = $player

func _ready():
	if GameManager.last_scene == "sala":
		player.global_position = $SpawnFromSala.global_position

