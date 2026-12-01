extends Node2D

## Colocado na arena após a morte do boss. Deteta o player por proximidade
## e abre o menu de save point quando o player prime [E].

var _prompt_ui: Control = null
var _player: CharacterBody2D = null
const INTERACTION_DISTANCE := 80.0

func _ready() -> void:
	add_to_group("save_point_interact")
	# Encontrar o player
	call_deferred("_find_player")


func _find_player() -> void:
	var players = get_tree().get_nodes_in_group("player")
	if players.size() > 0:
		_player = players[0] as CharacterBody2D
		print("Player found: ", _player.name)


func _process(_delta: float) -> void:
	if _player == null:
		_find_player()
		return
	
	var distance := global_position.distance_to(_player.global_position)
	var near := distance <= INTERACTION_DISTANCE
	
	# Controlar UI baseado na distância
	if near and _prompt_ui == null:
		_show_prompt()
	elif not near and _prompt_ui != null:
		_hide_prompt()
	
	# Verificar input
	if near and Input.is_action_just_pressed("interagir"):
		_open_menu()


func _show_prompt() -> void:
	if _prompt_ui != null:
		return
	
	# Criar UI para o prompt
	_prompt_ui = Control.new()
	_prompt_ui.set_anchors_preset(Control.PRESET_CENTER)
	_prompt_ui.position = Vector2(-100, -200)
	_prompt_ui.custom_minimum_size = Vector2(200, 40)
	
	# Painel de fundo
	var panel := Panel.new()
	panel.set_anchors_preset(Control.PRESET_FULL_RECT)
	_style_prompt_panel(panel)
	_prompt_ui.add_child(panel)
	
	# Texto
	var label := Label.new()
	label.text = "Pressiona [E] para descansar"
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	label.add_theme_color_override("font_color", Color.WHITE)
	label.add_theme_font_size_override("font_size", 14)
	label.set_anchors_preset(Control.PRESET_FULL_RECT)
	_prompt_ui.add_child(label)
	
	# Adicionar à cena atual
	get_tree().current_scene.add_child(_prompt_ui)


func _hide_prompt() -> void:
	if _prompt_ui != null and is_instance_valid(_prompt_ui):
		_prompt_ui.queue_free()
		_prompt_ui = null


func _style_prompt_panel(panel: Panel) -> void:
	var style := StyleBoxFlat.new()
	style.bg_color = Color(0.1, 0.1, 0.15, 0.9)
	style.border_color = Color(0.8, 0.7, 0.3)
	style.set_border_width_all(2)
	style.set_corner_radius_all(6)
	panel.add_theme_stylebox_override("panel", style)


func _open_menu() -> void:
	if get_tree().get_nodes_in_group("save_point_menu").size() > 0:
		return
	
	# Regenerar vida do player
	if _player and _player.has_method("heal"):
		_player.heal(_player.max_health)
		GameManager.message_requested.emit("Vida restaurada!", 2.0)
	elif _player and _player.has_method("restore_health"):
		_player.restore_health()
		GameManager.message_requested.emit("Vida restaurada!", 2.0)
	
	var menu: Node = load("res://ui/save_point_menu.gd").new()
	get_tree().current_scene.add_child(menu)
