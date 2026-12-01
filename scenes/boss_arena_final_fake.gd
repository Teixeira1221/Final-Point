extends Node2D

## Arena Final - Cinematic Boss Battle com Z e Vírgula

@onready var _player: CharacterBody2D = $player
@onready var _trigger_area: Area2D = $TriggerArea  # Configurable trigger area

var _event_triggered: bool = false

# Z Character
var _z_boss: CharacterBody2D
var _z_sprite: AnimatedSprite2D  # Changed to AnimatedSprite2D for sprite animations
var _z_anim: AnimationPlayer

# Vírgula Character
var _virgula_boss: CharacterBody2D
var _virgula_sprite: AnimatedSprite2D  # Changed to AnimatedSprite2D for sprite animations
var _virgula_anim: AnimationPlayer

# Cinematic UI
var _dialogue_ui: CanvasLayer
var _dark_overlay: ColorRect

# Game State
var _in_cinematic: bool = false
var _final_boss_active: bool = false
var _is_skipping: bool = false

# Ending Artefacts
var _z_artifact_node: Node2D
var _altar_node: Node2D
var _artifact_enabled: bool = false
var _altar_prompt_ui: Control = null
var _escape_triggered: bool = false

const ARTIFACT_SPRITE_PATH: String = "res://Z_artefactos.png" # Coloca aqui o caminho, ex: "res://sprites/artifact_z.png"
const ARTIFACT_SCALE: Vector2 = Vector2(0.03, 0.03) # Tamanho base do sprite. Ajusta aqui (ex: 0.1 para mais pequeno, 0.3 para maior)
const ALTAR_SPRITE_PATH: String = "res://altar.png" # Caminho do sprite do Altar
const ALTAR_SCALE: Vector2 = Vector2(0.1, 0.1) # Escala base do Altar. Ajusta aqui (ex: 0.03 para mais pequeno, 0.05 para maior)
const ALTAR_COMPLETE_SPRITE_PATH: String = "res://altar_completo.png" # Caminho do sprite do Altar ativado/completo

func _ready() -> void:
	print("Boss Arena Final: _ready() called")
	GameManager.set_game_state(GameManager.GameState.EXPLORATION)
	GameManager.in_boss_arena = false
	_player.apply_stat_bonus()
	
	# Connect trigger area
	if _trigger_area:
		_trigger_area.body_entered.connect(_on_trigger_area_entered)
		print("Trigger area connected: ", _trigger_area.name)
	else:
		push_error("TriggerArea not found! Please add an Area2D named 'TriggerArea' to the scene.")
	
	# Start background music
	MusicManager.resume_background_music()
	
	# Handle returning to a defeated boss
	if GameManager.boss_virgula_defeated:
		print("Boss Arena Final: Boss already defeated, skipping to cleanup")
		_event_triggered = true
		if _trigger_area:
			_trigger_area.queue_free()
		
		# Spawn save point immediately (mais à direita para desimpedir o centro)
		_spawn_save_point_at_pos(Vector2(250, 250)) # Posição mais à direita
		
		# Spawn Z artifact immediately so they can pick it up!
		_artifact_enabled = true
		_spawn_z_artifact(Vector2(0, 250))
		
		# If we are loading from a save, position player at the checkpoint
		if GameManager.checkpoint_scene_path == "res://scenes/Boss_Arena_Final_Fake.tscn":
			_player.global_position = Vector2(250, 250)
			print("Boss Arena Final: Positioned player at checkpoint on the right")

func _on_trigger_area_entered(body: Node) -> void:
	print("DEBUG: Something entered trigger area: ", body.name, " | Groups: ", body.get_groups())
	
	if _event_triggered:
		print("DEBUG: Event already triggered, ignoring")
		return
	
	if body.is_in_group("player"):
		print("DEBUG: Player detected! Starting Z cinematic!")
		_event_triggered = true
		_start_cinematic_sequence()
	else:
		print("DEBUG: Body is not in 'player' group")

func _start_cinematic_sequence() -> void:
	print("=== STARTING CINEMATIC SEQUENCE ===")
	_in_cinematic = true
	
	# Disable player control
	GameManager.set_game_state(GameManager.GameState.CUTSCENE)
	_player.set_physics_process(false)
	
	# Screen darkens
	_create_dark_overlay()
	
	# Dramatic sound
	_play_dramatic_sound()
	
	# Wait for effect
	await get_tree().create_timer(1.0).timeout
	if _is_skipping: return
	
	# Z falls from sky
	await _z_falls_from_sky()
	if _is_skipping: return
	
	# Dialogue Sequence
	await _dialogue_sequence_z_speaks()
	if _is_skipping: return
	
	# Player response
	await _dialogue_player_response()
	if _is_skipping: return
	
	# Z reveal
	await _dialogue_z_reveal()
	if _is_skipping: return
	
	# True Boss Entrance - Vírgula
	await _virgula_entrance()
	if _is_skipping: return
	
	# Z Death
	await _z_death_sequence()
	if _is_skipping: return
	
	# Transformation
	await _virgula_transformation()
	if _is_skipping: return
	
	# Final Dialogue
	await _final_dialogue_virgula()
	if _is_skipping: return
	
	# Start Final Boss Fight
	await _start_final_boss_fight()

func _create_dark_overlay() -> void:
	_dialogue_ui = CanvasLayer.new()
	_dialogue_ui.layer = 100  # Above everything
	add_child(_dialogue_ui)
	
	_dark_overlay = ColorRect.new()
	_dark_overlay.set_anchors_preset(Control.PRESET_FULL_RECT)
	_dark_overlay.color = Color(0, 0, 0, 0.6)
	_dialogue_ui.add_child(_dark_overlay)
	
	# Fade in
	var tween = create_tween()
	tween.tween_property(_dark_overlay, "color:a", 0.6, 1.0)
	
	# Botão de Skip
	var skip_btn = Button.new()
	skip_btn.text = "PASSAR DIÁLOGO (SKIP)"
	skip_btn.name = "SkipButton"
	skip_btn.position = Vector2(20, 20)
	skip_btn.add_theme_color_override("font_color", Color.WHITE)
	skip_btn.pressed.connect(_on_skip_pressed)
	_dialogue_ui.add_child(skip_btn)

func _on_skip_pressed() -> void:
	if _final_boss_active or _is_skipping: return
	print(">>> SKIP PRESSED: Saltando para a batalha!")
	_is_skipping = true
	
	# Remover UI de diálogo antiga se houver
	if _dialogue_ui:
		for child in _dialogue_ui.get_children():
			if child is Panel: # Caixas de diálogo
				child.queue_free()
			if child.name == "SkipButton":
				child.queue_free()
			
	_start_final_boss_fight()

func _play_dramatic_sound() -> void:
	# Play a dramatic sound effect
	# For now, we'll use a placeholder - in real implementation add actual sound
	print("Playing dramatic sound...")
	var audio_player = AudioStreamPlayer.new()
	# Load dramatic sound
	var stream = load("res://sounds/dramatic_impact.ogg")
	if stream:
		audio_player.stream = stream
		add_child(audio_player)
		audio_player.play()

func _z_falls_from_sky() -> void:
	print("Z falling from sky...")
	
	# Create Z character
	_z_boss = CharacterBody2D.new()
	_z_boss.name = "ZBoss"
	add_child(_z_boss)
	
	# Z Sprite - AnimatedSprite2D for sprite animations
	_z_sprite = AnimatedSprite2D.new()
	_z_sprite.name = "ZSprite"
	_z_sprite.scale = Vector2(2, 2)  # Scale up for visibility
	
	# Load Z FALL sprite (single image)
	var z_sprite_frames = SpriteFrames.new()
	var z_fall_texture = load("res://boss_z.png")
	if z_fall_texture:
		z_sprite_frames.add_animation("fall")
		z_sprite_frames.add_frame("fall", z_fall_texture)
		z_sprite_frames.set_animation_loop("fall", false)
		_z_sprite.sprite_frames = z_sprite_frames
		_z_sprite.play("fall")
		print("✅ Z fall sprite loaded: boss_z_fall.png")
	else:
		print("❌ ERRO: Sprite não encontrado! Cria: res://sprites/boss_z_fall.png")
		# Create simple placeholder to show where Z should be
		var placeholder = Polygon2D.new()
		placeholder.polygon = PackedVector2Array([
			Vector2(-30, -40), Vector2(30, -40),
			Vector2(30, 40), Vector2(-30, 40)
		])
		placeholder.color = Color(0.5, 0, 0.5, 0.8)
		_z_sprite.add_child(placeholder)
	_z_boss.add_child(_z_sprite)
	
	# AnimationPlayer for Z
	_z_anim = AnimationPlayer.new()
	_z_anim.name = "ZAnimationPlayer"
	# Load animation library
	var z_anim_lib = load("res://animations/z_anims.res")
	if z_anim_lib:
		_z_anim.add_animation_library("z_anims", z_anim_lib)
	_z_boss.add_child(_z_anim)
	
	# Start position (high in sky)
	_z_boss.global_position = Vector2(0, -500)
	
	# Fall animation
	var tween = create_tween()
	tween.set_ease(Tween.EASE_IN)
	tween.set_trans(Tween.TRANS_QUAD)
	tween.tween_property(_z_boss, "global_position:y", 250, 2.0)  # Fall to ground
	
	await tween.finished
	
	if _is_skipping or not is_instance_valid(_z_boss): return
	
	# Landing impact effect
	_play_landing_impact()
	
	# Z faces player (imagem espelhada)
	_z_sprite.flip_h = _player.global_position.x < _z_boss.global_position.x
	
	await get_tree().create_timer(0.5).timeout

