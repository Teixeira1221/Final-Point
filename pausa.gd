extends CanvasLayer

var pausa_ativa := false
var overlay_fundo: ColorRect
var overlay_brilho: ColorRect
var painel_pausa: Panel
var painel_config: Panel
var slider_brilho: HSlider
var slider_volume: HSlider
var opcao_resolucao: OptionButton

const RESOLUCOES := [
	Vector2i(1280, 720),
	Vector2i(1920, 1080),
	Vector2i(2560, 1440),
	Vector2i(3840, 2160),
]

func _ready():
	layer = 128
	print("[Pausa] Iniciado com layer 128")
	process_mode = Node.PROCESS_MODE_ALWAYS
	Input.set_mouse_mode(Input.MOUSE_MODE_VISIBLE)
	_construir_overlay_brilho()
	_construir_fundo_pausa()
	_construir_menu_pausa()
	_construir_painel_config()
	painel_pausa.visible = false
	painel_config.visible = false
	overlay_fundo.visible = false
	_carregar_config()

# ── Overlay de brilho (sempre activo) ────────────────────────────────────────

func _construir_overlay_brilho():
	overlay_brilho = ColorRect.new()
	overlay_brilho.set_anchors_preset(Control.PRESET_FULL_RECT)
	overlay_brilho.color = Color(0, 0, 0, 0)
	overlay_brilho.mouse_filter = Control.MOUSE_FILTER_IGNORE
	overlay_brilho.process_mode = Node.PROCESS_MODE_ALWAYS
	add_child(overlay_brilho)

# ── Fundo escuro de pausa ─────────────────────────────────────────────────────

func _construir_fundo_pausa():
	overlay_fundo = ColorRect.new()
	overlay_fundo.set_anchors_preset(Control.PRESET_FULL_RECT)
	overlay_fundo.color = Color(0.0, 0.0, 0.0, 0.70)
	overlay_fundo.mouse_filter = Control.MOUSE_FILTER_STOP
	overlay_fundo.process_mode = Node.PROCESS_MODE_ALWAYS
	add_child(overlay_fundo)

# ── Estilos partilhados ───────────────────────────────────────────────────────

func _estilo_botao_normal() -> StyleBoxFlat:
	var s := StyleBoxFlat.new()
	s.bg_color = Color(0.10, 0.07, 0.06, 0.0)
	s.border_color = Color(0.78, 0.68, 0.45)
	s.set_border_width_all(2)
	s.set_corner_radius_all(22)
	s.content_margin_left = 24.0
	s.content_margin_right = 24.0
	s.content_margin_top = 12.0
	s.content_margin_bottom = 12.0
	return s

func _estilo_botao_hover() -> StyleBoxFlat:
	var s := StyleBoxFlat.new()
	s.bg_color = Color(0.22, 0.15, 0.10, 0.85)
	s.border_color = Color(1.0, 0.88, 0.5)
	s.set_border_width_all(2)
	s.set_corner_radius_all(22)
	s.content_margin_left = 24.0
	s.content_margin_right = 24.0
	s.content_margin_top = 12.0
	s.content_margin_bottom = 12.0
	return s

func _criar_botao(texto: String, metodo: String) -> Button:
	var btn := Button.new()
	btn.text = texto
	btn.custom_minimum_size = Vector2(300, 50)
	btn.add_theme_stylebox_override("normal", _estilo_botao_normal())
	btn.add_theme_stylebox_override("hover", _estilo_botao_hover())
	btn.add_theme_stylebox_override("pressed", _estilo_botao_hover())
	btn.add_theme_stylebox_override("focus", _estilo_botao_normal())
	btn.add_theme_font_size_override("font_size", 18)
	btn.add_theme_color_override("font_color", Color(0.95, 0.92, 0.82))
	btn.add_theme_color_override("font_hover_color", Color(1.0, 0.95, 0.65))
	btn.process_mode = Node.PROCESS_MODE_ALWAYS
	btn.connect("pressed", Callable(self, metodo))
	return btn

# ── Painel principal de pausa ─────────────────────────────────────────────────

