extends Node2D

## Segunda arena de boss - Boss T

@onready var _player: CharacterBody2D = $player
@onready var _boss: Node = $BossT
@onready var _exit_area: Area2D = $ExitArea
@onready var _camera: Camera2D = $Camera2D

var _shake_intensity: float = 0.0

func _process(delta: float) -> void:
	if _shake_intensity > 0.0:
		_camera.offset = Vector2(
			randf_range(-_shake_intensity, _shake_intensity),
			randf_range(-_shake_intensity, _shake_intensity)
		)
		_shake_intensity = move_toward(_shake_intensity, 0.0, delta * 20.0)
	else:
		_camera.offset = Vector2.ZERO

func _ready() -> void:
	if GameManager.boss_t_defeated:
		GameManager.set_game_state(GameManager.GameState.EXPLORATION)
		GameManager.in_boss_arena = false
	else:
		GameManager.set_game_state(GameManager.GameState.CUTSCENE)
		GameManager.in_boss_arena = true
	_player.apply_stat_bonus()
	
	# Check if boss is already defeated
	print("Boss Arena 2: Checking boss_t_defeated: ", GameManager.boss_t_defeated)
	if GameManager.boss_t_defeated:
		print("Boss Arena 2: Boss already defeated, spawning save point")
		_spawn_save_point()
		# Remove boss if already defeated
		if _boss and is_instance_valid(_boss):
			_boss.queue_free()
			_boss = null
	else:
		print("Boss Arena 2: Boss not defeated, setting up boss fight and starting intro")
		# Setup boss
		if _boss:
			_boss.set_player_target(_player)
			_boss.boss_defeated.connect(_on_boss_defeated)
			_boss.health_changed.connect(_on_health_changed)
			
			# Tocar a música do boss imediatamente quando entra na cena
			var music_path = "res://tren.MP3"
			if ResourceLoader.exists(music_path):
				MusicManager.play_boss_music(music_path)
				print("Boss Arena 2: Starting music tren.MP3 immediately on ready")
			else:
				print("Boss Arena 2: tren.MP3 not found on ready fallback...")
				
			_run_boss_intro()
	
	# Connect exit area
	_exit_area.body_entered.connect(_on_exit_area_entered)
	
	# Only play boss music if boss is not defeated (started after intro)
	if GameManager.boss_t_defeated:
		print("Boss Arena 2: Boss already defeated, playing main theme music")
		# Play main theme music when boss is defeated
		MusicManager.resume_background_music()

func _run_boss_intro() -> void:
	if not _boss:
		return
	
	# Colocar o boss lá em cima, fora do ecrã, e ajustar o alvo ligeiramente mais para baixo
	var base_target_pos = _boss.global_position
	var target_pos = base_target_pos + Vector2(0, 15) # Cai 15px mais em baixo
	var start_pos = Vector2(target_pos.x, -300.0)
	_boss.global_position = start_pos
	
	# Garantir que o boss e o seu sprite estão visíveis e no Z-index correto
	_boss.visible = true
	if _boss is CanvasItem:
		_boss.z_index = 5
	var b_sprite = _boss.get_node_or_null("Sprite2D")
	if b_sprite:
		b_sprite.visible = true
		b_sprite.modulate.a = 1.0
	
	# Parar o AnimationPlayer para evitar que sobrescreva a textura estática durante a queda
	var anim_player = _boss.get_node_or_null("AnimationPlayer")
	if anim_player:
		anim_player.stop()
	
	# Definir a textura estática solicitada para a queda
	if b_sprite:
		b_sprite.texture = load("res://T ATACK/1.png")
	
	# Criar o Tween para controlar o tempo exato (7 segundos no total)
	var tween = create_tween()
	
	# 1. Queda épica (inicia aos 0.5s e demora 0.8s até atingir o solo)
	tween.tween_interval(0.5)
	
	tween.tween_property(_boss, "global_position:y", target_pos.y, 0.8)\
		.set_trans(Tween.TRANS_QUAD)\
		.set_ease(Tween.EASE_IN)
	
	# 2. Impacto e tremor (aos 1.3s de timeline)
	tween.tween_callback(func():
		_shake_intensity = 18.0
		_play_impact_sound()
		_spawn_impact_particles(target_pos)
		
		# Ativar a animação de impacto ao tocar no chão
		var anim_p = _boss.get_node_or_null("AnimationPlayer")
		if anim_p and anim_p.has_animation("ultimatehit"):
			anim_p.play("ultimatehit")
		
		# Fazer o boss "perfurar" o chão, afundando bastante (25px)
		var pierce_tween = create_tween()
		var pierce_pos = target_pos + Vector2(0, 25)
		pierce_tween.tween_property(_boss, "global_position", pierce_pos, 0.15)
		pierce_tween.tween_property(_boss, "global_position", target_pos, 0.85)\
			.set_trans(Tween.TRANS_SINE)\
			.set_ease(Tween.EASE_OUT)
	)
	# Esperar a animação ultimatehit terminar (0.6s)
	tween.tween_interval(0.6)
	
	# Repor o sprite estático para evitar invisibilidade na folga (tempo: 1.9s)
	tween.tween_callback(func():
		var anim_p = _boss.get_node_or_null("AnimationPlayer")
		if anim_p:
			anim_p.stop()
		var b_sp = _boss.get_node_or_null("Sprite2D")
		if b_sp:
			b_sp.texture = load("res://T ATACK/1.png")
	)
	
	# Esperar o resto da folga (restantes 0.6s para somar os 1.2s originais de intervalo até aos 2.5s)
	tween.tween_interval(0.6)
	
	# 3. Diálogo de Boss T com legenda épica e estética mais abaixo (aos 2.5s)
	tween.tween_callback(func():
		if _boss.has_method("_play_anim"):
			_boss._play_anim("walk")
		_show_epic_subtitle("Bem que podiam ter-me avisado que os efeitos colaterais seriam a RAIVA.", 3.8)
	)
	
	# Deixar o diálogo no ecrã por 3.8s (total decorrido: 2.5s + 3.8s = 6.3s)
	tween.tween_interval(3.8)
	
	# 4. Finalização e início do combate (restantes 0.7s para fechar exatamente os 7.0s)
	tween.tween_interval(0.7)
	
	tween.tween_callback(func():
		print("Boss Arena 2: Intro concluída (7 segundos)! A começar combate.")
		GameManager.set_game_state(GameManager.GameState.COMBAT)
		if _boss:
			_boss.set_aggro(true)
			GameManager.notify_boss_health(1.0, "T")
	)

