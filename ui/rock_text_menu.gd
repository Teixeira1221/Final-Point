extends CanvasLayer

## Menu da pedra interativa — mostra pontos e texto do ritual
## Design elegante com glow, animações e decorações runicas

const BG_COLOR       := Color(0.02, 0.02, 0.03, 0.92)
const PANEL_COLOR    := Color(0.06, 0.05, 0.07, 0.97)
const PANEL_GLOW     := Color(0.12, 0.10, 0.15, 0.60)
const GOLD           := Color(0.96, 0.78, 0.24)
const GOLD_DIM       := Color(0.72, 0.58, 0.16)
const TEXT_COLOR     := Color(0.88, 0.85, 0.78)
const TEXT_MUTED     := Color(0.55, 0.52, 0.48)
const BTN_NORMAL     := Color(0.10, 0.09, 0.12)
const BTN_HOVER      := Color(0.20, 0.17, 0.10)
const STONE_GRAY     := Color(0.35, 0.33, 0.38)

const RITUAL_TEXT := "Nos textos esquecidos das eras antigas, fala-se de um ritual proibido: através do sacrifício de Z e do artefacto sagrado Ctrl, o tempo pode ser desfeito e a tragédia apagada. A paz regressa ao mundo… mas aquele que realiza o ritual é condenado a desaparecer de toda a existência, como se nunca tivesse vivido."

var _main_panel: PanelContainer
var _text_panel: PanelContainer
var _overlay: ColorRect
var _glow_rect: ColorRect
var _anim_tween: Tween

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS

	# Overlay escuro com vignette suave
	_overlay = ColorRect.new()
	_overlay.color = BG_COLOR
	_overlay.set_anchors_preset(Control.PRESET_FULL_RECT)
	_overlay.mouse_filter = Control.MOUSE_FILTER_STOP
	_overlay.modulate.a = 0.0
	add_child(_overlay)

	# Glow de fundo por trás do painel
	_glow_rect = ColorRect.new()
	_glow_rect.color = GOLD
	_glow_rect.set_anchors_preset(Control.PRESET_CENTER)
	_glow_rect.custom_minimum_size = Vector2(420, 280)
	_glow_rect.position = Vector2(-210, -140)
	_glow_rect.modulate.a = 0.0
	add_child(_glow_rect)

	# Painel principal
	_main_panel = PanelContainer.new()
	_main_panel.set_anchors_preset(Control.PRESET_CENTER)
	_main_panel.custom_minimum_size = Vector2(380, 240)
	_main_panel.position = Vector2(-190, -120)
	_style_panel(_main_panel, PANEL_COLOR, GOLD)
	_main_panel.modulate.a = 0.0
	_main_panel.scale = Vector2(0.85, 0.85)
	add_child(_main_panel)

	var vbox := VBoxContainer.new()
	vbox.add_theme_constant_override("separation", 10)
	vbox.set_anchors_preset(Control.PRESET_FULL_RECT)
	vbox.offset_left = 24
	vbox.offset_right = -24
	vbox.offset_top = 18
	vbox.offset_bottom = -18
	_main_panel.add_child(vbox)

	# Ornamento superior
	vbox.add_child(_make_ornament())

	# Título com runa
	var title_box := HBoxContainer.new()
	title_box.alignment = BoxContainer.ALIGNMENT_CENTER
	title_box.add_theme_constant_override("separation", 8)
	vbox.add_child(title_box)

	var runa := Label.new()
	runa.text = "✦"
	runa.add_theme_color_override("font_color", GOLD_DIM)
	runa.add_theme_font_size_override("font_size", 16)
	title_box.add_child(runa)

	var title := Label.new()
	title.text = "Pontos"
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.add_theme_color_override("font_color", GOLD)
	title.add_theme_font_size_override("font_size", 26)
	title.add_theme_constant_override("outline_size", 2)
	title.add_theme_color_override("font_outline_color", Color(0.0, 0.0, 0.0, 0.8))
	title_box.add_child(title)

	var runa2 := Label.new()
	runa2.text = "✦"
	runa2.add_theme_color_override("font_color", GOLD_DIM)
	runa2.add_theme_font_size_override("font_size", 16)
	title_box.add_child(runa2)

	# Linha decorativa
	vbox.add_child(_make_line())

	# Descrição sutil
	var desc := Label.new()
	desc.text = "Uma pedra antiga com inscrições esquecidas..."
	desc.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	desc.add_theme_color_override("font_color", TEXT_MUTED)
	desc.add_theme_font_size_override("font_size", 12)
	vbox.add_child(desc)

	var spacer := Control.new()
	spacer.custom_minimum_size = Vector2(0, 8)
	vbox.add_child(spacer)

	# Botão Ler pontos
	var btn_read := _make_button("☰  Ler pontos")
	btn_read.pressed.connect(_show_ritual_text)
	vbox.add_child(btn_read)

	# Botão Fechar
	var btn_close := _make_button("✕  Fechar")
	btn_close.pressed.connect(_close)
	vbox.add_child(btn_close)

	# Ornamento inferior
	vbox.add_child(_make_ornament())

	# Painel de texto
	_build_text_panel()

	# Animar entrada
	_animate_open()


