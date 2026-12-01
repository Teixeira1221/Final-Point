extends Node2D

@onready var _player: CharacterBody2D = $player
@onready var _boss: Node = $BossA
@onready var _back_area: Area2D = $BackArea
@onready var _back_to_home_area: Area2D = $BackToHomeArea

func _ready() -> void:
	if GameManager.boss_a_defeated:
		GameManager.set_game_state(GameManager.GameState.EXPLORATION)
		GameManager.in_boss_arena = false
	else:
		GameManager.set_game_state(GameManager.GameState.COMBAT)
		GameManager.in_boss_arena = true
	GameManager.flush_pending_death_message()
	_player.apply_stat_bonus()
	
	# Conectar sinais
	_connect_signals()
	
	# Check if boss is already defeated
	if GameManager.boss_a_defeated:
		_spawn_save_point()
		# Remove boss if already defeated
		if _boss and is_instance_valid(_boss):
			_boss.queue_free()
			_boss = null
	else:
		# Normal boss setup
		if _boss and _boss.has_method("set_player_target"):
			_boss.set_player_target(_player)
		if _boss and _boss.has_signal("died"):
			_boss.died.connect(_on_boss_died)
		_activate_boss_deferred()
		# Tocar música de boss
		MusicManager.play_boss_music("res://music/boss_fight.ogg")

func _connect_signals() -> void:
	print("DEBUG: Connecting signals...")
	if _back_area:
		print("DEBUG: BackArea found, connecting signal")
		_back_area.body_entered.connect(_on_back_area_entered)
	else:
		print("DEBUG: BackArea NOT found!")
	
	if _back_to_home_area:
		print("DEBUG: BackToHomeArea found, connecting signal")
		_back_to_home_area.body_entered.connect(_on_back_to_home_area_entered)
	else:
		print("DEBUG: BackToHomeArea NOT found!")

func _on_back_area_entered(body: Node) -> void:
	if not body.is_in_group("player"):
		return
	if not GameManager.boss_a_defeated:
		GameManager.message_requested.emit("Derrota o A antes de sair da arena.", 2.5)
		return
	_transition_to_forest()

func _on_back_to_home_area_entered(body: Node) -> void:
	# Só funciona se o boss A foi derrotado
	if GameManager.boss_a_defeated and body.is_in_group("player"):
		_transition_to_home()

func _transition_to_forest() -> void:
	GameManager.set_game_state(GameManager.GameState.TRANSITION)
	GameManager.message_requested.emit("Indo para a floresta...", 2.0)
	# Voltar à música principal
	MusicManager.resume_background_music()
	await get_tree().create_timer(2.0).timeout
	Transition.fade_to_scene("res://scenes/Forest_Area.tscn")

func _transition_to_home() -> void:
	GameManager.set_game_state(GameManager.GameState.TRANSITION)
	GameManager.message_requested.emit("Voltando para trás...", 2.0)
	# Voltar à música principal
	MusicManager.resume_background_music()
	await get_tree().create_timer(2.0).timeout
	Transition.fade_to_scene("res://Cenas/fora de casa.tscn")

func _activate_boss_deferred() -> void:
	await get_tree().create_timer(0.35).timeout
	if _boss and _boss.has_method("set_aggro"):
		_boss.set_aggro(true)
	GameManager.notify_boss_health(1.0, "A")


func _on_boss_died() -> void:
	GameManager.boss_a_defeated = true
	GameManager.in_boss_arena = false
	GameManager.set_game_state(GameManager.GameState.EXPLORATION)
	GameManager.hide_boss_bar()
	GameManager.grant_skull_armor()
	GameManager.add_stat_points(5)
	GameManager.set_checkpoint("res://BATTLE A.tscn", "SpawnSavePoint")
	GameManager.message_requested.emit("A letra A caiu... 5 pontos ganhos.", 3.5)
	
	# Parar música de boss quando o boss morre
	print("Boss died - stopping boss music")
	MusicManager.stop_all_music()
	
	await get_tree().create_timer(1.2).timeout
	_show_story_text()
	await get_tree().create_timer(15.0).timeout
	_spawn_save_point()
	
	# Clean up the boss after pen spawns
	if _boss and is_instance_valid(_boss):
		_boss.queue_free()


