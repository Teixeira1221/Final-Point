extends Node2D

@onready var player = $player

func _ready():
	GameManager.set_game_state(GameManager.GameState.EXPLORATION)
	if GameManager.last_scene == "sala":
		player.global_position = $SpawnFromSala.global_position