func _play_landing_impact() -> void:
	if _is_skipping or not is_instance_valid(_z_boss): return
	print("Landing impact!")
	# Screen shake
	_camera_shake(0.5, 10.0)
	
	# Dust effect
	_create_dust_effect(_z_boss.global_position)

func _camera_shake(duration: float, intensity: float) -> void:
	var camera = get_viewport().get_camera_2d()
	if camera:
		var shake_tween = create_tween()
		shake_tween.set_parallel(true)
		for i in range(int(duration * 10)):
			shake_tween.tween_property(camera, "offset", Vector2(randf_range(-intensity, intensity), randf_range(-intensity, intensity)), 0.05)
		shake_tween.tween_property(camera, "offset", Vector2.ZERO, 0.1)

func _create_dust_effect(position: Vector2) -> void:
	for i in range(8):
		var dust = ColorRect.new()
		dust.size = Vector2(8, 8)
		dust.color = Color(0.5, 0.5, 0.5, 0.6)
		dust.global_position = position + Vector2(randf_range(-30, 30), randf_range(-10, 10))
		add_child(dust)
		
		var tween = create_tween()
		tween.set_parallel(true)
		tween.tween_property(dust, "position:y", dust.position.y - 50, 1.0)
		tween.tween_property(dust, "modulate:a", 0.0, 1.0)
		tween.tween_callback(dust.queue_free).set_delay(1.0)

func _dialogue_sequence_z_speaks() -> void:
	print("Z speaks...")
	
	await _show_dialogue_box("Z", "O que pensas que estás a fazer aqui...?\nInvocar-me?\nQue ousadia...", 4.0)
	if _is_skipping: return
	await get_tree().create_timer(1.0).timeout
	if _is_skipping: return
	
	await _show_dialogue_box("Z", "Vais mesmo seguir o mesmo caminho que os idiotas dos teus pais?!", 4.0)
	if _is_skipping: return
	await get_tree().create_timer(1.0).timeout
	if _is_skipping: return
	
	await _show_dialogue_box("Z", "Eles mataram-no.", 3.0)
	if _is_skipping: return
	await get_tree().create_timer(1.5).timeout

func _dialogue_player_response() -> void:
	print("Player responds...")
	
	await _show_dialogue_box("Player", "Mataram quem?!\nEstás doente?!\nEles não mataram ninguém!", 4.0)
	if _is_skipping: return
	await get_tree().create_timer(1.0).timeout

func _dialogue_z_reveal() -> void:
	print("Z reveals...")
	
	await _show_dialogue_box("Z", "Quanta inocência...", 3.0)
	if _is_skipping: return
	await get_tree().create_timer(1.0).timeout
	if _is_skipping: return
	
	await _show_dialogue_box("Z", "Eles esconderam-te a verdade.", 3.0)
	if _is_skipping: return
	await get_tree().create_timer(1.5).timeout
	if _is_skipping: return
	
	await _show_dialogue_box("Z", "O teu irmão... a Vírgula.", 3.0)
	MusicManager.play_boss_music("res://musica bossfight virgula.MP3")
	if _is_skipping: return
	await get_tree().create_timer(2.0).timeout

func _show_dialogue_box(speaker: String, text: String, duration: float) -> void:
	# Se estivermos a dar skip na intro, não mostrar caixas
	# Mas permitir diálogos se a boss fight já tiver acabado (morte)
	if _is_skipping and not _in_death_dialogue: return
	
	# Create dialogue box
	var dialogue_box = Panel.new()
	dialogue_box.set_anchors_preset(Control.PRESET_CENTER_BOTTOM)
	dialogue_box.position = Vector2(-250, -150)
	dialogue_box.custom_minimum_size = Vector2(500, 120)
	_dialogue_ui.add_child(dialogue_box)
	
	# Style
	var style = StyleBoxFlat.new()
	style.bg_color = Color(0.05, 0.05, 0.1, 0.95)
	style.border_color = Color(0.8, 0.2, 0.2)
	style.set_border_width_all(3)
	style.set_corner_radius_all(8)
	dialogue_box.add_theme_stylebox_override("panel", style)
	
	# Speaker label
	var speaker_label = Label.new()
	speaker_label.text = speaker
	speaker_label.position = Vector2(10, 5)
	speaker_label.add_theme_color_override("font_color", Color(0.9, 0.3, 0.3))
	speaker_label.add_theme_font_size_override("font_size", 18)
	dialogue_box.add_child(speaker_label)
	
	# Text label
	var text_label = Label.new()
	text_label.text = text
	text_label.position = Vector2(15, 35)
	text_label.custom_minimum_size = Vector2(470, 80)
	text_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	text_label.add_theme_color_override("font_color", Color.WHITE)
	text_label.add_theme_font_size_override("font_size", 16)
	dialogue_box.add_child(text_label)
	
	# Show with animation
	dialogue_box.modulate.a = 0
	var tween = create_tween()
	tween.tween_property(dialogue_box, "modulate:a", 1.0, 0.3)
	
	# Wait duration
	var timer = get_tree().create_timer(duration)
	await timer.timeout
	
	if _is_skipping or not is_instance_valid(dialogue_box): return
	
	# Hide with animation
	var hide_tween = create_tween()
	hide_tween.tween_property(dialogue_box, "modulate:a", 0.0, 0.3)
	await hide_tween.finished
	
	if is_instance_valid(dialogue_box):
		dialogue_box.queue_free()