var _subtitle_layer: CanvasLayer = null
var _subtitle_label: Label = null

func _show_epic_subtitle(text: String, duration: float) -> void:
	if _subtitle_layer and is_instance_valid(_subtitle_layer):
		_subtitle_layer.queue_free()
	
	_subtitle_layer = CanvasLayer.new()
	_subtitle_layer.layer = 15 # Garante que fica à frente do HUD normal
	add_child(_subtitle_layer)
	
	_subtitle_label = Label.new()
	_subtitle_label.text = text
	
	# Alinhamento e posicionamento
	_subtitle_label.anchor_left = 0.0
	_subtitle_label.anchor_right = 1.0
	_subtitle_label.anchor_top = 1.0
	_subtitle_label.anchor_bottom = 1.0
	_subtitle_label.offset_left = 40.0
	_subtitle_label.offset_right = -40.0
	_subtitle_label.offset_top = -60.0 # Posicionamento estratégico mais abaixo, fora dos elementos do HUD
	_subtitle_label.offset_bottom = -20.0
	
	_subtitle_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_subtitle_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	
	# Override de temas para uma estética cinemática premium
	_subtitle_label.add_theme_color_override("font_color", Color(1.0, 0.22, 0.22)) # Vermelho vibrante de raiva
	_subtitle_label.add_theme_font_size_override("font_size", 18) # Legível e elegante
	
	# Contorno preto grosso para alto contraste
	_subtitle_label.add_theme_color_override("font_outline_color", Color(0.0, 0.0, 0.0, 1.0))
	_subtitle_label.add_theme_constant_override("outline_size", 5)
	
	# Sombra
	_subtitle_label.add_theme_color_override("font_shadow_color", Color(0.0, 0.0, 0.0, 0.7))
	_subtitle_label.add_theme_constant_override("shadow_offset_x", 2)
	_subtitle_label.add_theme_constant_override("shadow_offset_y", 2)
	
	# Animação de fade-in e slide-up cinemático
	_subtitle_label.modulate.a = 0.0
	_subtitle_label.offset_top = -50.0
	_subtitle_label.offset_bottom = -10.0
	_subtitle_layer.add_child(_subtitle_label)
	
	var in_tween = create_tween()
	in_tween.set_parallel(true)
	in_tween.tween_property(_subtitle_label, "modulate:a", 1.0, 0.35)
	in_tween.tween_property(_subtitle_label, "offset_top", -60.0, 0.35)
	in_tween.tween_property(_subtitle_label, "offset_bottom", -20.0, 0.35)
	
	# Agendar fade out
	await get_tree().create_timer(duration - 0.4).timeout
	
	if is_instance_valid(_subtitle_label):
		var out_tween = create_tween()
		out_tween.set_parallel(true)
		out_tween.tween_property(_subtitle_label, "modulate:a", 0.0, 0.35)
		out_tween.tween_property(_subtitle_label, "offset_top", -70.0, 0.35)
		out_tween.tween_property(_subtitle_label, "offset_bottom", -30.0, 0.35)
		out_tween.finished.connect(func():
			if is_instance_valid(_subtitle_layer):
				_subtitle_layer.queue_free()
				_subtitle_layer = null
				_subtitle_label = null
		)

