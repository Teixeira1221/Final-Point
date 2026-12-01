extends Node2D

## Cena final do jogo - congratulations e credits

@onready var _player: CharacterBody2D = $player

func _ready() -> void:
	GameManager.set_game_state(GameManager.GameState.CUTSCENE)
	_player.apply_stat_bonus()
	
	# Mostrar ending
	await get_tree().create_timer(1.0).timeout
	_show_ending()

func _show_ending() -> void:
	# Create ending UI
	var ending_ui = CanvasLayer.new()
	ending_ui.layer = 25
	
	var panel = Panel.new()
	panel.set_anchors_preset(Control.PRESET_FULL_RECT)
	_style_ending_panel(panel)
	ending_ui.add_child(panel)
	
	# Content container
	var vbox = VBoxContainer.new()
	vbox.set_anchors_preset(Control.PRESET_FULL_RECT)
	vbox.add_theme_constant_override("margin_left", 60)
	vbox.add_theme_constant_override("margin_right", 60)
	vbox.add_theme_constant_override("margin_top", 80)
	vbox.add_theme_constant_override("margin_bottom", 80)
	panel.add_child(vbox)
	
	# Title
	var title = Label.new()
	title.text = "VITÓRIA!"
	title.add_theme_font_size_override("font_size", 48)
	title.add_theme_color_override("font_color", Color.GOLD)
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	vbox.add_child(title)
	
	# Subtitle
	var subtitle = Label.new()
	if GameManager.final_choice == "feliz":
		title.text = "A RESTAURAÇÃO"
		title.add_theme_color_override("font_color", Color.AQUAMARINE)
		subtitle.text = "Sacrificaste-te para restaurar o equilíbrio do reino. Através do ritual, as letras recuperaram a sua sanidade e a paz voltou a reinar."
	else:
		subtitle.text = "Derrotaste todos os bosses e completaste o jogo!"
	
	subtitle.add_theme_font_size_override("font_size", 20)
	subtitle.add_theme_color_override("font_color", Color.WHITE)
	subtitle.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	subtitle.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	subtitle.custom_minimum_size = Vector2(500, 0)
	vbox.add_child(subtitle)
	
	# Stats
	vbox.add_child(HSeparator.new())
	_stats_display(vbox)
	
	# Credits
	vbox.add_child(HSeparator.new())
	_credits_section(vbox)
	
	# Return to menu button
	vbox.add_child(HSeparator.new())
	var menu_btn = Button.new()
	menu_btn.text = "Voltar ao Menu Principal"
	menu_btn.custom_minimum_size = Vector2(200, 50)
	menu_btn.pressed.connect(_return_to_menu)
	_style_button(menu_btn)
	vbox.add_child(menu_btn)
	
	# Add to scene
	get_tree().current_scene.add_child(ending_ui)
	
	# Tocar música de vitória
	MusicManager.play_background_music("res://music/victory_theme.ogg")

func _stats_display(vbox: VBoxContainer) -> void:
	var stats_label = RichTextLabel.new()
	stats_label.text = """
[color=yellow]Estatísticas Finais:[/color]

[color=white]Papéis Coletados: %d[/color]
[color=white]Pontos de Vida: +%d HP[/color]
[color=white]Pontos de Força: +%d Dano[/color]
[color=white]Bosses Derrotados: 4[/color]
[color=white]Mortes: %d[/color]
""" % [
		GameManager.get_collected_papers_count(),
		GameManager.stat_vida * 10,
		GameManager.stat_forca * 2,
		GameManager.death_count
	]
	stats_label.bbcode_enabled = true
	stats_label.fit_content = true
	stats_label.add_theme_font_size_override("normal_font_size", 16)
	vbox.add_child(stats_label)

func _credits_section(vbox: VBoxContainer) -> void:
	var credits = RichTextLabel.new()
	credits.text = """
[color=cyan]CRÉDITOS[/color]

[color=white]Desenvolvimento do Jogo[/color]
[color=gray]Sistema de Combate & Bosses[/color]
[color=gray]Sistema de História & Progressão[/color]
[color=gray]Sistema de Save & Checkpoints[/color]

[color=white]Agradecimentos Especiais[/color]
[color=gray]Aos papéis que contaram a história[/color]
[color=gray]Aos bosses que testaram a tua força[/color]
[color=gray]E a ti, por teres chegado até ao fim![/color]
"""	
	credits.bbcode_enabled = true
	credits.fit_content = true
	credits.add_theme_font_size_override("normal_font_size", 14)
	vbox.add_child(credits)

func _return_to_menu() -> void:
	GameManager.set_game_state(GameManager.GameState.TRANSITION)
	Transition.fade_to_scene("res://menu_principal.tscn")

func _style_ending_panel(panel: Panel) -> void:
	var style = StyleBoxFlat.new()
	style.bg_color = Color(0.02, 0.02, 0.05, 0.98)
	style.border_color = Color(0.8, 0.7, 0.3)
	style.set_border_width_all(4)
	style.set_corner_radius_all(12)
	panel.add_theme_stylebox_override("panel", style)

func _style_button(btn: Button) -> void:
	var style_normal = StyleBoxFlat.new()
	style_normal.bg_color = Color(0.3, 0.2, 0.1, 0.9)
	style_normal.border_color = Color(0.9, 0.8, 0.4)
	style_normal.set_border_width_all(2)
	style_normal.set_corner_radius_all(6)
	btn.add_theme_stylebox_override("normal", style_normal)
	
	var style_hover = StyleBoxFlat.new()
	style_hover.bg_color = Color(0.4, 0.3, 0.2, 0.95)
	style_hover.border_color = Color(1.0, 0.9, 0.5)
	style_hover.set_border_width_all(2)
	style_hover.set_corner_radius_all(6)
	btn.add_theme_stylebox_override("hover", style_hover)