func _construir_menu_pausa():
	painel_pausa = Panel.new()
	painel_pausa.set_anchors_preset(Control.PRESET_CENTER)
	painel_pausa.offset_left = -190.0
	painel_pausa.offset_top = -210.0
	painel_pausa.offset_right = 190.0
	painel_pausa.offset_bottom = 210.0
	painel_pausa.process_mode = Node.PROCESS_MODE_ALWAYS

	var estilo_p := StyleBoxFlat.new()
	estilo_p.bg_color = Color(0.07, 0.05, 0.04, 0.97)
	estilo_p.border_color = Color(0.80, 0.68, 0.35)
	estilo_p.set_border_width_all(3)
	estilo_p.set_corner_radius_all(8)
	painel_pausa.add_theme_stylebox_override("panel", estilo_p)
	add_child(painel_pausa)

	var vbox := VBoxContainer.new()
	vbox.set_anchors_preset(Control.PRESET_FULL_RECT)
	vbox.offset_left = 30.0
	vbox.offset_top = 28.0
	vbox.offset_right = -30.0
	vbox.offset_bottom = -28.0
	vbox.add_theme_constant_override("separation", 18)
	vbox.process_mode = Node.PROCESS_MODE_ALWAYS
	painel_pausa.add_child(vbox)

	var titulo := Label.new()
	titulo.text = "PAUSA"
	titulo.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	titulo.add_theme_font_size_override("font_size", 26)
	titulo.add_theme_color_override("font_color", Color(0.9, 0.78, 0.38))
	vbox.add_child(titulo)

	var sep := ColorRect.new()
	sep.custom_minimum_size = Vector2(0, 2)
	sep.color = Color(0.78, 0.65, 0.35, 0.45)
	vbox.add_child(sep)

	vbox.add_child(_criar_botao("Continuar", "_on_continuar"))
	vbox.add_child(_criar_botao("Definições", "_on_definicoes"))
	vbox.add_child(_criar_botao("Menu Principal", "_on_menu_principal"))
	vbox.add_child(_criar_botao("Sair", "_on_sair"))

# ── Painel de configurações ───────────────────────────────────────────────────

func _construir_painel_config():
	painel_config = Panel.new()
	painel_config.set_anchors_preset(Control.PRESET_CENTER)
	painel_config.offset_left = -300.0
	painel_config.offset_top = -230.0
	painel_config.offset_right = 300.0
	painel_config.offset_bottom = 230.0
	painel_config.process_mode = Node.PROCESS_MODE_ALWAYS

	var estilo_p := StyleBoxFlat.new()
	estilo_p.bg_color = Color(0.07, 0.05, 0.04, 0.97)
	estilo_p.border_color = Color(0.80, 0.68, 0.35)
	estilo_p.set_border_width_all(3)
	estilo_p.set_corner_radius_all(8)
	painel_config.add_theme_stylebox_override("panel", estilo_p)
	add_child(painel_config)

	var vbox := VBoxContainer.new()
	vbox.set_anchors_preset(Control.PRESET_FULL_RECT)
	vbox.offset_left = 36.0
	vbox.offset_top = 28.0
	vbox.offset_right = -36.0
	vbox.offset_bottom = -28.0
	vbox.add_theme_constant_override("separation", 22)
	vbox.process_mode = Node.PROCESS_MODE_ALWAYS
	painel_config.add_child(vbox)

	var titulo := Label.new()
	titulo.text = "Definições"
	titulo.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	titulo.add_theme_font_size_override("font_size", 24)
	titulo.add_theme_color_override("font_color", Color(0.9, 0.78, 0.38))
	vbox.add_child(titulo)

	var sep := ColorRect.new()
	sep.custom_minimum_size = Vector2(0, 2)
	sep.color = Color(0.78, 0.65, 0.35, 0.45)
	vbox.add_child(sep)

	slider_brilho = _criar_linha_slider(vbox, "Luminosidade", 0.0, 1.0, 0.0, "_on_brilho_mudou")
	slider_volume = _criar_linha_slider(vbox, "Volume", 0.0, 1.0, 1.0, "_on_volume_mudou")

	var linha_res := HBoxContainer.new()
	linha_res.add_theme_constant_override("separation", 16)
	linha_res.process_mode = Node.PROCESS_MODE_ALWAYS
	var lbl_res := Label.new()
	lbl_res.text = "Resolução"
	lbl_res.custom_minimum_size.x = 150
	lbl_res.add_theme_font_size_override("font_size", 16)
	lbl_res.add_theme_color_override("font_color", Color(0.88, 0.86, 0.78))
	lbl_res.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	opcao_resolucao = OptionButton.new()
	opcao_resolucao.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	opcao_resolucao.add_theme_font_size_override("font_size", 15)
	opcao_resolucao.add_item("1280 × 720")
	opcao_resolucao.add_item("1920 × 1080")
	opcao_resolucao.add_item("2560 × 1440")
	opcao_resolucao.add_item("3840 × 2160")
	opcao_resolucao.selected = 0
	opcao_resolucao.process_mode = Node.PROCESS_MODE_ALWAYS
	opcao_resolucao.connect("item_selected", Callable(self, "_on_resolucao_mudou"))
	linha_res.add_child(lbl_res)
	linha_res.add_child(opcao_resolucao)
	vbox.add_child(linha_res)

	var spacer := Control.new()
	spacer.size_flags_vertical = Control.SIZE_EXPAND_FILL
	vbox.add_child(spacer)

	vbox.add_child(_criar_botao("Voltar", "_on_fechar_config"))