func _virgula_entrance() -> void:
	print("Vírgula entrance...")
	
	# Create Vírgula character
	_virgula_boss = CharacterBody2D.new()
	_virgula_boss.name = "VirgulaBoss"
	_virgula_boss.z_index = 2 # Garante que a Vírgula fica por cima do artefacto (z_index = 0)
	add_child(_virgula_boss)
	
	# Vírgula Sprite - AnimatedSprite2D for jump animation
	_virgula_sprite = AnimatedSprite2D.new()
	_virgula_sprite.name = "VirgulaSprite"
	_virgula_sprite.scale = Vector2(1.2, 1.2)  # Tamanho reduzido (ajusta este valor se precisares)
	
	# Load Virgula JUMP sprite sequence from folder
	var virgula_sprite_frames = SpriteFrames.new()
	var virgula_jump_loaded = _load_sprite_sequence("res://virgula JUMP/", virgula_sprite_frames, "jump", 10.0)
	
	if virgula_jump_loaded:
		_virgula_sprite.sprite_frames = virgula_sprite_frames
		print("✅ Virgula JUMP sequence loaded from folder")
	elif _virgula_anim and _virgula_anim.has_animation("virgula_anims/Virgula JUMP"):
		print("✅ Virgula JUMP AnimationPlayer loaded")
	else:
		print("❌ ERRO: Sprites não encontrados! Cria pasta: res://virgula JUMP/")
		# Create simple placeholder to show where Virgula should be
		var placeholder = Polygon2D.new()
		placeholder.polygon = PackedVector2Array([
			Vector2(-20, -40), Vector2(20, -40),
			Vector2(20, 40), Vector2(-20, 40)
		])
		placeholder.color = Color(0, 0, 0.5, 0.8)
		_virgula_sprite.add_child(placeholder)
	_virgula_boss.add_child(_virgula_sprite)
	
	# AnimationPlayer for Virgula
	_virgula_anim = AnimationPlayer.new()
	_virgula_anim.name = "VirgulaAnimationPlayer"
	# Load animation library
	var virgula_anim_lib = load("res://animations/virgula_anims.res")
	if virgula_anim_lib:
		_virgula_anim.add_animation_library("virgula_anims", virgula_anim_lib)
	_virgula_boss.add_child(_virgula_anim)
	
	# Começar do canto superior direito (em relação ao Z)
	_virgula_boss.global_position = _z_boss.global_position + Vector2(600, -500)
	
	# Virada para o Z durante o salto (imagem espelhada)
	_virgula_sprite.flip_h = _z_boss.global_position.x < _virgula_boss.global_position.x
	
	# Play "Virgula JUMP" sprite animation and move
	print("Playing Virgula JUMP animation")
	
	# Play jump sprite animation if available
	var using_sprite_anim = false
	if _virgula_sprite.sprite_frames and _virgula_sprite.sprite_frames.has_animation("jump"):
		_virgula_sprite.play("jump")
		print("Virgula jump sprite animation started")
		using_sprite_anim = true
	elif _virgula_anim and _virgula_anim.has_animation("virgula_anims/Virgula JUMP"):
		# Fallback to AnimationPlayer
		_virgula_anim.play("virgula_anims/Virgula JUMP")
		print("Virgula JUMP AnimationPlayer started")
	
	# Move Virgula up to Z position while animation plays
	var jump_tween = create_tween()
	jump_tween.set_parallel(true)
	# X move-se de forma linear (velocidade constante na horizontal)
	jump_tween.tween_property(_virgula_boss, "global_position:x", _z_boss.global_position.x, 0.7).set_trans(Tween.TRANS_LINEAR)
	# Y move-se com gravidade (começa lento no ar e acelera brutalmente contra o chão)
	jump_tween.tween_property(_virgula_boss, "global_position:y", _z_boss.global_position.y - 50, 0.7).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_IN)
	
	# Wait for both animation and movement
	await jump_tween.finished
	
	# Also wait for sprite/animation if it's still playing
	if using_sprite_anim and _virgula_sprite.is_playing():
		await _virgula_sprite.animation_finished
	elif _virgula_anim and _virgula_anim.is_playing():
		await _virgula_anim.animation_finished
	
	# Crash down on Z - Efeito Dramático ("Assassination")!
	print("Vírgula crashes on Z!")
	_play_landing_impact()
	
	# Efeito 1: Hitstop (o jogo abranda drasticamente por um milésimo de segundo para dar sensação de impacto fatal)
	Engine.time_scale = 0.1
	
	# Efeito 2: Flash e Corte de Sangue/Energia estilo anime
	var hit_flash = ColorRect.new()
	hit_flash.set_anchors_preset(Control.PRESET_FULL_RECT)
	hit_flash.color = Color(0, 0, 0, 0.75) # Ecrã escurece subitamente
	_dialogue_ui.add_child(hit_flash)
	
	var slash = ColorRect.new()
	slash.color = Color(0.7, 0, 0.1, 1.0) # Vermelho vivo
	slash.size = Vector2(2500, 15)
	slash.pivot_offset = Vector2(1250, 7.5) # Define o ponto de rotação no centro da linha
	slash.rotation = deg_to_rad(25)
	slash.position = (get_viewport_rect().size / 2) - slash.pivot_offset # Centrado perfeitamente no ecrã
	_dialogue_ui.add_child(slash)
	
	# Espera o hitstop passar (0.05 em time_scale 0.1 = meio segundo na vida real)
	await get_tree().create_timer(0.05).timeout
	Engine.time_scale = 1.0
	slash.queue_free()
	
	var flash_tween = create_tween()
	flash_tween.tween_property(hit_flash, "color:a", 0.0, 0.4)
	flash_tween.tween_callback(hit_flash.queue_free)
	
	# Efeito 3: Tremor de câmara extremo após o hitstop
	_camera_shake(1.0, 35.0)

func _z_death_sequence() -> void:
	if _is_skipping or not is_instance_valid(_z_boss): return
	print("Z death sequence...")
	
	# Play "Z DEATH" sprite animation from folder
	var z_death_loaded = false
	
	if _z_sprite.sprite_frames:
		# FPS reduzido para 3.0 para a morte ser mais lenta
		var z_death_loaded_frames = _load_sprite_sequence("res://Z death/", _z_sprite.sprite_frames, "death", 3.0)
		if z_death_loaded_frames:
			_z_sprite.play("death")
			print("✅ Playing Z DEATH animation")
			await _z_sprite.animation_finished
			z_death_loaded = true
		else:
			print("❌ ERRO: Coloca os sprites Z DEATH em: res://Z death/")
	
	# Fallback to AnimationPlayer if no sprites
	if not z_death_loaded and _z_anim and _z_anim.has_animation("z_anims/Z death"):
		_z_anim.speed_scale = 0.4 # Deixa a animação mais lenta
		_z_anim.play("z_anims/Z death")
		await _z_anim.animation_finished
		_z_anim.speed_scale = 1.0 # Repõe a velocidade
		z_death_loaded = true
	
	# O corpo do Z (último frame) fica no chão e NÃO é apagado aqui.
	# Será apagado quando a Vírgula começar a sua animação.
	
	_spawn_z_artifact(_z_boss.global_position)
	
	await get_tree().create_timer(0.5).timeout

func _virgula_transformation() -> void:
	print("Vírgula transformation...")
	
	# Vírgula stands up slowly
	var stand_tween = create_tween()
	stand_tween.set_ease(Tween.EASE_OUT)
	stand_tween.tween_property(_virgula_boss, "global_position:y", 250, 1.5)
	
	await stand_tween.finished
	
	# Play "Virgula DRESS" animation (transformation)
	print("Playing Virgula DRESS transformation")
	
	# Apagar o corpo do Z assim que a Vírgula começa a transformação
	if _z_boss != null and is_instance_valid(_z_boss):
		_z_boss.queue_free()
		_z_boss = null
		
	var dress_loaded = false
	if _virgula_sprite.sprite_frames:
		# FPS reduzido para 3.0 para a animação de vestir ser mais lenta e dramática
		var dress_loaded_frames = _load_sprite_sequence("res://Virgula DRESS/", _virgula_sprite.sprite_frames, "dress", 3.0)
		if dress_loaded_frames:
			_virgula_sprite.play("dress")
			print("✅ Playing Virgula DRESS sprite animation")
			await _virgula_sprite.animation_finished
			dress_loaded = true
			
	if not dress_loaded and _virgula_anim and _virgula_anim.has_animation("virgula_anims/Virgula DRESS"):
		_virgula_anim.speed_scale = 0.4 # Abranda a animação
		_virgula_anim.play("virgula_anims/Virgula DRESS")
		await _virgula_anim.animation_finished
		_virgula_anim.speed_scale = 1.0 # Repõe a velocidade ao normal
	
	# Flash effect
	var flash = ColorRect.new()
	flash.set_anchors_preset(Control.PRESET_FULL_RECT)
	flash.color = Color.WHITE
	_dialogue_ui.add_child(flash)
	
	var flash_tween = create_tween()
	flash_tween.tween_property(flash, "modulate:a", 0.0, 0.5)
	await flash_tween.finished
	flash.queue_free()
	
	# Change appearance (glow effect)
	var transform_tween = create_tween()
	transform_tween.tween_property(_virgula_sprite, "modulate", Color(0.8, 0.3, 0.9), 1.0)
	
	await transform_tween.finished
	await get_tree().create_timer(1.0).timeout

func _final_dialogue_virgula() -> void:
	print("Vírgula final dialogue...")
	
	await _show_dialogue_box("Vírgula", "Finalmente... encontramo-nos.", 3.0)
	if _is_skipping: return
	await get_tree().create_timer(1.0).timeout
	if _is_skipping: return
	
	await _show_dialogue_box("Vírgula", "Enquanto tu vivias na ignorância... eu fui esquecido.", 4.0)
	if _is_skipping: return
	await get_tree().create_timer(1.5).timeout
	if _is_skipping: return
	
	await _show_dialogue_box("Vírgula", "Agora vais perceber tudo.", 3.0)
	if _is_skipping: return
	await get_tree().create_timer(2.0).timeout

