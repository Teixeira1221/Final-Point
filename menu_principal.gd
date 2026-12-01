extends Control

var overlay_brilho: ColorRect
var painel_config: Panel
var slider_brilho: HSlider
var slider_volume: HSlider
var opcao_resolucao: OptionButton

var _menu_buttons: Array[Button] = []
var _selected_index: int = 0
var _menu_labels: PackedStringArray = PackedStringArray([
	"Novo Jogo",
	"Continuar",
	"Configurações",
	"Sair",
])
var _menu_methods: PackedStringArray = PackedStringArray([
	"_on_jogar",
	"_on_continuar",
	"_on_configuracoes",
	"_on_sair",
])

const RESOLUCOES := [
	Vector2i(1280, 720),
	Vector2i(1920, 1080),
	Vector2i(2560, 1440),
	Vector2i(3840, 2160),
]

const COLOR_GOLD := Color(0.82, 0.72, 0.42)
const COLOR_GOLD_BRIGHT := Color(0.98, 0.90, 0.62)
const COLOR_TEXT_DIM := Color(0.55, 0.52, 0.48)


func _ready() -> void:
	set_anchors_preset(Control.PRESET_FULL_RECT)
	_construir_fundo()
	_construir_vignette()
	_construir_botoes()
	_construir_rodape()
	_construir_particulas()
	_construir_painel_config()
	_carregar_config()
	_animar_entrada()
	MusicManager.play_background_music("res://music/main_theme.ogg")


func _construir_fundo() -> void:
	var bg_tex := TextureRect.new()
	bg_tex.name = "BackgroundImage"
	bg_tex.set_anchors_preset(Control.PRESET_FULL_RECT)
	bg_tex.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	bg_tex.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	bg_tex.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var tex = load("res://final_point_menu.png")
	if tex:
		bg_tex.texture = tex
	add_child(bg_tex)

	# Overlay leve — deixa a imagem de fundo visível
	var dark := ColorRect.new()
	dark.set_anchors_preset(Control.PRESET_FULL_RECT)
	dark.color = Color(0.02, 0.015, 0.01, 0.22)
	dark.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(dark)

	var grad_top := ColorRect.new()
	grad_top.set_anchors_preset(Control.PRESET_TOP_WIDE)
	grad_top.offset_bottom = 180.0
	grad_top.color = Color(0, 0, 0, 0.28)
	grad_top.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(grad_top)

	var grad_bottom := ColorRect.new()
	grad_bottom.set_anchors_preset(Control.PRESET_BOTTOM_WIDE)
	grad_bottom.offset_top = -220.0
	grad_bottom.color = Color(0, 0, 0, 0.35)
	grad_bottom.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(grad_bottom)


func _construir_vignette() -> void:
	# Vinheta só à esquerda para legibilidade do menu, sem tapar a arte
	var side := ColorRect.new()
	side.set_anchors_preset(Control.PRESET_LEFT_WIDE)
	side.offset_right = 380.0
	side.color = Color(0, 0, 0, 0.38)
	side.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(side)


func _estilo_botao_normal() -> StyleBoxEmpty:
	return StyleBoxEmpty.new()


func _estilo_botao_hover() -> StyleBoxEmpty:
	return StyleBoxEmpty.new()


func _estilo_botao_pressed() -> StyleBoxEmpty:
	return StyleBoxEmpty.new()


func _criar_botao_menu(texto: String, metodo: String, index: int) -> Button:
	var btn := Button.new()
	btn.text = "  " + texto
	btn.alignment = HORIZONTAL_ALIGNMENT_LEFT
	btn.flat = true
	btn.custom_minimum_size = Vector2(320, 44)
	btn.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	btn.focus_mode = Control.FOCUS_NONE
	btn.add_theme_stylebox_override("normal", _estilo_botao_normal())
	btn.add_theme_stylebox_override("hover", _estilo_botao_hover())
	btn.add_theme_stylebox_override("pressed", _estilo_botao_pressed())
	btn.add_theme_stylebox_override("focus", _estilo_botao_normal())
	btn.add_theme_font_size_override("font_size", 22)
	btn.add_theme_color_override("font_color", COLOR_TEXT_DIM)
	btn.add_theme_color_override("font_hover_color", COLOR_GOLD_BRIGHT)
	btn.add_theme_color_override("font_pressed_color", COLOR_GOLD)
	btn.modulate.a = 0.0
	btn.pressed.connect(Callable(self, metodo))
	btn.mouse_entered.connect(func(): _select_menu_index(index))
	btn.connect("pressed", Callable(self, "_on_menu_pressed_sound"))
	return btn


