extends Node2D

const SCENE_PATH := "res://CasadoA.tscn"

@onready var player = $player


func _ready() -> void:
	GameManager.flush_pending_death_message()
	if GameManager.last_scene == "fora de casa":
		player.global_position = $SpawnFromFora.global_position
	elif GameManager.last_scene == "quartodoA":
		player.global_position = $SpawnFromQuarto.global_position
	elif GameManager.last_scene == "BATTLE A" and GameManager.checkpoint_scene_path == SCENE_PATH:
		var sp := get_node_or_null(NodePath(GameManager.checkpoint_spawn_node_name))
		if sp:
			player.global_position = sp.global_position
	if player.has_method("reset_stats_for_spawn") and GameManager.last_scene == "BATTLE A":
		player.reset_stats_for_spawn()