func _start_final_boss_fight() -> void:
	print("=== STARTING FINAL BOSS FIGHT ===")
	
	# Limpeza de emergência para o Skip
	if _z_boss: 
		_z_boss.queue_free()
		_z_boss = null
	
	if not _virgula_boss:
		# Criar Vírgula se o skip foi feito antes da entrada dela
		_virgula_boss = CharacterBody2D.new()
		_virgula_boss.name = "VirgulaBoss"
		_virgula_boss.z_index = 2 # Garante que a Vírgula fica por cima do artefacto
		add_child(_virgula_boss)
		
		_virgula_sprite = AnimatedSprite2D.new()
		_virgula_sprite.name = "VirgulaSprite"
		_virgula_sprite.scale = Vector2(1.2, 1.2)
		_virgula_boss.add_child(_virgula_sprite)
		
		# Forçar posição no chão
		_virgula_boss.global_position = Vector2(193, _player.global_position.y)
	else:
		# Se já existe, garantir que está na posição correta do fim da cutscene ou chão
		_virgula_boss.global_position.y = _player.global_position.y
	
	# Remover botão de skip se ainda existir (fim natural da cutscene)
	if _dialogue_ui:
		var skip_btn = _dialogue_ui.get_node_or_null("SkipButton")
		if skip_btn:
			skip_btn.queue_free()
	
	# Remove dark overlay
	if _dark_overlay:
		var fade_tween = create_tween()
		fade_tween.tween_property(_dark_overlay, "color:a", 0.0, 1.0)
		await fade_tween.finished
		_dark_overlay.queue_free()
	
	# Set game state to combat
	GameManager.set_game_state(GameManager.GameState.COMBAT)
	GameManager.in_boss_arena = true
	
	# Re-enable player control
	_player.set_physics_process(true)
	_in_cinematic = false
	# REMOVIDO: _is_skipping = false (não resetar aqui para não reativar diálogos da intro)
	
	# Setup Vírgula as final boss
	_setup_virgula_as_boss()
	
	# Show boss health bar
	GameManager.notify_boss_health(1.0, "Vírgula")
	
	# Play final boss music
	MusicManager.play_boss_music("res://musica bossfight virgula.MP3")
	
	# Visual effects intensity
	_increase_visual_effects()
	
	print("Final boss fight started!")

func _setup_virgula_as_boss() -> void:
	print("Setting up Vírgula as boss")
	
	# Add hurtbox to Vírgula
	var hurtbox = Area2D.new()
	hurtbox.name = "Hurtbox"
	hurtbox.collision_layer = 4
	hurtbox.collision_mask = 0
	hurtbox.monitoring = true
	_virgula_boss.add_child(hurtbox)
	
	var hurtbox_shape = CollisionShape2D.new()
	var shape = RectangleShape2D.new()
	shape.size = Vector2(40, 80)
	hurtbox_shape.shape = shape
	hurtbox.add_child(hurtbox_shape)
	
	# Add attack hitbox
	var attack_hit = Area2D.new()
	attack_hit.name = "AttackHitbox"
	attack_hit.collision_layer = 0
	attack_hit.collision_mask = 2
	_virgula_boss.add_child(attack_hit)
	
	var attack_shape = CollisionShape2D.new()
	var attack_rect = RectangleShape2D.new()
	attack_rect.size = Vector2(100, 80) # Hitbox maior para ser mais justo/eficaz
	attack_shape.shape = attack_rect
	attack_hit.add_child(attack_shape)
	
	# Add boss script/AI e Corpo Físico
	# Godot 4 ignora o move_and_slide() se não houver um CollisionShape2D anexado!
	var phys_shape = CollisionShape2D.new()
	var rect2 = RectangleShape2D.new()
	rect2.size = Vector2(40, 70) # Um pouco mais pequena para não prender no chão
	phys_shape.shape = rect2
	phys_shape.position = Vector2(0, -35) # Define os pés como o ponto (0,0)
	_virgula_boss.add_child(phys_shape)
	
	# Truque do Godot 4: Para que um script adicionado dinamicamente registe o _physics_process
	# corretamente, temos de remover o nó da árvore e voltar a adicioná-lo!
	var boss_pos = _virgula_boss.global_position
	remove_child(_virgula_boss)
	_virgula_boss.set_script(load("res://entities/boss_virgula.gd"))
	_virgula_boss.request_ready() # FORÇAR o _ready() a correr
	add_child(_virgula_boss)
	_virgula_boss.z_index = 2 # Repor z_index para garantir que a Vírgula fica por cima do artefacto Z
	
	# Manter exatamente o mesmo X, mas igualar o Y ao do player para o combate
	_virgula_boss.global_position = Vector2(boss_pos.x, _player.global_position.y)
	
	# Ajustar o sprite para não ficar "enterrado" ou abaixo do player na batalha
	if _virgula_sprite:
		_virgula_sprite.position.y = -15 # Sobe o sprite para os pés ficarem no (0,0)
	
	_virgula_boss.set_player_target(_player)
	_virgula_boss.set_physics_process(true)
	_virgula_boss.set_process(true)
	
	_virgula_boss.died.connect(_on_final_boss_defeated)
	
	_final_boss_active = true

func _increase_visual_effects() -> void:
	print("Increasing visual effects intensity")
	# Add screen vignette or other effects
	var vignette = ColorRect.new()
	vignette.set_anchors_preset(Control.PRESET_FULL_RECT)
	vignette.color = Color(0.1, 0, 0.1, 0.3)
	_dialogue_ui.add_child(vignette)

func _on_final_boss_defeated() -> void:
	print("Final boss defeated!")
	GameManager.in_boss_arena = false
	GameManager.hide_boss_bar()
	
	MusicManager.stop_all_music()
	
	# Diálogo Final Épico
	await _death_dialogue_sequence()
	
	await get_tree().create_timer(1.0).timeout
	
	_complete_boss_encounter()

var _in_death_dialogue: bool = false
func _death_dialogue_sequence() -> void:
	print("Starting epic death dialogue...")
	_in_death_dialogue = true
	# Garantir que o overlay está visível para o diálogo
	if not _dark_overlay:
		_create_dark_overlay()
	
	await _show_dialogue_box("Player", "Nunca imaginei que sequer existias...", 3.5)
	await get_tree().create_timer(0.5).timeout
	
	await _show_dialogue_box("Player", "Mas tudo podia ter sido diferente.", 3.5)
	await get_tree().create_timer(0.5).timeout
	
	await _show_dialogue_box("Player", "Tens algumas últimas palavras?", 4.0)
	await get_tree().create_timer(1.0).timeout
	
	await _show_dialogue_box("Vírgula", "Eu odeio-te...", 3.0)
	await get_tree().create_timer(0.5).timeout
	
	await _show_dialogue_box("Vírgula", "Eu não me arrependo de nada.", 3.5)
	await get_tree().create_timer(0.5).timeout
	
	await _show_dialogue_box("Vírgula", "Eu odiava esses analfabetos que sempre se esqueceram de me usar!", 5.0)
	await get_tree().create_timer(2.0).timeout

func _complete_boss_encounter() -> void:
	print("Encounter complete. Staying in cave.")
	
	# Remover overlay e UI de diálogo
	if _dark_overlay:
		_dark_overlay.queue_free()
		_dark_overlay = null
		
	if _dialogue_ui:
		_dialogue_ui.queue_free()
		_dialogue_ui = null
	
	# Reativar jogador
	_player.set_physics_process(true)
	_in_cinematic = false
	GameManager.set_game_state(GameManager.GameState.EXPLORATION)
	
	# Mensagem de vitória e checkpoint
	GameManager.message_requested.emit("VITÓRIA! PONTO DE CONTROLO ATIVADO.", 5.0)
	
	GameManager.boss_virgula_defeated = true
	GameManager.set_checkpoint("res://scenes/Boss_Arena_Final_Fake.tscn", "SavePoint")
	
	_spawn_save_point()
	
	# Ativar o artefacto do Z agora que a Vírgula morreu
	_artifact_enabled = true
	if _z_artifact_node == null or not is_instance_valid(_z_artifact_node):
		print("Z artifact not found. Spawning it now at default position.")
		_spawn_z_artifact(Vector2(0, 250))
	
	if _z_artifact_node:
		print("Artefact Z enabled for pickup")
		_z_artifact_node.visible = true # Ensure it's seen
	
	# Se existir um sistema de save, usamos
	if GameManager.has_method("save_game"):
		GameManager.save_game()
	elif GameManager.has_method("save_checkpoint"):
		GameManager.save_checkpoint()

func _exit_tree() -> void:
	GameManager.in_boss_arena = false
	GameManager.hide_boss_bar()
	if _in_cinematic:
		_player.set_physics_process(true)

func _spawn_save_point() -> void:
	_spawn_save_point_at_pos(Vector2(250, 250))