func _construir_botoes() -> void:
	var vbox := VBoxContainer.new()
	vbox.name = "MenuButtons"
	vbox.set_anchors_preset(Control.PRESET_CENTER_LEFT)
	vbox.offset_left = 88.0
	vbox.offset_top = -60.0
	vbox.offset_right = 420.0
	vbox.offset_bottom = 200.0
	vbox.add_theme_constant_override("separation", 6)
	add_child(vbox)

	for i in _menu_labels.size():
		var btn := _criar_botao_menu(_menu_labels[i], _menu_methods[i], i)
		vbox.add_child(btn)
		_menu_buttons.append(btn)

	_update_menu_highlight()


func _construir_rodape() -> void:
	var version := Label.new()
	version.text = "v1.0"
	version.set_anchors_preset(Control.PRESET_BOTTOM_LEFT)
	version.offset_left = 24.0
	version.offset_top = -36.0
	version.offset_bottom = -12.0
	version.add_theme_font_size_override("font_size", 13)
	version.add_theme_color_override("font_color", Color(0.45, 0.42, 0.38))
	version.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(version)

	var hint := Label.new()
	hint.text = "↑ ↓  navegar   ·   Enter  selecionar"
	hint.set_anchors_preset(Control.PRESET_BOTTOM_RIGHT)
	hint.offset_left = -340.0
	hint.offset_top = -36.0
	hint.offset_right = -24.0
	hint.offset_bottom = -12.0
	hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	hint.add_theme_font_size_override("font_size", 12)
	hint.add_theme_color_override("font_color", Color(0.40, 0.38, 0.34))
	hint.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(hint)


func _construir_particulas() -> void:
	var particles := CPUParticles2D.new()
	particles.name = "Embers"
	particles.amount = 28
	particles.lifetime = 8.0
	particles.preprocess = 4.0
	particles.emission_shape = CPUParticles2D.EMISSION_SHAPE_RECTANGLE
	particles.direction = Vector2(0, -1)
	particles.spread = 18.0
	particles.gravity = Vector2(0, -12)
	particles.initial_velocity_min = 8.0
	particles.initial_velocity_max = 22.0
	particles.scale_amount_min = 1.5
	particles.scale_amount_max = 3.5
	particles.color = Color(0.85, 0.55, 0.18, 0.35)
	particles.show_behind_parent = true
	add_child(particles)
	call_deferred("_position_particles", particles)


func _position_particles(particles: CPUParticles2D) -> void:
	if not is_instance_valid(particles):
		return
	var size := get_viewport_rect().size
	particles.position = size * 0.5
	particles.emission_rect_extents = size * 0.5


func _animar_entrada() -> void:
	var tween := create_tween()
	tween.set_parallel(true)
	for i in _menu_buttons.size():
		var delay := 0.35 + i * 0.12
		tween.tween_property(_menu_buttons[i], "modulate:a", 1.0, 0.7).set_delay(delay).set_ease(Tween.EASE_OUT)


func _input(event: InputEvent) -> void:
	if painel_config and painel_config.visible:
		return
	if event.is_action_pressed("ui_down"):
		_select_menu_index((_selected_index + 1) % _menu_buttons.size())
		get_viewport().set_input_as_handled()
	elif event.is_action_pressed("ui_up"):
		_select_menu_index((_selected_index - 1 + _menu_buttons.size()) % _menu_buttons.size())
		get_viewport().set_input_as_handled()
	elif event.is_action_pressed("ui_accept"):
		if _selected_index >= 0 and _selected_index < _menu_buttons.size():
			_menu_buttons[_selected_index].emit_signal("pressed")
			get_viewport().set_input_as_handled()


