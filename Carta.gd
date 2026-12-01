extends Area2D

@onready var indicador: Panel = $"../CanvasLayer/IndicadorE"
@onready var caixa_texto: Panel = $"../CanvasLayer/CaixaTexto"
@onready var texto_label: Label = $"../CanvasLayer/CaixaTexto/Label"

var dialogo_aberto := false
var label_indicador: Label
var label_titulo: Label
var label_fechar: Label

const TEXTO_CARTA := "Não te posso dizer quem sou, porém posso te dizer o que se passou.\n\nO líder Z da comunidade Dicionário mandou as letras  'A' e 'T'  matar os teus pais com uma denúncia anónima de homicídio e tentativa de esconder o corpo da vítima.\n\nEncontra-me na  Gruta da Leitura  caso queiras saber o que realmente aconteceu."

func _ready():
	monitoring = true
	monitorable = true
	indicador.visible = false
	caixa_texto.visible = false

	_construir_indicador()
	_construir_dialogo()

func _construir_indicador():
	var estilo_ind := StyleBoxFlat.new()
	estilo_ind.bg_color = Color(0.07, 0.06, 0.04, 0.92)
	estilo_ind.border_color = Color(0.85, 0.75, 0.35)
	estilo_ind.set_border_width_all(2)
	estilo_ind.set_corner_radius_all(8)
	estilo_ind.content_margin_left = 14.0
	estilo_ind.content_margin_right = 14.0
	estilo_ind.content_margin_top = 7.0
	estilo_ind.content_margin_bottom = 7.0
	indicador.add_theme_stylebox_override("panel", estilo_ind)
	indicador.custom_minimum_size = Vector2(160, 36)

	label_indicador = Label.new()
	label_indicador.set_anchors_preset(Control.PRESET_FULL_RECT)
	label_indicador.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label_indicador.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	label_indicador.text = "[ E ]  Ler carta"
	label_indicador.add_theme_font_size_override("font_size", 13)
	label_indicador.add_theme_color_override("font_color", Color(1.0, 0.95, 0.55))
	indicador.add_child(label_indicador)

func _construir_dialogo():
	var vp := get_viewport().get_visible_rect().size
	var largura := vp.x * 0.60
	var altura := vp.y * 0.62
	caixa_texto.set_size(Vector2(largura, altura))
	caixa_texto.position = Vector2((vp.x - largura) / 2.0, (vp.y - altura) / 2.0)

	var estilo_painel := StyleBoxFlat.new()
	estilo_painel.bg_color = Color(0.07, 0.04, 0.03, 0.97)
	estilo_painel.border_color = Color(0.8, 0.68, 0.35)
	estilo_painel.set_border_width_all(3)
	estilo_painel.set_corner_radius_all(5)
	caixa_texto.add_theme_stylebox_override("panel", estilo_painel)

	label_titulo = Label.new()
	label_titulo.layout_mode = 1
	label_titulo.set_anchors_preset(Control.PRESET_TOP_WIDE)
	label_titulo.offset_top = 18.0
	label_titulo.offset_bottom = 52.0
	label_titulo.offset_left = 20.0
	label_titulo.offset_right = -20.0
	label_titulo.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label_titulo.text = "— Carta Anónima —"
	label_titulo.add_theme_font_size_override("font_size", 16)
	label_titulo.add_theme_color_override("font_color", Color(0.9, 0.78, 0.38))
	caixa_texto.add_child(label_titulo)

	var separador := Panel.new()
	separador.layout_mode = 1
	separador.set_anchors_preset(Control.PRESET_TOP_WIDE)
	separador.offset_top = 54.0
	separador.offset_bottom = 57.0
	separador.offset_left = 20.0
	separador.offset_right = -20.0
	var estilo_sep := StyleBoxFlat.new()
	estilo_sep.bg_color = Color(0.8, 0.68, 0.35, 0.5)
	separador.add_theme_stylebox_override("panel", estilo_sep)
	caixa_texto.add_child(separador)

	texto_label.set_anchors_preset(Control.PRESET_FULL_RECT)
	texto_label.offset_left = 28.0
	texto_label.offset_top = 68.0
	texto_label.offset_right = -28.0
	texto_label.offset_bottom = -52.0
	texto_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	texto_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	texto_label.vertical_alignment = VERTICAL_ALIGNMENT_TOP
	texto_label.add_theme_font_size_override("font_size", 15)
	texto_label.add_theme_color_override("font_color", Color(0.93, 0.90, 0.82))
	texto_label.text = TEXTO_CARTA

	label_fechar = Label.new()
	label_fechar.layout_mode = 1
	label_fechar.set_anchors_preset(Control.PRESET_BOTTOM_WIDE)
	label_fechar.offset_top = -38.0
	label_fechar.offset_bottom = -10.0
	label_fechar.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label_fechar.text = "[ E ]  Fechar"
	label_fechar.add_theme_font_size_override("font_size", 12)
	label_fechar.add_theme_color_override("font_color", Color(0.6, 0.55, 0.4))
	caixa_texto.add_child(label_fechar)

func _process(_delta):
	var jogador_perto := false
	for corpo in get_overlapping_bodies():
		if corpo.name == "player":
			jogador_perto = true

	if not dialogo_aberto:
		_posicionar_indicador()
		indicador.visible = jogador_perto

	if jogador_perto and Input.is_action_just_pressed("interagir"):
		_alternar_dialogo()

func _posicionar_indicador():
	var canvas_xf := get_viewport().get_canvas_transform()
	var pos_ecra := canvas_xf * global_position
	var tam := indicador.custom_minimum_size
	indicador.position = pos_ecra + Vector2(-tam.x / 2.0, -52.0)

func _alternar_dialogo():
	dialogo_aberto = !dialogo_aberto
	caixa_texto.visible = dialogo_aberto
	indicador.visible = not dialogo_aberto