func _spawn_save_point_at_pos(pos: Vector2) -> void:
	print("Spawning save point at ", pos)
	var root := Node2D.new()
	root.name = "SavePoint"
	root.global_position = pos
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
	pen.scale = Vector2(0.08, 0.08)
	root.add_child(pen)

	# Brilho pulsante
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

	# Área de interação maior
	var interaction_area := Area2D.new()
	interaction_area.name = "Area2D_Large"
	interaction_area.collision_layer = 0
	interaction_area.collision_mask = 2  # Detect player
	root.add_child(interaction_area)
	var interaction_shape := CollisionShape2D.new()
	var interaction_rect := RectangleShape2D.new()
	interaction_rect.size = Vector2(100, 100)
	interaction_shape.shape = interaction_rect
	interaction_area.add_child(interaction_shape)

# ── Sistema de Artefacto e Altar ─────────────────────────────────────────────

func _spawn_z_artifact(pos: Vector2) -> void:
	print("Spawning Artefact Z at ", pos)
	_z_artifact_node = Node2D.new()
	_z_artifact_node.name = "ArtefactZ"
	_z_artifact_node.global_position = pos
	_z_artifact_node.z_index = 0 # Usar z_index 0 para garantir que renderiza por cima do chão/cenário!
	add_child(_z_artifact_node)
	
	# Visual do Artefacto (Sprite para ser trocado depois)
	var sprite = Sprite2D.new()
	sprite.name = "Sprite2D"
	
	if ARTIFACT_SPRITE_PATH != "":
		sprite.texture = load(ARTIFACT_SPRITE_PATH)
	
	# Por agora, usamos um Polygon2D como filho do sprite para visualização
	# Se tiveres textura, podes remover ou comentar estas linhas do Polygon2D
	var visual = Polygon2D.new()
	if ARTIFACT_SPRITE_PATH == "":
		visual.polygon = PackedVector2Array([
			Vector2(0, -15), Vector2(10, 0), 
			Vector2(0, 15), Vector2(-10, 0)
		])
		visual.color = Color(0.6, 0.2, 0.9, 0.8)
	sprite.add_child(visual)
	_z_artifact_node.add_child(sprite)
	
	# Brilho
	# Fallback: Pulsing logic (efeito respiratório muito suave)
	var t := Timer.new()
	t.wait_time = 0.05
	t.autostart = true
	_z_artifact_node.add_child(t)
	t.timeout.connect(func():
		var pulse := 0.95 + 0.05 * sin(Time.get_ticks_msec() / 200.0)
		sprite.scale = ARTIFACT_SCALE * pulse
	)
	
	# Área de Interação
	var area = Area2D.new()
	area.collision_layer = 0
	area.collision_mask = 255 # Detectar todas as primeiras 8 layers para ter a certeza absoluta
	_z_artifact_node.add_child(area)
	
	var shape = CollisionShape2D.new()
	var circle = CircleShape2D.new()
	circle.radius = 15
	shape.shape = circle
	area.add_child(shape)
	
	area.body_entered.connect(func(body):
		if _artifact_enabled and body.is_in_group("player"):
			_on_artifact_picked()
	)

func _on_artifact_picked() -> void:
	print("Artefact Z picked! Starting ritual...")
	_artifact_enabled = false
	_z_artifact_node.queue_free()
	_z_artifact_node = null
	
	# Efeito de Fumo / Cinemática
	_play_ritual_cinematic()

func _play_ritual_cinematic() -> void:
	GameManager.set_game_state(GameManager.GameState.CUTSCENE)
	_player.set_physics_process(false)
	
	# Criar um CanvasLayer temporário para o efeito de fumo
	var ritual_layer = CanvasLayer.new()
	ritual_layer.layer = 110 # Acima de quase tudo
	add_child(ritual_layer)
	
	# Overlay de fumo (cinzento escuro)
	var smoke = ColorRect.new()
	smoke.set_anchors_preset(Control.PRESET_FULL_RECT)
	smoke.color = Color(0.2, 0.2, 0.2, 0.0)
	ritual_layer.add_child(smoke)
	
	var tween = create_tween()
	tween.tween_property(smoke, "color:a", 0.8, 1.5)
	await tween.finished
	
	# Desaparecer com a Vírgula quando o altar aparece (durante a cortina de fumo)
	if _virgula_boss and is_instance_valid(_virgula_boss):
		_virgula_boss.queue_free()
		_virgula_boss = null
		print("Vírgula removed during ritual smoke.")
	
	# Spawn Altar no meio (mais abaixo)
	_spawn_altar(Vector2(65, 270)) # Posição central da arena
	
	await get_tree().create_timer(1.0).timeout
	
	var tween_out = create_tween()
	tween_out.tween_property(smoke, "color:a", 0.0, 1.5)
	await tween_out.finished
	ritual_layer.queue_free()
	
	_player.set_physics_process(true)
	GameManager.set_game_state(GameManager.GameState.EXPLORATION)
	GameManager.message_requested.emit("O Altar do Sacrifício apareceu...", 4.0)

func _spawn_altar(pos: Vector2) -> void:
	_altar_node = Node2D.new()
	_altar_node.name = "SacrificeAltar"
	_altar_node.global_position = pos
	add_child(_altar_node)
	
	# Visual do Altar (Substituído o retângulo cinzento por Sprite2D)
	var sprite = Sprite2D.new()
	sprite.name = "Sprite2D"
	if ALTAR_SPRITE_PATH != "":
		var tex = load(ALTAR_SPRITE_PATH)
		if tex:
			sprite.texture = tex
			sprite.scale = ALTAR_SCALE
			# Se o pivot estiver no centro, vamos puxar o sprite ligeiramente para cima
			# para os "pés" do altar assentarem no chão (y = 0 relativo ao node pai)
			sprite.position.y = -tex.get_size().y * ALTAR_SCALE.y * 0.5
			print("Altar sprite loaded successfully.")
	else:
		# Fallback para Polygon2D se não houver sprite
		var base = Polygon2D.new()
		base.polygon = PackedVector2Array([
			Vector2(-30, 0), Vector2(30, 0), 
			Vector2(20, -40), Vector2(-20, -40)
		])
		base.color = Color(0.3, 0.3, 0.35)
		sprite.add_child(base)
	
	_altar_node.add_child(sprite)
	
	# Lógica de proximidade e Input para Sacrifício baseada em distância (100% robusta, sem depender de física ou collision layers)
	var in_range = false
	var t = Timer.new()
	t.wait_time = 0.05 # 20 verificações por segundo para resposta instantânea
	t.autostart = true
	_altar_node.add_child(t)
	t.timeout.connect(func():
		if _altar_node == null or _player == null:
			return
		
		# Detetar se o jogador tenta fugir pela direita
		if _player.global_position.x >= 370.0 and not _escape_triggered:
			_trigger_escape_ending()
			return
		
		# Calcular a distância 2D real entre o Altar e o Jogador
		var dist = _altar_node.global_position.distance_to(_player.global_position)
		var near = dist <= 80.0 # 80 pixels de raio de proximidade (igual ao save point)
		
		# Controlar exibição do prompt visual [E]
		if near and not in_range:
			in_range = true
			_show_altar_prompt()
		elif not near and in_range:
			in_range = false
			_hide_altar_prompt()
		
		# Detetar input da tecla "E"
		if in_range and Input.is_action_just_pressed("interagir"):
			if GameManager.current_game_state != GameManager.GameState.CUTSCENE:
				_show_sacrifice_choice_dialogue()
	)

func _show_altar_prompt() -> void:
	if _altar_prompt_ui != null:
		return
	
	# Criar UI para o prompt do altar
	_altar_prompt_ui = Control.new()
	# Centrar o prompt e colocá-lo um pouco acima do Altar
	_altar_prompt_ui.set_anchors_preset(Control.PRESET_CENTER)
	# Posicionado no centro horizontal (x=65) e um pouco acima do altar (y=270 - 160)
	_altar_prompt_ui.position = Vector2(65 - 120, 270 - 160)
	_altar_prompt_ui.custom_minimum_size = Vector2(240, 40)
	
	# Painel de fundo com design premium a condizer com o altar
	var panel := Panel.new()
	panel.set_anchors_preset(Control.PRESET_FULL_RECT)
	
	var style := StyleBoxFlat.new()
	style.bg_color = Color(0.1, 0.05, 0.05, 0.9) # Vermelho/Cinza escuro
	style.border_color = Color(0.8, 0.2, 0.2) # Borda vermelha dramática
	style.set_border_width_all(2)
	style.set_corner_radius_all(6)
	panel.add_theme_stylebox_override("panel", style)
	
	_altar_prompt_ui.add_child(panel)
	
	# Texto "[E] Interagir"
	var label := Label.new()
	label.text = "Pressiona [E] para interagir"
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	label.add_theme_color_override("font_color", Color.WHITE)
	label.add_theme_font_size_override("font_size", 14)
	label.set_anchors_preset(Control.PRESET_FULL_RECT)
	_altar_prompt_ui.add_child(label)
	
	# Adicionar à cena atual
	get_tree().current_scene.add_child(_altar_prompt_ui)

