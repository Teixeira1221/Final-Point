extends CanvasLayer

## Menu de Save Point estilo Dark Souls — criado totalmente por código.

const BG_COLOR       := Color(0.04, 0.04, 0.06, 0.88)
const PANEL_COLOR    := Color(0.08, 0.08, 0.10, 0.97)
const GOLD           := Color(0.95, 0.80, 0.20)
const TEXT_COLOR     := Color(0.90, 0.88, 0.82)
const BTN_NORMAL     := Color(0.14, 0.13, 0.16)
const BTN_HOVER      := Color(0.26, 0.24, 0.18)

var _panel: PanelContainer
var _stats_panel: Control
var _lbl_points: Label
var _lbl_vida_level: Label
var _lbl_forca_level: Label
var _travel_panel: Control
var _checkpoint_list_node: Control

func _ready() -> void:
	add_to_group("save_point_menu")
	layer = 129
	get_tree().paused = true
	process_mode = Node.PROCESS_MODE_ALWAYS
	Input.set_mouse_mode(Input.MOUSE_MODE_VISIBLE)

	# Overlay escuro
	var overlay := ColorRect.new()
	overlay.color = BG_COLOR
	overlay.set_anchors_preset(Control.PRESET_FULL_RECT)
	overlay.mouse_filter = Control.MOUSE_FILTER_STOP
	add_child(overlay)

	# Painel central
	_panel = PanelContainer.new()
	_panel.set_anchors_preset(Control.PRESET_CENTER)
	_panel.custom_minimum_size = Vector2(340, 280)
	_panel.position = Vector2(-170, -140)
	_style_panel(_panel, PANEL_COLOR, GOLD)
	add_child(_panel)

	var vbox := VBoxContainer.new()
	vbox.add_theme_constant_override("separation", 14)
	vbox.set_anchors_preset(Control.PRESET_FULL_RECT)
	_panel.add_child(vbox)

	# Padding top
	var pad := Control.new()
	pad.custom_minimum_size = Vector2(0, 10)
	vbox.add_child(pad)

	# Título
	var title := Label.new()
	title.text = "Ponto de Descanso"
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.add_theme_color_override("font_color", GOLD)
	title.add_theme_font_size_override("font_size", 20)
	vbox.add_child(title)

	var sep := HSeparator.new()
	vbox.add_child(sep)

	# Botão Evoluir Estatísticas
	var btn_stats := _make_button("Evoluir Estatisticas")
	btn_stats.pressed.connect(_toggle_stats_panel)
	vbox.add_child(btn_stats)

	# Botão Viajar
	var btn_travel := _make_button("Viajar")
	btn_travel.pressed.connect(_toggle_travel_panel)
	vbox.add_child(btn_travel)

	# Botão Sair e Guardar
	var btn_save := _make_button("Sair e Guardar")
	btn_save.pressed.connect(_on_save_and_quit)
	vbox.add_child(btn_save)

	# Botão Fechar
	var btn_close := _make_button("Fechar")
	btn_close.pressed.connect(_close)
	vbox.add_child(btn_close)

	# Painel de stats (escondido inicialmente)
	_build_stats_panel()
	
	# Painel de viagem (escondido inicialmente)
	_build_travel_panel()


func _build_stats_panel() -> void:
	_stats_panel = PanelContainer.new()
	_stats_panel.set_anchors_preset(Control.PRESET_CENTER)
	_stats_panel.custom_minimum_size = Vector2(320, 240)
	_stats_panel.position = Vector2(190, -120)
	_style_panel(_stats_panel, PANEL_COLOR, GOLD)
	_stats_panel.visible = false
	add_child(_stats_panel)

	var vb := VBoxContainer.new()
	vb.add_theme_constant_override("separation", 12)
	_stats_panel.add_child(vb)

	var pad := Control.new()
	pad.custom_minimum_size = Vector2(0, 8)
	vb.add_child(pad)

	var t := Label.new()
	t.text = "Evoluir Estatisticas"
	t.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	t.add_theme_color_override("font_color", GOLD)
	t.add_theme_font_size_override("font_size", 16)
	vb.add_child(t)

	_lbl_points = Label.new()
	_lbl_points.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_lbl_points.add_theme_color_override("font_color", TEXT_COLOR)
	vb.add_child(_lbl_points)

	vb.add_child(HSeparator.new())

	# Linha Vida
	var hb_vida := HBoxContainer.new()
	hb_vida.add_theme_constant_override("separation", 8)
	_lbl_vida_level = Label.new()
	_lbl_vida_level.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_lbl_vida_level.add_theme_color_override("font_color", TEXT_COLOR)
	hb_vida.add_child(_lbl_vida_level)
	var btn_vida := Button.new()
	btn_vida.text = " + "
	_style_btn(btn_vida)
	btn_vida.pressed.connect(func(): _invest("vida"))
	hb_vida.add_child(btn_vida)
	vb.add_child(hb_vida)

	# Linha Força
	var hb_forca := HBoxContainer.new()
	hb_forca.add_theme_constant_override("separation", 8)
	_lbl_forca_level = Label.new()
	_lbl_forca_level.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_lbl_forca_level.add_theme_color_override("font_color", TEXT_COLOR)
	hb_forca.add_child(_lbl_forca_level)
	var btn_forca := Button.new()
	btn_forca.text = " + "
	_style_btn(btn_forca)
	btn_forca.pressed.connect(func(): _invest("forca"))
	hb_forca.add_child(btn_forca)
	vb.add_child(hb_forca)

	var btn_back := _make_button("Voltar")
	btn_back.pressed.connect(func(): _stats_panel.visible = false)
	vb.add_child(btn_back)

	_refresh_stats_labels()