func _criar_linha_slider(pai: Control, rotulo: String, minv: float, maxv: float, valor_padrao: float, metodo: String) -> HSlider:
	var linha := HBoxContainer.new()
	linha.add_theme_constant_override("separation", 16)
	linha.process_mode = Node.PROCESS_MODE_ALWAYS
	var lbl := Label.new()
	lbl.text = rotulo
	lbl.custom_minimum_size.x = 150
	lbl.add_theme_font_size_override("font_size", 16)
	lbl.add_theme_color_override("font_color", Color(0.88, 0.86, 0.78))
	lbl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	var slider := HSlider.new()
	slider.min_value = minv
	slider.max_value = maxv
	slider.step = 0.01
	slider.value = valor_padrao
	slider.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	slider.process_mode = Node.PROCESS_MODE_ALWAYS
	slider.connect("value_changed", Callable(self, metodo))
	linha.add_child(lbl)
	linha.add_child(slider)
	pai.add_child(linha)
	return slider

# ── Input ─────────────────────────────────────────────────────────────────────

func _unhandled_input(event: InputEvent):
	if event.is_action_pressed("ui_cancel") and not event.is_echo():
		if painel_config.visible:
			_on_fechar_config()
		elif pausa_ativa:
			_on_continuar()
		elif get_tree().current_scene != null:
			var cena := get_tree().current_scene.scene_file_path
			if cena != "res://menu_principal.tscn":
				print("[Pausa] Tentando pausar na cena: ", cena)
				_pausar()

# ── Acções dos botões ─────────────────────────────────────────────────────────

func _pausar():
	print("[Pausa] Jogo pausado")
	pausa_ativa = true
	get_tree().paused = true
	overlay_fundo.visible = true
	painel_pausa.visible = true
	Input.set_mouse_mode(Input.MOUSE_MODE_VISIBLE)

func _on_continuar():
	pausa_ativa = false
	get_tree().paused = false
	overlay_fundo.visible = false
	painel_pausa.visible = false
	painel_config.visible = false

func _on_definicoes():
	painel_pausa.visible = false
	painel_config.visible = true

func _on_fechar_config():
	painel_config.visible = false
	painel_pausa.visible = pausa_ativa
	_guardar_config()

func _on_menu_principal():
	pausa_ativa = false
	get_tree().paused = false
	overlay_fundo.visible = false
	painel_pausa.visible = false
	painel_config.visible = false
	if GameManager.has_method("save_game"):
		GameManager.save_game() # Auto-salvar progresso ao voltar para o menu principal
	Transition.fade_to_scene("res://menu_principal.tscn")

func _on_sair():
	if GameManager.has_method("save_game"):
		GameManager.save_game() # Auto-salvar progresso ao sair do jogo
	get_tree().quit()

# ── Definições ────────────────────────────────────────────────────────────────

func _on_brilho_mudou(valor: float):
	overlay_brilho.color = Color(0.0, 0.0, 0.0, valor)

func _on_volume_mudou(valor: float):
	var db := linear_to_db(valor) if valor > 0.001 else -80.0
	AudioServer.set_bus_volume_db(0, db)

func _on_resolucao_mudou(indice: int):
	var res: Vector2i = RESOLUCOES[indice]
	if DisplayServer.window_get_mode() == DisplayServer.WINDOW_MODE_WINDOWED:
		DisplayServer.window_set_size(res)
		var centro: Vector2i = DisplayServer.screen_get_size() / 2
		DisplayServer.window_set_position(centro - res / 2)

func _guardar_config():
	var cfg := ConfigFile.new()
	cfg.set_value("audio", "volume", slider_volume.value)
	cfg.set_value("video", "brilho", slider_brilho.value)
	cfg.set_value("video", "resolucao", opcao_resolucao.selected)
	cfg.save("user://settings.cfg")

func _carregar_config():
	var cfg := ConfigFile.new()
	if cfg.load("user://settings.cfg") != OK:
		return
	var vol: float = cfg.get_value("audio", "volume", 1.0)
	var brilho: float = cfg.get_value("video", "brilho", 0.0)
	var res_idx: int = cfg.get_value("video", "resolucao", 0)
	slider_volume.value = vol
	slider_brilho.value = brilho
	opcao_resolucao.selected = res_idx
	_on_volume_mudou(vol)
	_on_brilho_mudou(brilho)