func _hide_altar_prompt() -> void:
	if _altar_prompt_ui != null and is_instance_valid(_altar_prompt_ui):
		_altar_prompt_ui.queue_free()
		_altar_prompt_ui = null

func _show_sacrifice_choice_dialogue() -> void:
	print("Showing sacrifice choice dialogue...")
	GameManager.set_game_state(GameManager.GameState.CUTSCENE)
	_player.set_physics_process(false)
	
	# Criar CanvasLayer para a escolha
	var choice_layer = CanvasLayer.new()
	choice_layer.layer = 120 # Acima de tudo
	add_child(choice_layer)
	
	# Escurecer o fundo ligeiramente
	var bg = ColorRect.new()
	bg.set_anchors_preset(Control.PRESET_FULL_RECT)
	bg.color = Color(0, 0, 0, 0.5)
	choice_layer.add_child(bg)
	
	# Painel de Escolha Centralizado
	var panel = Panel.new()
	panel.set_anchors_preset(Control.PRESET_CENTER)
	panel.size = Vector2(350, 180)
	panel.position = -panel.size / 2
	choice_layer.add_child(panel)
	
	# Estilo premium (Estilo de caixa cinzenta escura com borda vermelha)
	var style = StyleBoxFlat.new()
	style.bg_color = Color(0.08, 0.08, 0.1, 0.95)
	style.border_color = Color(0.8, 0.2, 0.2)
	style.set_border_width_all(3)
	style.set_corner_radius_all(10)
	panel.add_theme_stylebox_override("panel", style)
	
	# Pergunta
	var label = Label.new()
	label.text = "Realizar sacrifício?"
	label.horizontal_alignment = HorizontalAlignment.HORIZONTAL_ALIGNMENT_CENTER
	label.position = Vector2(0, 30)
	label.size = Vector2(350, 40)
	label.add_theme_font_size_override("font_size", 22)
	label.add_theme_color_override("font_color", Color(0.9, 0.9, 0.95))
	panel.add_child(label)
	
	# HBox para botões
	var hbox = HBoxContainer.new()
	hbox.position = Vector2(25, 90)
	hbox.size = Vector2(300, 50)
	hbox.add_theme_constant_override("separation", 30)
	panel.add_child(hbox)
	
	var btn_sim = Button.new()
	btn_sim.text = "Sim"
	btn_sim.custom_minimum_size = Vector2(135, 45)
	hbox.add_child(btn_sim)
	
	var btn_nao = Button.new()
	btn_nao.text = "Não"
	btn_nao.custom_minimum_size = Vector2(135, 45)
	hbox.add_child(btn_nao)
	
	# Estilizar botão "Sim" (Vermelho)
	var style_sim = StyleBoxFlat.new()
	style_sim.bg_color = Color(0.6, 0.1, 0.1, 0.8)
	style_sim.set_corner_radius_all(5)
	btn_sim.add_theme_stylebox_override("normal", style_sim)
	
	var style_sim_hover = StyleBoxFlat.new()
	style_sim_hover.bg_color = Color(0.8, 0.15, 0.15, 1.0)
	style_sim_hover.set_corner_radius_all(5)
	btn_sim.add_theme_stylebox_override("hover", style_sim_hover)
	
	# Estilizar botão "Não" (Cinza)
	var style_nao = StyleBoxFlat.new()
	style_nao.bg_color = Color(0.2, 0.2, 0.25, 0.8)
	style_nao.set_corner_radius_all(5)
	btn_nao.add_theme_stylebox_override("normal", style_nao)
	
	var style_nao_hover = StyleBoxFlat.new()
	style_nao_hover.bg_color = Color(0.3, 0.3, 0.35, 1.0)
	style_nao_hover.set_corner_radius_all(5)
	btn_nao.add_theme_stylebox_override("hover", style_nao_hover)
	
	# Conexões
	btn_nao.pressed.connect(func():
		choice_layer.queue_free()
		_player.set_physics_process(true)
		GameManager.set_game_state(GameManager.GameState.EXPLORATION)
	)
	
	btn_sim.pressed.connect(func():
		# Ocultar o painel de escolha imediatamente
		panel.queue_free()
		bg.queue_free()
		
		# Iniciar cinemática de sacrifício
		_start_sacrifice_cinematic(choice_layer)
	)

func _shake_camera(duration: float, intensity: float) -> void:
	var cam = get_viewport().get_camera_2d()
	if not cam:
		print("No active Camera2D found to shake.")
		return
		
	var original_offset = cam.offset
	var elapsed = 0.0
	var tick_time = 0.05
	
	var timer = Timer.new()
	timer.wait_time = tick_time
	timer.autostart = true
	add_child(timer)
	
	timer.timeout.connect(func():
		elapsed += tick_time
		if elapsed >= duration or not is_instance_valid(cam):
			if is_instance_valid(cam):
				cam.offset = original_offset
			timer.queue_free()
			return
		
		var rand_offset = Vector2(
			randf_range(-intensity, intensity),
			randf_range(-intensity, intensity)
		)
		var factor = 1.0 - (elapsed / duration)
		cam.offset = original_offset + rand_offset * factor
	)

