extends Node2D

@onready var player = $player

func _ready():
	if GameManager.last_scene == "quarto":
		player.global_position = $SpawnFromQuarto.global_position
	if GameManager.last_scene == "fora de casa":
		player.global_position = $SpawnFromFora.global_position