func _play_impact_sound() -> void:
	var p1 = AudioStreamPlayer.new()
	p1.pitch_scale = 0.4
	p1.volume_db = 8.0
	p1.stream = load("res://espada sound.MP3")
	add_child(p1)
	p1.play()
	p1.finished.connect(p1.queue_free)
	
	var p2 = AudioStreamPlayer.new()
	p2.pitch_scale = 0.5
	p2.volume_db = 5.0
	p2.stream = load("res://dash.MP3")
	add_child(p2)
	p2.play()
	p2.finished.connect(p2.queue_free)

func _spawn_impact_particles(pos: Vector2) -> void:
	var feet_pos = pos + Vector2(0, 45) # No chão
	
	# Emitter 1: Detritos e poeira cinzenta pesada
	var debris = CPUParticles2D.new()
	debris.position = feet_pos
	debris.emitting = true
	debris.one_shot = true
	debris.amount = 50
	debris.lifetime = 1.3
	debris.explosiveness = 0.85
	debris.spread = 180.0
	debris.gravity = Vector2(0, 180)
	debris.initial_velocity_min = 70.0
	debris.initial_velocity_max = 160.0
	debris.scale_amount_min = 4.0
	debris.scale_amount_max = 8.0
	
	var gradient_debris = Gradient.new()
	gradient_debris.colors = PackedColorArray([Color(0.45, 0.45, 0.45, 0.95), Color(0.45, 0.45, 0.45, 0.0)])
	debris.color_ramp = gradient_debris
	add_child(debris)
	
	# Emitter 2: Faíscas incandescentes da explosão
	var sparks = CPUParticles2D.new()
	sparks.position = feet_pos
	sparks.emitting = true
	sparks.one_shot = true
	sparks.amount = 40
	sparks.lifetime = 0.9
	sparks.explosiveness = 0.95
	sparks.spread = 180.0
	sparks.gravity = Vector2(0, 320)
	sparks.initial_velocity_min = 100.0
	sparks.initial_velocity_max = 240.0
	sparks.scale_amount_min = 2.0
	sparks.scale_amount_max = 5.0
	
	var gradient_sparks = Gradient.new()
	gradient_sparks.colors = PackedColorArray([Color(1.0, 0.75, 0.15, 1.0), Color(1.0, 0.25, 0.0, 0.0)])
	sparks.color_ramp = gradient_sparks
	add_child(sparks)
	
	# Limpeza de ambos os emissores
	get_tree().create_timer(1.5).timeout.connect(func():
		if is_instance_valid(debris): debris.queue_free()
		if is_instance_valid(sparks): sparks.queue_free()
	)

func _on_boss_defeated() -> void:
	GameManager.in_boss_arena = false
	GameManager.set_game_state(GameManager.GameState.EXPLORATION)
	GameManager.boss_t_defeated = true  # Mark Boss T as defeated
	GameManager.hide_boss_bar()
	GameManager.add_stat_points(4)  # Pontos para o segundo boss
	GameManager.set_checkpoint("res://scenes/boss_arena_2.tscn", "SpawnSavePoint")
	GameManager.message_requested.emit("Boss T derrotado! 4 pontos ganhos.", 3.5)
	
	# Parar música de boss e voltar música normal
	MusicManager.stop_all_music()
	MusicManager.resume_background_music()
	
	await get_tree().create_timer(1.5).timeout
	_spawn_save_point()
	
	# Clean up boss
	if _boss and is_instance_valid(_boss):
		_boss.queue_free()

func _on_health_changed(current: int, max_hp: int) -> void:
	GameManager.notify_boss_health(float(current) / float(max_hp), "T")

func _spawn_save_point() -> void:
	var save_point = Node2D.new()
	save_point.name = "SavePoint"
	save_point.global_position = $SpawnSavePoint.global_position
	save_point.set_script(load("res://ui/save_point_interact.gd"))
	add_child(save_point)
	
	# Visual: PNG do checkpoint
	var pen = Sprite2D.new()
	pen.texture = load("res://chekpoint.png") 
	pen.scale = Vector2(0.08, 0.08) # Ajusta este valor se a imagem ficar muito grande/pequena
	save_point.add_child(pen)
	
	# Área de interação
	var area = Area2D.new()
	area.name = "Area2D"
	area.collision_layer = 0
	area.collision_mask = 2147483647
	save_point.add_child(area)
	var shape = CollisionShape2D.new()
	var rect = RectangleShape2D.new()
	rect.size = Vector2(70, 90)
	shape.shape = rect
	area.add_child(shape)

func _on_exit_area_entered(body: Node) -> void:
	if not body.is_in_group("player"):
		return
	if not GameManager.boss_t_defeated:
		GameManager.message_requested.emit("Derrota o T antes de avançar.", 2.5)
		return
	_transition_to_next_area()

func _transition_to_next_area() -> void:
	GameManager.set_game_state(GameManager.GameState.TRANSITION)
	GameManager.message_requested.emit("A avançar para a zona das pedras...", 2.0)
	await get_tree().create_timer(2.0).timeout
	Transition.fade_to_scene("res://scenes/rock_area.tscn")

func _exit_tree() -> void:
	GameManager.in_boss_arena = false
	GameManager.hide_boss_bar()
	MusicManager.resume_background_music()