func _select_menu_index(index: int) -> void:
	_selected_index = index
	_update_menu_highlight()


func _update_menu_highlight() -> void:
	for i in _menu_buttons.size():
		var btn := _menu_buttons[i]
		if i == _selected_index:
			btn.text = "▸  " + _menu_labels[i]
			btn.add_theme_color_override("font_color", COLOR_GOLD_BRIGHT)
		else:
			btn.text = "  " + _menu_labels[i]
			btn.add_theme_color_override("font_color", COLOR_TEXT_DIM)


func _on_menu_pressed_sound() -> void:
	pass


func _construir_painel_config() -> void:
	painel_config = Panel.new()
	painel_config.set_anchors_preset(Control.PRESET_CENTER)
	painel_config.offset_left = -300.0
	painel_config.offset_top = -230.0
	painel_config.offset_right = 300.0
	painel_config.offset_bottom = 230.0
	painel_config.visible = false

	var estilo_p := StyleBoxFlat.new()
	estilo_p.bg_color = Color(0.04, 0.03, 0.02, 0.97)
	estilo_p.border_color = Color(0.72, 0.58, 0.28)
	estilo_p.set_border_width_all(2)
	estilo_p.set_corner_radius_all(2)
	estilo_p.shadow_color = Color(0, 0, 0, 0.6)
	estilo_p.shadow_size = 16
	painel_config.add_theme_stylebox_override("panel", estilo_p)
	add_child(painel_config)

	var vbox := VBoxContainer.new()
	vbox.set_anchors_preset(Control.PRESET_FULL_RECT)
	vbox.offset_left = 36.0
	vbox.offset_top = 28.0
	vbox.offset_right = -36.0
	vbox.offset_bottom = -28.0
	vbox.add_theme_constant_override("separation", 24)
	painel_config.add_child(vbox)

	var titulo := Label.new()
	titulo.text = "Configurações"
	titulo.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	titulo.add_theme_font_size_override("font_size", 24)
	titulo.add_theme_color_override("font_color", COLOR_GOLD)
	vbox.add_child(titulo)

	var sep := HSeparator.new()
	var estilo_sep := StyleBoxFlat.new()
	estilo_sep.bg_color = Color(0.72, 0.58, 0.28, 0.35)
	estilo_sep.content_margin_top = 1.0
	sep.add_theme_stylebox_override("separator", estilo_sep)
	vbox.add_child(sep)

	slider_brilho = _criar_linha_slider(vbox, "Luminosidade", 0.0, 1.0, 1.0, "_on_brilho_mudou")
	slider_volume = _criar_linha_slider(vbox, "Volume", 0.0, 1.0, 1.0, "_on_volume_mudou")

	var linha_res := HBoxContainer.new()
	linha_res.add_theme_constant_override("separation", 16)
	var lbl_res := Label.new()
	lbl_res.text = "Resolução"
	lbl_res.custom_minimum_size.x = 150
	lbl_res.add_theme_font_size_override("font_size", 16)
	lbl_res.add_theme_color_override("font_color", Color(0.82, 0.78, 0.70))
	lbl_res.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	opcao_resolucao = OptionButton.new()
	opcao_resolucao.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	opcao_resolucao.add_theme_font_size_override("font_size", 15)
	opcao_resolucao.add_item("1280 × 720")
	opcao_resolucao.add_item("1920 × 1080")
	opcao_resolucao.add_item("2560 × 1440")
	opcao_resolucao.add_item("3840 × 2160")
	opcao_resolucao.selected = 0
	opcao_resolucao.connect("item_selected", Callable(self, "_on_resolucao_mudou"))
	linha_res.add_child(lbl_res)
	linha_res.add_child(opcao_resolucao)
	vbox.add_child(linha_res)

	var spacer := Control.new()
	spacer.size_flags_vertical = Control.SIZE_EXPAND_FILL
	vbox.add_child(spacer)

	var btn_fechar := _criar_botao_menu("Fechar", "_on_fechar_config", -1)
	btn_fechar.modulate.a = 1.0
	btn_fechar.custom_minimum_size = Vector2(0, 46)
	vbox.add_child(btn_fechar)

	overlay_brilho = ColorRect.new()
	overlay_brilho.set_anchors_preset(Control.PRESET_FULL_RECT)
	overlay_brilho.color = Color(0, 0, 0, 0)
	overlay_brilho.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(overlay_brilho)


