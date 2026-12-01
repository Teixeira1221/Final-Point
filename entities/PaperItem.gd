extends Node2D

## Item de papel colecionável

@export var story_text: String = "Texto da história aqui..."
@export var paper_id: String = "paper_001"

var _player_near: bool = false
var _ui_panel: CanvasLayer = null
var _is_reading: bool = false

func _ready() -> void:
	add_to_group("story_paper")
	add_to_group("interactable")
	
	# Setup collision detection
	var area = Area2D.new()
	area.name = "Area2D"
	area.collision_layer = 0
	area.collision_mask = 2147483647
	add_child(area)
	
	var shape = CollisionShape2D.new()
	var rect = RectangleShape2D.new()
	rect.size = Vector2(30, 30)
	shape.shape = rect
	area.add_child(shape)
	
	area.body_entered.connect(_on_player_entered)
	area.body_exited.connect(_on_player_exited)

func _physics_process(_delta: float) -> void:
	if _player_near and Input.is_action_just_pressed("interagir"):
		_start_reading()

func _on_player_entered(body: Node) -> void:
	if body.is_in_group("player"):
		_player_near = true
		GameManager.message_requested.emit("Pressiona [E] para ler", 2.0)

func _on_player_exited(body: Node) -> void:
	if body.is_in_group("player"):
		_player_near = false

func _start_reading() -> void:
	if _is_reading:
		return
	
	_is_reading = true
	GameManager.set_game_state(GameManager.GameState.CUTSCENE)
	_create_story_ui()

func _create_story_ui() -> void:
	_ui_panel = CanvasLayer.new()
	_ui_panel.layer = 20
	
	var panel = Panel.new()
	panel.position = Vector2(0, 50)  # Top of screen with some margin
	panel.set_anchors_preset(Control.PRESET_TOP_WIDE)
	panel.custom_minimum_size = Vector2(800, 300)
	panel.position = Vector2(0, 50)
	_style_panel(panel)
	_ui_panel.add_child(panel)
	
	var vbox = VBoxContainer.new()
	vbox.set_anchors_preset(Control.PRESET_FULL_RECT)
	vbox.add_theme_constant_override("margin_left", 40)
	vbox.add_theme_constant_override("margin_right", 40)
	vbox.add_theme_constant_override("margin_top", 40)
	vbox.add_theme_constant_override("margin_bottom", 40)
	panel.add_child(vbox)
	
	var title = Label.new()
	title.text = "Papel Encontrado"
	title.add_theme_font_size_override("font_size", 24)
	title.add_theme_color_override("font_color", Color.YELLOW)
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	vbox.add_child(title)
	
	vbox.add_child(HSeparator.new())
	
	var text_label = RichTextLabel.new()
	text_label.bbcode_enabled = true
	text_label.text = "[color=white][font_size=20]" + story_text + "[/font_size][/color]"
	text_label.fit_content = true
	text_label.custom_minimum_size = Vector2(720, 150)
	text_label.add_theme_font_size_override("normal_font_size", 20)
	vbox.add_child(text_label)
	
	var close_btn = Button.new()
	close_btn.text = "Fechar [E]"
	close_btn.custom_minimum_size = Vector2(120, 40)
	close_btn.pressed.connect(_close_story)
	_style_button(close_btn)
	vbox.add_child(close_btn)
	
	get_tree().current_scene.add_child(_ui_panel)
	set_process_input(true)

func _input(event: InputEvent) -> void:
	if _is_reading and event is InputEventKey and event.pressed:
		if event.keycode == KEY_E:
			_close_story()

func _close_story() -> void:
	if _ui_panel and is_instance_valid(_ui_panel):
		_ui_panel.queue_free()
		_ui_panel = null
	_is_reading = false
	GameManager.set_game_state(GameManager.GameState.EXPLORATION)
	GameManager.mark_paper_collected(paper_id)

func _style_panel(panel: Panel) -> void:
	var style = StyleBoxFlat.new()
	style.bg_color = Color(0.05, 0.05, 0.1, 0.95)
	style.border_color = Color(0.8, 0.7, 0.3)
	style.set_border_width_all(3)
	style.set_corner_radius_all(8)
	panel.add_theme_stylebox_override("panel", style)

func _style_button(btn: Button) -> void:
	var style_normal = StyleBoxFlat.new()
	style_normal.bg_color = Color(0.2, 0.15, 0.1, 0.8)
	style_normal.border_color = Color(0.7, 0.6, 0.3)
	style_normal.set_border_width_all(2)
	style_normal.set_corner_radius_all(4)
	btn.add_theme_stylebox_override("normal", style_normal)
	
	var style_hover = StyleBoxFlat.new()
	style_hover.bg_color = Color(0.3, 0.2, 0.15, 0.9)
	style_hover.border_color = Color(0.9, 0.8, 0.4)
	style_hover.set_border_width_all(2)
	style_hover.set_corner_radius_all(4)
	btn.add_theme_stylebox_override("hover", style_hover)