func _start_sacrifice_cinematic(choice_layer: CanvasLayer) -> void:
	print("Starting sacrifice cinematic...")
	
	# Ocultar o prompt de interação do altar para sempre
	_hide_altar_prompt()
	
	# Ocultar o HUD do jogo apenas e exclusivamente para esta cinemática final do sacrifício
	var hud = get_node_or_null("/root/HUD_PAP")
	if hud:
		hud.force_hidden = true
	
	# Obter a câmara ativa do jogo para efeitos visuais dinâmicos
	var cam = get_viewport().get_camera_2d()
	var original_zoom = Vector2(1.0, 1.0)
	var original_offset = Vector2.ZERO
	if cam:
		original_zoom = cam.zoom
		original_offset = cam.offset
		# Zoom in suave e focado no altar (dá proximidade e drama)
		var zoom_tween = create_tween()
		zoom_tween.tween_property(cam, "zoom", original_zoom * 1.45, 3.0).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
	
	# Criar vinheta cinematográfica suave nas bordas para focar 100% da atenção no centro
	var vignette = Panel.new()
	vignette.set_anchors_preset(Control.PRESET_FULL_RECT)
	vignette.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var v_style = StyleBoxFlat.new()
	v_style.bg_color = Color(0, 0, 0, 0)
	v_style.draw_center = false
	v_style.shadow_color = Color(0, 0, 0, 0.0) # Começa transparente
	v_style.shadow_size = 190
	vignette.add_theme_stylebox_override("panel", v_style)
	choice_layer.add_child(vignette)
	
	var vignette_tween = create_tween()
	vignette_tween.tween_property(v_style, "shadow_color", Color(0, 0, 0, 0.88), 3.0).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
	
	# 1. Trocar o sprite do altar para altar_completo.png
	if _altar_node:
		var altar_sprite = _altar_node.get_node_or_null("Sprite2D") as Sprite2D
		if altar_sprite:
			var complete_tex = load(ALTAR_COMPLETE_SPRITE_PATH)
			if complete_tex:
				altar_sprite.texture = complete_tex
				altar_sprite.position.y = -complete_tex.get_size().y * ALTAR_SCALE.y * 0.5
				print("Altar complete sprite set successfully.")
			else:
				print("❌ ERRO: Ficheiro res://altar_completo.png não encontrado!")
	
	# 2. Transição atmosférica de áudio e vídeo
	if MusicManager.has_method("fade_out"):
		MusicManager.fade_out(3.0)
	else:
		MusicManager.stop_all_music()
		
	# Ecrã a escurecer lentamente com um tom vermelho ritualístico
	var fade_rect = ColorRect.new()
	fade_rect.set_anchors_preset(Control.PRESET_FULL_RECT)
	fade_rect.color = Color(0.15, 0.0, 0.0, 0.0) # Tom carmesim espiritual
	choice_layer.add_child(fade_rect)
	
	var fade_tween = create_tween()
	fade_tween.tween_property(fade_rect, "color", Color(0.0, 0.0, 0.0, 1.0), 3.0).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_IN_OUT)
	await fade_tween.finished
	
	# === BATIMENTOS CARDÍACOS NA ESCURIDÃO (IMPACTO EMOCIONAL AAA) ===
	# 1º Batimento cardíaco visual (suave)
	await get_tree().create_timer(0.5).timeout
	var heart1 = create_tween()
	heart1.tween_property(fade_rect, "color", Color(0.18, 0.0, 0.0, 1.0), 0.2).set_trans(Tween.TRANS_SINE)
	# Tocar o batimento cardíaco exatamente quando a tela atinge a cor vermelha
	heart1.tween_callback(func(): _play_sfx("heartbeat", 8.0))
	heart1.tween_property(fade_rect, "color", Color(0.0, 0.0, 0.0, 1.0), 0.3).set_trans(Tween.TRANS_SINE)
	await heart1.finished
	
	# 2º Batimento cardíaco visual (um pouco mais forte, batimento duplo final)
	await get_tree().create_timer(0.6).timeout
	var heart2 = create_tween()
	heart2.tween_property(fade_rect, "color", Color(0.28, 0.0, 0.0, 1.0), 0.15).set_trans(Tween.TRANS_SINE)
	# Primeiro pico de vermelho do batimento duplo
	heart2.tween_callback(func(): _play_sfx("heartbeat", 9.0))
	heart2.tween_property(fade_rect, "color", Color(0.08, 0.0, 0.0, 1.0), 0.15).set_trans(Tween.TRANS_SINE)
	heart2.tween_property(fade_rect, "color", Color(0.24, 0.0, 0.0, 1.0), 0.15).set_trans(Tween.TRANS_SINE)
	# Segundo pico de vermelho do batimento duplo
	heart2.tween_callback(func(): _play_sfx("heartbeat", 9.0))
	heart2.tween_property(fade_rect, "color", Color(0.0, 0.0, 0.0, 1.0), 0.35).set_trans(Tween.TRANS_SINE)
	await heart2.finished
	
	# Silêncio profundo após o último batimento antes da ascensão divina
	await get_tree().create_timer(0.8).timeout
	
	# 3. A tela reabre suavemente com um clarão mágico de desvanecimento
	# Parar e remover qualquer som de batimento cardíaco imediatamente ao abrir a tela
	for p in get_tree().get_nodes_in_group("heartbeat_sfx"):
		if p is AudioStreamPlayer:
			p.stop()
			p.queue_free()
			
	# Tocar o som de abdução/ascensão logo que a tela começa a abrir
	_play_sfx("ascension", 8.0)
	
	var open_tween = create_tween()
	open_tween.tween_property(fade_rect, "color:a", 0.0, 0.6).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
	await open_tween.finished
	
	# Relâmpago visual suave (flash branco) que banha o ecrã em luz divina
	var flash = ColorRect.new()
	flash.set_anchors_preset(Control.PRESET_FULL_RECT)
	flash.color = Color(1.0, 1.0, 1.0, 1.0)
	choice_layer.add_child(flash)
	
	var flash_tween = create_tween()
	flash_tween.tween_property(flash, "color:a", 0.0, 1.8).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	
	# === RITUAL DE ASCENSÃO POÉTICA DO PERSONAGEM (AAA CINEMATIC) ===
	var orig_pos = _player.global_position
	var orig_scale = _player.scale
	var orig_modulate = _player.modulate
	
	# --- 1. PILAR DE LUZ DIVINA (HEAVEN'S LIGHT BEAM) ---
	# Criar um feixe vertical de luz translúcido vindo dos céus sobre o jogador
	var beam = Polygon2D.new()
	beam.polygon = PackedVector2Array([
		Vector2(-25, -600), Vector2(25, -600),
		Vector2(25, 50), Vector2(-25, 50)
	])
	beam.color = Color(0.9, 0.96, 1.0, 0.0) # Começa invisível
	beam.global_position = orig_pos
	add_child(beam)
	
	var beam_tween = create_tween()
	# Fazer o pilar de luz aparecer e pulsar com energia mística
	beam_tween.tween_property(beam, "color:a", 0.45, 0.5).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
	beam_tween.tween_property(beam, "color:a", 0.35, 0.8).set_trans(Tween.TRANS_SINE)
	beam_tween.tween_property(beam, "color:a", 0.45, 0.6).set_trans(Tween.TRANS_SINE)
	beam_tween.tween_property(beam, "color:a", 0.0, 0.6).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN)
	beam_tween.tween_callback(beam.queue_free).set_delay(2.5)
	
	# --- 2. MULTIPLOS ANÉIS CONCÊNTRICOS DE EXPANSÃO DE SOLO ---
	# Anel 1 (Expansão rápida principal)
	var ring1 = Polygon2D.new()
	var ring_points = PackedVector2Array()
	for j in range(24):
		var angle = j * (PI * 2.0) / 24.0
		ring_points.append(Vector2(cos(angle) * 35.0, sin(angle) * 10.0))
	ring1.polygon = ring_points
	ring1.color = Color(0.8, 0.95, 1.0, 0.65)
	ring1.global_position = orig_pos + Vector2(0, 5)
	add_child(ring1)
	
	var ring1_tween = create_tween()
	ring1_tween.set_parallel(true)
	ring1_tween.tween_property(ring1, "scale", Vector2(2.8, 2.8), 2.2).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
	ring1_tween.tween_property(ring1, "color:a", 0.0, 2.2).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN)
	ring1_tween.tween_callback(ring1.queue_free).set_delay(2.2)
	
	# Anel 2 (Expansão secundária com atraso para efeito ondulatório)
	get_tree().create_timer(0.3).timeout
	var ring2 = Polygon2D.new()
	ring2.polygon = ring_points
	ring2.color = Color(0.7, 0.9, 1.0, 0.5)
	ring2.global_position = orig_pos + Vector2(0, 5)
	add_child(ring2)
	
	var ring2_tween = create_tween()
	ring2_tween.set_parallel(true)
	ring2_tween.tween_property(ring2, "scale", Vector2(2.1, 2.1), 1.9).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
	ring2_tween.tween_property(ring2, "color:a", 0.0, 1.9).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN)
	ring2_tween.tween_callback(ring2.queue_free).set_delay(1.9)
	
	# --- 3. TRANSFORMAÇÃO ESPIRITUAL E FLUTUAÇÃO DO PERSONAGEM ---
	var ascend_tween = create_tween()
	ascend_tween.set_parallel(true)
	# Efeito Ethereal Glow: Modula o tom do jogador com super-saturação para BRILHAR com luz divina (HDR Glow)!
	ascend_tween.tween_property(_player, "modulate", Color(2.5, 2.5, 4.0, 1.0), 1.0).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
	# Levita suavemente para cima (70 pixels)
	ascend_tween.tween_property(_player, "global_position:y", orig_pos.y - 70.0, 2.2).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
	# Encolhe o tamanho gradualmente simulando dissipação no pilar de luz
	ascend_tween.tween_property(_player, "scale", Vector2(0.0, 0.0), 2.2).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
	# Desvanece a opacidade a zero
	ascend_tween.tween_property(_player, "modulate:a", 0.0, 2.2).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
	
	# --- 4. MOVIMENTO DE CÂMARA CINEMÁTICO (PAN-UP SUAVE) ---
	# A câmara sobe suavemente acompanhando a alma a subir!
	if cam:
		var cam_pan = create_tween()
		cam_pan.tween_property(cam, "offset:y", -25.0, 2.2).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
	
	# --- 5. FAGULHAS DE ALMA E PARTÍCULAS EM CINTILAÇÃO (TWINKLE EFFECT) ---
	for i in range(30):
		var spark = Polygon2D.new()
		var sz = randf_range(1.5, 4.5)
		spark.polygon = PackedVector2Array([
			Vector2(0, -sz), Vector2(sz*0.7, -sz*0.7), Vector2(sz, 0), Vector2(sz*0.7, sz*0.7),
			Vector2(0, sz), Vector2(-sz*0.7, sz*0.7), Vector2(-sz, 0), Vector2(-sz*0.7, -sz*0.7)
		])
		var colors = [
			Color(0.85, 0.95, 1.0, 0.8),
			Color(1.0, 1.0, 1.0, 0.95),
			Color(0.7, 0.85, 1.0, 0.8),
			Color(0.9, 0.9, 1.0, 0.9)
		]
		spark.color = colors[randi() % colors.size()]
		# Espalhar em redor e na base do jogador
		spark.global_position = _player.global_position + Vector2(randf_range(-25, 25), randf_range(-40, 15))
		add_child(spark)
		
		# Animar partículas a flutuar com cintilação mística (twinkling)
		var dur = randf_range(1.5, 2.6)
		var spark_tween = create_tween()
		spark_tween.set_parallel(true)
		spark_tween.tween_property(spark, "global_position:y", spark.global_position.y - randf_range(80, 200), dur).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
		spark_tween.tween_property(spark, "global_position:x", spark.global_position.x + randf_range(-50, 50), dur).set_trans(Tween.TRANS_SINE)
		# Efeito cintilante: piscar a opacidade durante a subida
		spark_tween.tween_property(spark, "color:a", 0.2, dur * 0.4).set_trans(Tween.TRANS_SINE)
		spark_tween.tween_property(spark, "color:a", 0.95, dur * 0.4).set_delay(dur * 0.4).set_trans(Tween.TRANS_SINE)
		spark_tween.tween_property(spark, "color:a", 0.0, dur * 0.2).set_delay(dur * 0.8)
		
		spark_tween.tween_callback(spark.queue_free).set_delay(dur)
		
	# Esperar que o personagem complete a sua sublime ascensão espiritual
	await ascend_tween.finished
	
	# Repor o estado físico do personagem oculto para sessões futuras
	_player.visible = false
	_player.global_position = orig_pos
	_player.scale = orig_scale
	_player.modulate = orig_modulate
	
	# 4. Exibição da legenda cinematográfica "Eu sacrifico-me"
	var subtitle_label = Label.new()
	subtitle_label.text = "Eu sacrifico-me"
	subtitle_label.horizontal_alignment = HorizontalAlignment.HORIZONTAL_ALIGNMENT_CENTER
	subtitle_label.set_anchors_preset(Control.PRESET_CENTER_BOTTOM)
	subtitle_label.position = Vector2(-250, -80)
	subtitle_label.size = Vector2(500, 50)
	
	# Estilo premium para o texto (grande, com contorno preto/shadow)
	subtitle_label.add_theme_font_size_override("font_size", 28)
	subtitle_label.add_theme_color_override("font_color", Color.WHITE)
	subtitle_label.add_theme_color_override("font_shadow_color", Color.BLACK)
	subtitle_label.add_theme_constant_override("shadow_offset_x", 2)
	subtitle_label.add_theme_constant_override("shadow_offset_y", 2)
	subtitle_label.add_theme_constant_override("shadow_outline_size", 4)
	
	choice_layer.add_child(subtitle_label)
	
	# Impacto emocional da legenda
	await get_tree().create_timer(2.5).timeout
	
	# 5. A tela volta a ficar preta e a câmara faz zoom-out para o estado normal
	if cam:
		var zoom_out_tween = create_tween()
		zoom_out_tween.set_parallel(true)
		zoom_out_tween.tween_property(cam, "zoom", original_zoom, 1.5).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
		zoom_out_tween.tween_property(cam, "offset", original_offset, 1.5).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
		
	var close_tween = create_tween()
	close_tween.tween_property(fade_rect, "color:a", 1.0, 1.5).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	await close_tween.finished
	
	# 6. Começar o vídeo final
	GameManager.final_choice = "feliz"
	GameManager.set_game_state(GameManager.GameState.TRANSITION)
	
	# Transitar para a cena do vídeo a partir do ecrã já preto
	if ResourceLoader.exists("res://scenes/video_ending.tscn"):
		Transition.change_scene_from_black("res://scenes/video_ending.tscn")
	else:
		Transition.change_scene_from_black("res://scenes/Ending_Scene.tscn")