func _criar_linha_slider(pai: Control, rotulo: String, minv: float, maxv: float, valor_padrao: float, metodo: String) -> HSlider:
	var linha := HBoxContainer.new()
	linha.add_theme_constant_override("separation", 16)
	var lbl := Label.new()
	lbl.text = rotulo
	lbl.custom_minimum_size.x = 150
	lbl.add_theme_font_size_override("font_size", 16)
	lbl.add_theme_color_override("font_color", Color(0.82, 0.78, 0.70))
	lbl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	var slider := HSlider.new()
	slider.min_value = minv
	slider.max_value = maxv
	slider.step = 0.01
	slider.value = valor_padrao
	slider.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	slider.connect("value_changed", Callable(self, metodo))
	linha.add_child(lbl)
	linha.add_child(slider)
	pai.add_child(linha)
	return slider


func _on_jogar() -> void:
	GameManager.reset_run_state_for_new_game()
	Transition.fade_to_scene("res://Cenas/inicio_contextual.tscn")


func _on_continuar() -> void:
	if GameManager.has_save():
		if GameManager.load_game():
			MusicManager.resume_background_music()
			Transition.fade_to_scene(GameManager.checkpoint_scene_path)
			return
	GameManager.message_requested.emit("Sem jogo guardado.", 2.5)


func _on_configuracoes() -> void:
	painel_config.visible = true


func _on_fechar_config() -> void:
	painel_config.visible = false
	_guardar_config()


func _on_sair() -> void:
	get_tree().quit()


func _on_brilho_mudou(valor: float) -> void:
	var intensidade: float = 1.0 - clampf(valor, 0.0, 1.0)
	overlay_brilho.color = Color(0.0, 0.0, 0.0, intensidade)
	Pausa.overlay_brilho.color = Color(0.0, 0.0, 0.0, intensidade)


func _on_volume_mudou(valor: float) -> void:
	var db := linear_to_db(valor) if valor > 0.001 else -80.0
	AudioServer.set_bus_volume_db(0, db)


func _on_resolucao_mudou(indice: int) -> void:
	var res: Vector2i = RESOLUCOES[indice]
	if DisplayServer.window_get_mode() == DisplayServer.WINDOW_MODE_WINDOWED:
		DisplayServer.window_set_size(res)
		var centro: Vector2i = DisplayServer.screen_get_size() / 2
		DisplayServer.window_set_position(centro - res / 2)


func _guardar_config() -> void:
	var cfg := ConfigFile.new()
	cfg.set_value("audio", "volume", slider_volume.value)
	cfg.set_value("video", "brilho", slider_brilho.value)
	cfg.set_value("video", "resolucao", opcao_resolucao.selected)
	cfg.save("user://settings.cfg")


func _carregar_config() -> void:
	var cfg := ConfigFile.new()
	if cfg.load("user://settings.cfg") != OK:
		_on_brilho_mudou(1.0)
		return
	var vol: float = cfg.get_value("audio", "volume", 1.0)
	var brilho: float = cfg.get_value("video", "brilho", 1.0)
	if brilho <= 0.01:
		brilho = 1.0
	var res_idx: int = cfg.get_value("video", "resolucao", 0)
	slider_volume.value = vol
	slider_brilho.value = brilho
	opcao_resolucao.selected = res_idx
	_on_volume_mudou(vol)
	_on_brilho_mudou(brilho)
