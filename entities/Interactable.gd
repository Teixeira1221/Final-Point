extends Node2D

## Base class para todos os objetos interativos do jogo
## Papéis, save points, etc. herdam deste sistema

signal interacted
signal player_entered
signal player_exited

var _player_near: bool = false
var interaction_enabled: bool = true

func _ready() -> void:
	add_to_group("interactable")

func _physics_process(_delta: float) -> void:
	if _player_near and interaction_enabled and Input.is_action_just_pressed("interagir"):
		interact()

func interact() -> void:
	if interaction_enabled:
		interacted.emit()

func _on_area_entered(area: Area2D) -> void:
	if area.get_parent() and area.get_parent().is_in_group("player"):
		_player_near = true
		player_entered.emit()

func _on_area_exited(area: Area2D) -> void:
	if area.get_parent() and area.get_parent().is_in_group("player"):
		_player_near = false
		player_exited.emit()

func set_interaction_enabled(enabled: bool) -> void:
	interaction_enabled = enabled
