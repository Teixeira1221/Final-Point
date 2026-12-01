extends Area2D

## Pedra interativa na Rock_Area — abre menu de texto ao pressionar E

var _player_near: bool = false
var _menu_open: bool = false
var _menu_instance: CanvasLayer = null

func _ready() -> void:
	body_entered.connect(_on_body_entered)
	body_exited.connect(_on_body_exited)

func _on_body_entered(body: Node) -> void:
	if body.is_in_group("player"):
		_player_near = true
		_show_hint()

func _on_body_exited(body: Node) -> void:
	if body.is_in_group("player"):
		_player_near = false
		_hide_hint()

func _show_hint() -> void:
	GameManager.message_requested.emit("Pressiona [E] para interagir com a pedra", 2.0)

func _hide_hint() -> void:
	pass

func _process(_delta: float) -> void:
	if _player_near and Input.is_action_just_pressed("interagir") and not _menu_open:
		_open_text_menu()

func _open_text_menu() -> void:
	if _menu_instance != null:
		return
	_menu_open = true
	get_tree().paused = true
	
	var menu_scene := preload("res://ui/rock_text_menu.gd")
	_menu_instance = CanvasLayer.new()
	_menu_instance.set_script(menu_scene)
	_menu_instance.layer = 20
	get_tree().current_scene.add_child(_menu_instance)
	
	# Esperar fechar
	await _menu_instance.tree_exited
	_menu_open = false
	get_tree().paused = false