func _build_text_panel() -> void:
	_text_panel = PanelContainer.new()
	_text_panel.set_anchors_preset(Control.PRESET_CENTER)
	_text_panel.custom_minimum_size = Vector2(540, 340)
	_text_panel.position = Vector2(-270, -170)
	_style_panel(_text_panel, PANEL_COLOR, GOLD)
	_text_panel.visible = false
	_text_panel.modulate.a = 0.0
	_text_panel.scale = Vector2(0.90, 0.90)
	add_child(_text_panel)

	var vbox := VBoxContainer.new()
	vbox.add_theme_constant_override("separation", 10)
	vbox.set_anchors_preset(Control.PRESET_FULL_RECT)
	vbox.offset_left = 28
	vbox.offset_right = -28
	vbox.offset_top = 20
	vbox.offset_bottom = -20
	_text_panel.add_child(vbox)

	# Ornamento
	vbox.add_child(_make_ornament())

	# Título
	var title_box := HBoxContainer.new()
	title_box.alignment = BoxContainer.ALIGNMENT_CENTER
	title_box.add_theme_constant_override("separation", 8)
	vbox.add_child(title_box)

	var runa := Label.new()
	runa.text = "❖"
	runa.add_theme_color_override("font_color", GOLD_DIM)
	runa.add_theme_font_size_override("font_size", 16)
	title_box.add_child(runa)

	var title := Label.new()
	title.text = "Texto Antigo"
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.add_theme_color_override("font_color", GOLD)
	title.add_theme_font_size_override("font_size", 22)
	title.add_theme_constant_override("outline_size", 2)
	title.add_theme_color_override("font_outline_color", Color(0.0, 0.0, 0.0, 0.8))
	title_box.add_child(title)

	var runa2 := Label.new()
	runa2.text = "❖"
	runa2.add_theme_color_override("font_color", GOLD_DIM)
	runa2.add_theme_font_size_override("font_size", 16)
	title_box.add_child(runa2)

	vbox.add_child(_make_line())

	# Texto ritual com fundo escurecido
	var text_bg := PanelContainer.new()
	text_bg.size_flags_vertical = Control.SIZE_EXPAND_FILL
	var text_style := StyleBoxFlat.new()
	text_style.bg_color = Color(0.04, 0.03, 0.05, 0.80)
	text_style.set_corner_radius_all(6)
	text_style.content_margin_left = 14
	text_style.content_margin_right = 14
	text_style.content_margin_top = 12
	text_style.content_margin_bottom = 12
	text_bg.add_theme_stylebox_override("panel", text_style)
	vbox.add_child(text_bg)

	var text_label := RichTextLabel.new()
	text_label.bbcode_enabled = true
	text_label.text = "[color=" + TEXT_COLOR.to_html() + "]" + RITUAL_TEXT + "[/color]"
	text_label.add_theme_color_override("default_color", TEXT_COLOR)
	text_label.add_theme_font_size_override("normal_font_size", 15)
	text_label.size_flags_vertical = Control.SIZE_EXPAND_FILL
	text_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	text_bg.add_child(text_label)

	var spacer := Control.new()
	spacer.custom_minimum_size = Vector2(0, 6)
	vbox.add_child(spacer)

	# Botão Voltar
	var btn_back := _make_button("◀  Voltar")
	btn_back.pressed.connect(_hide_text_panel)
	vbox.add_child(btn_back)

	vbox.add_child(_make_ornament())


func _animate_open() -> void:
	if _anim_tween:
		_anim_tween.kill()
	_anim_tween = create_tween()
	_anim_tween.set_parallel(true)
	_anim_tween.set_ease(Tween.EASE_OUT)
	_anim_tween.set_trans(Tween.TRANS_CUBIC)

	_anim_tween.tween_property(_overlay, "modulate:a", 1.0, 0.4)
	_anim_tween.tween_property(_glow_rect, "modulate:a", 0.15, 0.6)
	_anim_tween.tween_property(_main_panel, "modulate:a", 1.0, 0.5)
	_anim_tween.tween_property(_main_panel, "scale", Vector2(1.0, 1.0), 0.5)