func _refresh_stats_labels() -> void:
	if _lbl_points == null:
		return
	_lbl_points.text = "Pontos disponíveis: %d" % GameManager.stat_points
	_lbl_vida_level.text = "Vida  Nv.%d  (+%d HP)" % [GameManager.stat_vida, GameManager.stat_vida * 10]
	_lbl_forca_level.text = "Força  Nv.%d  (+%d Dano)" % [GameManager.stat_forca, GameManager.stat_forca * 2]


func _invest(stat: String) -> void:
	if stat == "vida":
		GameManager.invest_vida(1)
	else:
		GameManager.invest_forca(1)
	_refresh_stats_labels()


func _toggle_stats_panel() -> void:
	_stats_panel.visible = not _stats_panel.visible
	if _stats_panel.visible:
		_refresh_stats_labels()

func _toggle_travel_panel() -> void:
	_travel_panel.visible = not _travel_panel.visible
	if _travel_panel.visible:
		_stats_panel.visible = false # Fechar o outro painel se estiver aberto
		_refresh_travel_list()

func _build_travel_panel() -> void:
	_travel_panel = PanelContainer.new()
	_travel_panel.set_anchors_preset(Control.PRESET_CENTER)
	_travel_panel.custom_minimum_size = Vector2(320, 240)
	_travel_panel.position = Vector2(190, -120)
	_style_panel(_travel_panel, PANEL_COLOR, GOLD)
	_travel_panel.visible = false
	add_child(_travel_panel)
	
	var vb := VBoxContainer.new()
	vb.add_theme_constant_override("separation", 12)
	_travel_panel.add_child(vb)
	
	var t := Label.new()
	t.text = "Viajar para..."
	t.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	t.add_theme_color_override("font_color", GOLD)
	t.add_theme_font_size_override("font_size", 16)
	vb.add_child(t)
	
	var scroll := ScrollContainer.new()
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	vb.add_child(scroll)
	
	_checkpoint_list_node = VBoxContainer.new()
	_checkpoint_list_node.name = "CheckpointList"
	_checkpoint_list_node.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	scroll.add_child(_checkpoint_list_node)
	
	var btn_back := _make_button("Voltar")
	btn_back.pressed.connect(func(): _travel_panel.visible = false)
	vb.add_child(btn_back)

func _refresh_travel_list() -> void:
	var list = _checkpoint_list_node
	if not list: return
	# Limpar lista
	for child in list.get_children():
		child.queue_free()
	
	if GameManager.unlocked_checkpoints.size() == 0:
		var lbl = Label.new()
		lbl.text = "Nenhum local desbloqueado"
		lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		list.add_child(lbl)
		return
		
	for cp in GameManager.unlocked_checkpoints:
		var btn = _make_button(cp.name)
		btn.pressed.connect(func(): _teleport_to(cp))
		list.add_child(btn)

func _teleport_to(checkpoint: Dictionary) -> void:
	print("Teleporting to: ", checkpoint.name)
	get_tree().paused = false
	GameManager.set_checkpoint(checkpoint.scene, checkpoint.node)
	GameManager.save_game() # Garantir que o progresso é guardado antes de ir
	Transition.fade_to_scene(checkpoint.scene)
	queue_free()


func _on_save_and_quit() -> void:
	GameManager.save_game()
	get_tree().paused = false
	Transition.fade_to_scene("res://menu_principal.tscn")
	queue_free()


func _close() -> void:
	get_tree().paused = false
	queue_free()


func _make_button(txt: String) -> Button:
	var b := Button.new()
	b.text = txt
	_style_btn(b)
	return b


func _style_btn(b: Button) -> void:
	b.add_theme_color_override("font_color", TEXT_COLOR)
	b.add_theme_color_override("font_hover_color", GOLD)
	b.add_theme_font_size_override("font_size", 15)
	var sn := StyleBoxFlat.new()
	sn.bg_color = BTN_NORMAL
	sn.border_color = Color(0.3, 0.28, 0.20)
	sn.set_border_width_all(1)
	sn.set_corner_radius_all(4)
	b.add_theme_stylebox_override("normal", sn)
	var sh := StyleBoxFlat.new()
	sh.bg_color = BTN_HOVER
	sh.border_color = GOLD
	sh.set_border_width_all(1)
	sh.set_corner_radius_all(4)
	b.add_theme_stylebox_override("hover", sh)
	b.add_theme_stylebox_override("pressed", sh)


func _style_panel(p: PanelContainer, bg: Color, border: Color) -> void:
	var s := StyleBoxFlat.new()
	s.bg_color = bg
	s.border_color = border
	s.set_border_width_all(2)
	s.set_corner_radius_all(6)
	s.content_margin_left = 16
	s.content_margin_right = 16
	s.content_margin_top = 10
	s.content_margin_bottom = 16
	p.add_theme_stylebox_override("panel", s)
