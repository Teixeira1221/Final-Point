extends Area2D

@onready var indicador: Panel = $"../CanvasLayer/IndicadorSubir"

var _jogador_perto := false

func _ready() -> void:
	monitoring = true
	monitorable = true
	if indicador:
		_configurar_indicador()
		indicador.visible = false

func _process(_delta: float) -> void:
	_atualizar_jogador_perto()
	if indicador:
		_posicionar_indicador()
		indicador.visible = _jogador_perto

	if _jogador_perto and Input.is_action_just_pressed("interagir"):
		GameManager.last_scene = "fora de casa"
		Transition.fade_to_scene("res://CasadoA.tscn")

func _atualizar_jogador_perto() -> void:
	_jogador_perto = false
	for corpo in get_overlapping_bodies():
		if corpo.name == "player":
			_jogador_perto = true
			return

func _configurar_indicador() -> void:
	var estilo := StyleBoxFlat.new()
	estilo.bg_color = Color(0.07, 0.06, 0.04, 0.92)
	estilo.border_color = Color(0.85, 0.75, 0.35)
	estilo.set_border_width_all(2)
	estilo.set_corner_radius_all(8)
	estilo.content_margin_left = 14.0
	estilo.content_margin_right = 14.0
	estilo.content_margin_top = 7.0
	estilo.content_margin_bottom = 7.0
	indicador.add_theme_stylebox_override("panel", estilo)
	indicador.custom_minimum_size = Vector2(160, 36)

	var label := Label.new()
	label.set_anchors_preset(Control.PRESET_FULL_RECT)
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	label.text = "[ E ]  SUBIR"
	label.add_theme_font_size_override("font_size", 13)
	label.add_theme_color_override("font_color", Color(1.0, 0.95, 0.55))
	indicador.add_child(label)

func _posicionar_indicador() -> void:
	var canvas_xf := get_viewport().get_canvas_transform()
	var world_pos := _get_ponto_prompt()

	var player := GameManager.get_player_node()
	if player and _jogador_perto:
		world_pos = player.global_position + Vector2(0, -62)

	var pos_ecra := canvas_xf * world_pos
	var tam := indicador.custom_minimum_size
	indicador.position = pos_ecra + Vector2(-tam.x / 2.0, -tam.y - 10.0)


func _get_ponto_prompt() -> Vector2:
	var col := get_node_or_null("CollisionShape2D8aef") as CollisionShape2D
	if col:
		return col.global_position + Vector2(0, -90)
	return global_position + Vector2(0, -40)