func _animate_panel_switch(hide_panel: Control, show_panel: Control) -> void:
	if _anim_tween:
		_anim_tween.kill()
	_anim_tween = create_tween()
	_anim_tween.set_ease(Tween.EASE_OUT)
	_anim_tween.set_trans(Tween.TRANS_CUBIC)

	_anim_tween.tween_property(hide_panel, "modulate:a", 0.0, 0.25)
	_anim_tween.tween_property(hide_panel, "scale", Vector2(0.92, 0.92), 0.25)
	_anim_tween.tween_callback(func(): hide_panel.visible = false)

	_anim_tween.chain().tween_callback(func(): 
		show_panel.visible = true
		show_panel.modulate.a = 0.0
		show_panel.scale = Vector2(0.92, 0.92)
	)
	_anim_tween.tween_property(show_panel, "modulate:a", 1.0, 0.35)
	_anim_tween.tween_property(show_panel, "scale", Vector2(1.0, 1.0), 0.35)


func _animate_close() -> void:
	if _anim_tween:
		_anim_tween.kill()
	_anim_tween = create_tween()
	_anim_tween.set_parallel(true)
	_anim_tween.set_ease(Tween.EASE_IN)
	_anim_tween.set_trans(Tween.TRANS_CUBIC)

	_anim_tween.tween_property(_overlay, "modulate:a", 0.0, 0.35)
	_anim_tween.tween_property(_glow_rect, "modulate:a", 0.0, 0.35)

	if _text_panel.visible:
		_anim_tween.tween_property(_text_panel, "modulate:a", 0.0, 0.3)
		_anim_tween.tween_property(_text_panel, "scale", Vector2(0.9, 0.9), 0.3)
	else:
		_anim_tween.tween_property(_main_panel, "modulate:a", 0.0, 0.3)
		_anim_tween.tween_property(_main_panel, "scale", Vector2(0.9, 0.9), 0.3)

	_anim_tween.chain().tween_callback(func(): queue_free())


func _show_ritual_text() -> void:
	_animate_panel_switch(_main_panel, _text_panel)


func _hide_text_panel() -> void:
	_animate_panel_switch(_text_panel, _main_panel)


func _close() -> void:
	_animate_close()


func _make_ornament() -> Label:
	var l := Label.new()
	l.text = "~  ~  ~"
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.add_theme_color_override("font_color", STONE_GRAY)
	l.add_theme_font_size_override("font_size", 12)
	return l


func _make_line() -> Control:
	var c := Control.new()
	c.custom_minimum_size = Vector2(0, 2)
	return c


func _make_button(txt: String) -> Button:
	var b := Button.new()
	b.text = txt
	b.custom_minimum_size = Vector2(0, 38)
	b.add_theme_color_override("font_color", TEXT_COLOR)
	b.add_theme_color_override("font_hover_color", GOLD)
	b.add_theme_color_override("font_pressed_color", GOLD_DIM)
	b.add_theme_font_size_override("font_size", 15)
	b.add_theme_constant_override("outline_size", 1)
	b.add_theme_color_override("font_outline_color", Color(0.0, 0.0, 0.0, 0.6))

	# Normal
	var sn := StyleBoxFlat.new()
	sn.bg_color = BTN_NORMAL
	sn.border_color = Color(0.25, 0.22, 0.15)
	sn.set_border_width_all(1)
	sn.set_corner_radius_all(6)
	sn.content_margin_left = 16
	sn.content_margin_right = 16
	b.add_theme_stylebox_override("normal", sn)

	# Hover
	var sh := StyleBoxFlat.new()
	sh.bg_color = BTN_HOVER
	sh.border_color = GOLD_DIM
	sh.set_border_width_all(1)
	sh.set_corner_radius_all(6)
	sh.content_margin_left = 16
	sh.content_margin_right = 16
	b.add_theme_stylebox_override("hover", sh)

	# Pressed
	var sp := StyleBoxFlat.new()
	sp.bg_color = Color(0.14, 0.12, 0.06)
	sp.border_color = GOLD
	sp.set_border_width_all(1)
	sp.set_corner_radius_all(6)
	sp.content_margin_left = 16
	sp.content_margin_right = 16
	b.add_theme_stylebox_override("pressed", sp)

	# Focus
	var sf := StyleBoxFlat.new()
	sf.bg_color = BTN_HOVER
	sf.border_color = GOLD
	sf.set_border_width_all(2)
	sf.set_corner_radius_all(6)
	b.add_theme_stylebox_override("focus", sf)

	return b


func _style_panel(p: PanelContainer, bg: Color, border: Color) -> void:
	var s := StyleBoxFlat.new()
	s.bg_color = bg
	s.border_color = border
	s.set_border_width_all(2)
	s.set_corner_radius_all(10)
	s.content_margin_left = 20
	s.content_margin_right = 20
	s.content_margin_top = 16
	s.content_margin_bottom = 16

	# Sombra sutil
	s.shadow_color = Color(0.0, 0.0, 0.0, 0.5)
	s.shadow_size = 12
	s.shadow_offset = Vector2(0, 6)
	p.add_theme_stylebox_override("panel", s)