func _trigger_escape_ending() -> void:
	if _escape_triggered:
		return
	_escape_triggered = true
	print("Player chose to escape! Starting escape sequence...")
	
	# Desativar controlos do jogador
	GameManager.set_game_state(GameManager.GameState.CUTSCENE)
	_player.set_physics_process(false)
	
	# Ocultar prompt do altar se visível
	_hide_altar_prompt()
	
	# Ocultar o HUD do jogo
	var hud = get_node_or_null("/root/HUD_PAP")
	if hud:
		hud.force_hidden = true
	
	# Fade out da música e som ambiente
	if MusicManager.has_method("fade_out"):
		MusicManager.fade_out(2.0)
	else:
		MusicManager.stop_all_music()
	
	# Criar overlay para fade out suave
	var choice_layer = CanvasLayer.new()
	choice_layer.layer = 120
	add_child(choice_layer)
	
	var fade_rect = ColorRect.new()
	fade_rect.set_anchors_preset(Control.PRESET_FULL_RECT)
	fade_rect.color = Color(0.0, 0.0, 0.0, 0.0)
	choice_layer.add_child(fade_rect)
	
	# Suave fade para preto
	var fade_tween = create_tween()
	fade_tween.tween_property(fade_rect, "color", Color(0.0, 0.0, 0.0, 1.0), 2.0).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	await fade_tween.finished
	
	# Configurar estado para fuga/final alternativo
	GameManager.final_choice = "fuga"
	GameManager.set_game_state(GameManager.GameState.TRANSITION)
	
	# Transitar para a cena de vídeo a partir do ecrã já preto
	if ResourceLoader.exists("res://scenes/video_ending.tscn"):
		Transition.change_scene_from_black("res://scenes/video_ending.tscn")
	else:
		Transition.change_scene_from_black("res://scenes/Ending_Scene.tscn")


# Helper function to load sprite sequence from folder
func _load_sprite_sequence(folder_path: String, sprite_frames: SpriteFrames, anim_name: String, fps: float = 8.0) -> bool:
	var dir = DirAccess.open(folder_path)
	if not dir:
		print("Folder not found: ", folder_path)
		return false
	
	var files = []
	dir.list_dir_begin()
	var file_name = dir.get_next()
	while file_name != "":
		if not dir.current_is_dir() and (file_name.ends_with(".png") or file_name.ends_with(".jpg")):
			# Ignorar a imagem "Z.png" para que o último frame seja o "5.png" (a roupa no chão)
			if file_name.to_lower() != "z.png":
				files.append(file_name)
		file_name = dir.get_next()
	dir.list_dir_end()
	
	# Sort files alphabetically
	files.sort()
	
	if files.size() == 0:
		print("No sprite images found in: ", folder_path)
		return false
	
	# Add animation to sprite frames
	sprite_frames.add_animation(anim_name)
	sprite_frames.set_animation_speed(anim_name, fps)
	sprite_frames.set_animation_loop(anim_name, false)
	
	# Load each frame
	for file in files:
		var texture = load(folder_path + file)
		if texture:
			sprite_frames.add_frame(anim_name, texture)
			print("Loaded frame: ", file)
	
	print("Loaded ", files.size(), " frames for animation: ", anim_name)
	return files.size() > 0

func _play_sfx(sound_name: String, volume_db: float = 0.0) -> void:
	var extensions = [".mp3", ".ogg", ".wav", ".MP3", ".OGG", ".WAV"]
	var possible_paths = [
		"res://music/" + sound_name,
		"res://sounds/" + sound_name,
		"res://" + sound_name
	]
	var stream = null
	var path_used = ""
	
	for path in possible_paths:
		for ext in extensions:
			var full_path = path + ext
			if ResourceLoader.exists(full_path) or FileAccess.file_exists(full_path):
				stream = load(full_path)
				path_used = full_path
				break
		if stream:
			break
			
	if stream:
		var player = AudioStreamPlayer.new()
		player.stream = stream
		player.volume_db = volume_db
		add_child(player)
		if sound_name == "heartbeat":
			player.add_to_group("heartbeat_sfx")
		player.play()
		player.finished.connect(player.queue_free)
		print("Playing SFX: ", path_used)
	else:
		print("SFX file not found for name: ", sound_name)

func _process(delta: float) -> void:
	# Debug: Show distance to trigger and manual trigger
	if not _event_triggered and _trigger_area:
		var distance = _player.global_position.distance_to(_trigger_area.global_position)
		if distance < 200:
			print("DEBUG: Distance to trigger: ", distance, " | Player pos: ", _player.global_position, " | Trigger pos: ", _trigger_area.global_position)
		
		# Manual trigger fallback - if distance < 80, trigger event
		if distance < 80:
			print("DEBUG: Manual trigger activated! Distance < 80")
			_event_triggered = true
			_start_cinematic_sequence()
	
	# A IA e animações do Boss agora são controladas internamente no script boss_virgula.gd
