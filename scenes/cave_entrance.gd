extends Node2D

## Entrada da gruta - caminho linear para a arena final

@onready var _player: CharacterBody2D = $player
@onready var _exit_area: Area2D = $ExitArea

func _ready() -> void:
	GameManager.set_game_state(GameManager.GameState.EXPLORATION)
	_connect_signals()
	
	# Música tensa para a entrada da gruta
	MusicManager.play_background_music("res://music/cave_entrance_theme.ogg")

func _connect_signals() -> void:
	_exit_area.body_entered.connect(_on_exit_area_entered)

func _on_exit_area_entered(body: Node) -> void:
	if body.is_in_group("player"):
		_transition_to_final_arena()

func _transition_to_final_arena() -> void:
	GameManager.set_game_state(GameManager.GameState.TRANSITION)
	GameManager.message_requested.emit("A arena final está próxima...", 2.0)
	await get_tree().create_timer(2.0).timeout
	Transition.fade_to_scene("res://scenes/boss_arena_final_fake.tscn")
