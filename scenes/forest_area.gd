extends Node2D

## Área da floresta onde o jogador encontra papéis da história

@onready var _player: CharacterBody2D = $player
@onready var _exit_area: Area2D = $ExitArea
@onready var _back_area: Area2D = $BackArea
@onready var _right_area: Area2D = $RightArea

var _papers: Array[Node] = []

func _ready() -> void:
	GameManager.set_game_state(GameManager.GameState.EXPLORATION)
	_setup_papers()
	_connect_signals()

func _setup_papers() -> void:
	# Encontrar todos os papéis na cena
	_papers = get_tree().get_nodes_in_group("story_paper")
	
	# Desativar papéis já coletados
	for paper in _papers:
		if GameManager.is_paper_collected(paper.paper_id):
			paper.queue_free()
	
	print("Found ", _papers.size(), " papers in forest")

func _connect_signals() -> void:
	_exit_area.body_entered.connect(_on_exit_area_entered)
	_back_area.body_entered.connect(_on_back_area_entered)
	_right_area.body_entered.connect(_on_right_area_entered)

func _on_exit_area_entered(body: Node) -> void:
	if body.is_in_group("player"):
		if _all_papers_collected():
			_transition_to_next_area()
		else:
			GameManager.message_requested.emit("Encontra todos os papéis antes de continuar.", 3.0)

func _on_back_area_entered(body: Node) -> void:
	if body.is_in_group("player"):
		_transition_back_to_arena()

func _all_papers_collected() -> bool:
	return _papers.size() == 0 or GameManager.get_collected_papers_count() >= 3

func _transition_back_to_arena() -> void:
	GameManager.set_game_state(GameManager.GameState.TRANSITION)
	GameManager.message_requested.emit("Voltando para a arena anterior...", 2.0)
	await get_tree().create_timer(2.0).timeout
	Transition.fade_to_scene("res://BATTLE A.tscn")

func _on_right_area_entered(body: Node) -> void:
	if body.is_in_group("player"):
		_transition_to_boss_arena_2()

func _transition_to_next_area() -> void:
	GameManager.set_game_state(GameManager.GameState.TRANSITION)
	GameManager.message_requested.emit("A floresta foi explorada. A seguir...", 2.0)
	await get_tree().create_timer(2.0).timeout
	Transition.fade_to_scene("res://scenes/Boss_Arena_2.tscn")

func _transition_to_boss_arena_2() -> void:
	GameManager.set_game_state(GameManager.GameState.TRANSITION)
	GameManager.message_requested.emit("Indo para a arena do Boss T...", 2.0)
	await get_tree().create_timer(2.0).timeout
	Transition.fade_to_scene("res://scenes/Boss_Arena_2.tscn")