func _spawn_save_point() -> void:
	var root := Node2D.new()
	root.name = "SavePoint"
	# Posiciona a caneta no centro da arena (posição fixa X, ao nivel do chão do player)
	root.global_position = Vector2(_player.global_position.x + 80.0, _player.global_position.y)
	root.set_script(load("res://ui/save_point_interact.gd"))
	
	# Adicionar área de interação
	var area := Area2D.new()
	area.name = "Area2D"
	area.collision_layer = 0
	area.collision_mask = 2  # Player layer
	root.add_child(area)
	
	var save_shape := CollisionShape2D.new()
	var save_rect := RectangleShape2D.new()
	save_rect.size = Vector2(40, 60)
	save_shape.shape = save_rect
	area.add_child(save_shape)
	
	add_child(root)

	# Visual: PNG do checkpoint
	var pen := Sprite2D.new()
	pen.texture = load("res://chekpoint.png") 
	pen.scale = Vector2(0.08, 0.08) # Ajusta este valor se a imagem ficar muito grande/pequena
	root.add_child(pen) 

	# Brilho pulsante via _process (sem AnimationPlayer para evitar problemas de NodePath)
	var glow := Polygon2D.new()
	glow.name = "Glow"
	glow.polygon = PackedVector2Array([
		Vector2(-8, -40), Vector2(8, -40),
		Vector2(8, 24),   Vector2(-8, 24)
	])
	glow.color = Color(1.0, 0.95, 0.4, 0.0)
	root.add_child(glow)

	# Timer para pulsar o brilho
	var t := Timer.new()
	t.wait_time = 0.016
	t.autostart = true
	root.add_child(t)
	t.timeout.connect(func():
		if not is_instance_valid(glow):
			return
		var pulse := 0.5 + 0.5 * sin(Time.get_ticks_msec() / 350.0)
		glow.color.a = pulse * 0.4
	)

	# Área de interação
	var interaction_area := Area2D.new()
	interaction_area.name = "Area2D"
	interaction_area.collision_layer = 0
	interaction_area.collision_mask = 2147483647  # Detect all layers
	root.add_child(interaction_area)
	var interaction_shape := CollisionShape2D.new()
	var interaction_rect := RectangleShape2D.new()
	interaction_rect.size = Vector2(70, 90)
	interaction_shape.shape = interaction_rect
	interaction_area.add_child(interaction_shape)



func _show_story_text() -> void:
	var story_ui := CanvasLayer.new()
	story_ui.layer = 15
	get_tree().current_scene.add_child(story_ui)

	var panel := Panel.new()
	panel.set_anchors_preset(Control.PRESET_CENTER)
	panel.position = Vector2(50, 0)
	panel.custom_minimum_size = Vector2(440, 320)
	_style_story_panel(panel)
	story_ui.add_child(panel)

	var vbox := VBoxContainer.new()
	vbox.set_anchors_preset(Control.PRESET_FULL_RECT)
	vbox.offset_left = 24.0
	vbox.offset_top = 20.0
	vbox.offset_right = -24.0
	vbox.offset_bottom = -20.0
	vbox.add_theme_constant_override("separation", 20)
	panel.add_child(vbox)

	var label1 := Label.new()
	label1.text = "Porquê? Porque fizeste isto? Achaste que eras forte o suficiente para ir contra a lei? Pois bem, acho que estás a alucinar se pensas que vais conseguir desafiar a lei a nível mundial."
	label1.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	label1.custom_minimum_size = Vector2(390, 0)
	label1.add_theme_color_override("font_color", Color(0.94, 0.91, 0.86))
	label1.add_theme_font_size_override("font_size", 15)
	vbox.add_child(label1)

	var sep := HSeparator.new()
	var sep_style := StyleBoxFlat.new()
	sep_style.bg_color = Color(0.72, 0.55, 0.22, 0.4)
	sep_style.content_margin_top = 1.0
	sep.add_theme_stylebox_override("separator", sep_style)
	vbox.add_child(sep)

	var label2 := Label.new()
	label2.text = "Os teus pais são os culpados, nada me fará pensar o contrário. Pelo menos tentei dar o meu melhor, tentei impedir-te. Fiz a minha parte..."
	label2.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	label2.custom_minimum_size = Vector2(390, 0)
	label2.add_theme_color_override("font_color", Color(0.90, 0.76, 0.38))
	label2.add_theme_font_size_override("font_size", 15)
	vbox.add_child(label2)

	panel.modulate.a = 0.0
	var intro := create_tween()
	intro.tween_property(panel, "modulate:a", 1.0, 0.45).set_ease(Tween.EASE_OUT)

	await get_tree().create_timer(15.0).timeout
	if is_instance_valid(story_ui):
		var outro := create_tween()
		outro.tween_property(panel, "modulate:a", 0.0, 0.5)
		await outro.finished
		story_ui.queue_free()


func _style_story_panel(panel: Panel) -> void:
	var style := StyleBoxFlat.new()
	style.bg_color = Color(0.05, 0.04, 0.08, 0.96)
	style.border_color = Color(0.78, 0.60, 0.28)
	style.set_border_width_all(2)
	style.shadow_color = Color(0, 0, 0, 0.5)
	style.shadow_size = 10
	style.shadow_offset = Vector2(0, 4)
	style.set_corner_radius_all(6)
	panel.add_theme_stylebox_override("panel", style)


func _exit_tree() -> void:
	GameManager.in_boss_arena = false
	GameManager.hide_boss_bar()
