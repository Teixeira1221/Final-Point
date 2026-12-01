extends Node2D

## Zona com pedras - caminho linear para a entrada da gruta

@onready var _player: CharacterBody2D = $player
@onready var _exit_area: Area2D = $ExitArea

func _ready() -> void:
	GameManager.set_game_state(GameManager.GameState.EXPLORATION)
	_connect_signals()
	
	# Tocar música de fundo
	MusicManager.play_background_music("res://music/rock_area_theme.ogg")

func _connect_signals() -> void:
	_exit_area.body_entered.connect(_on_exit_area_entered)

func _on_exit_area_entered(body: Node) -> void:
	if body.is_in_group("player"):
		_transition_to_cave_entrance()

func _transition_to_cave_entrance() -> void:
	GameManager.set_game_state(GameManager.GameState.TRANSITION)
	GameManager.message_requested.emit("Entrada da gruta à vista...", 2.0)
	await get_tree().create_timer(2.0).timeout
	Transition.fade_to_scene("res://scenes/Boss_Arena_Final_Fake.tscn")
