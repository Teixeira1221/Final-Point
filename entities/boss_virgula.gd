extends CharacterBody2D

enum State { IDLE, CHASE, ATTACK, BLINK, HURT, DEAD }

signal died

@export var max_hp: int = 500
@export var move_speed: float = 85.0
@export var damage_basic: int = 3
@export var damage_heavy: int = 7

var current_hp: int
var state: State = State.IDLE
var active: bool = false
var _player: Node2D
var _phase_2: bool = false

# Flags de diálogos (para não repetir)
var _dialogue_70_done: bool = false
var _dialogue_30_done: bool = false

# Legenda cinemática
var _sub_layer: CanvasLayer = null

var _state_timer: float = 0.0
var _hurt_timer: float = 0.0
var _attack_dealt: bool = false

var _facing: float = 1.0
var gravity: float = ProjectSettings.get_setting("physics/2d/default_gravity")

var hurtbox: Area2D
var attack_hit: Area2D
var sprite: AnimatedSprite2D

# Ghost Trail Effect Timer
var _ghost_timer: float = 0.0

func _ready() -> void:
	print("--- BOSS VIRGULA: INICIANDO IA ---")
	current_hp = max_hp
	
	collision_layer = 0
	collision_mask = 1 # Colidir com o chão
	
	# Procurar nós manualmente porque o script foi anexado dinamicamente
	hurtbox = get_node_or_null("Hurtbox")
	attack_hit = get_node_or_null("AttackHitbox")
	sprite = get_node_or_null("VirgulaSprite")
	
	if not sprite:
		print("❌ ERRO: VirgulaSprite não encontrado!")
	else:
		print("✅ VirgulaSprite encontrado!")
		if not sprite.sprite_frames:
			sprite.sprite_frames = SpriteFrames.new()
			print("✅ Criado novo SpriteFrames")
	
	if hurtbox:
		print("✅ Hurtbox encontrada!")
		hurtbox.add_to_group("boss_hurtbox")
		hurtbox.collision_layer = 4 # Layer que o player deteta para dar dano
		hurtbox.collision_mask = 0
		if not hurtbox.is_connected("area_entered", _on_hurtbox_area_entered):
			hurtbox.area_entered.connect(_on_hurtbox_area_entered)
	
	if attack_hit:
		print("✅ AttackHitbox encontrado!")
		attack_hit.monitoring = false
		if not attack_hit.is_connected("area_entered", _on_attack_hitbox_area_entered):
			attack_hit.area_entered.connect(_on_attack_hitbox_area_entered)
		
		# Aumentar tamanho da hitbox de ataque
		var attack_shape = CollisionShape2D.new()
		var attack_rect = RectangleShape2D.new()
		attack_rect.size = Vector2(100, 80)
		attack_shape.shape = attack_rect
		attack_hit.add_child(attack_shape)
	
	# Carregar as animações das pastas
	_load_animation("res://virgula WALK/", "walk", 10.0, true)
	_load_animation("res://virgula ATACK/", "attack_1", 12.0, false)
	_load_animation("res://virgula ATACK 2/", "attack_2", 8.0, false)
	_load_animation("res://virgula DEATH/", "death", 3.0, false)
	
	active = true
	state = State.CHASE
	print("✅ IA Ativada. Estado: CHASE")

func _load_animation(folder_path: String, anim_name: String, fps: float, loop: bool) -> void:
	var dir = DirAccess.open(folder_path)
	if not dir:
		print("❌ ERRO: Pasta não encontrada: ", folder_path)
		return
	if not sprite: return
	
	var files = []
	dir.list_dir_begin()
	var file_name = dir.get_next()
	while file_name != "":
		if not dir.current_is_dir() and (file_name.ends_with(".png") or file_name.ends_with(".jpg")):
			if not file_name.ends_with(".import"):
				files.append(file_name)
		file_name = dir.get_next()
	dir.list_dir_end()
	
	files.sort()
	if files.size() > 0:
		if sprite.sprite_frames.has_animation(anim_name):
			sprite.sprite_frames.remove_animation(anim_name)
		
		sprite.sprite_frames.add_animation(anim_name)
		sprite.sprite_frames.set_animation_speed(anim_name, fps)
		sprite.sprite_frames.set_animation_loop(anim_name, loop)
		
		for f in files:
			var tex = load(folder_path + f)
			if tex:
				sprite.sprite_frames.add_frame(anim_name, tex)
		print("✅ Carregada animação '", anim_name, "' com ", files.size(), " frames.")
	else:
		print("⚠️ Aviso: Nenhum frame encontrado em ", folder_path)

func set_player_target(p: Node2D) -> void:
	_player = p
	print("✅ Alvo definido: ", _player.name if _player else "null")
	
	# Salvaguarda: Se o _ready() do Godot falhou, forçamos a inicialização aqui
	if not active:
		print("⚠️ Aviso: _ready() não disparou automaticamente. Forçando inicialização...")
		_ready()

func _play_anim(anim_name: String) -> void:
	if sprite and sprite.sprite_frames.has_animation(anim_name):
		if sprite.animation != anim_name:
			sprite.play(anim_name)

func _physics_process(delta: float) -> void:
	if state == State.DEAD:
		return
		
	if not active or _player == null or not is_instance_valid(_player):
		velocity.x = 0
		if not is_on_floor():
			velocity.y += gravity * delta
		move_and_slide()
		return
	
	_update_facing()
	_state_timer -= delta
	
	if _hurt_timer > 0.0:
		_hurt_timer -= delta

	match state:
		State.CHASE:
			_play_anim("walk")
			_chase(delta)
			_create_ghost_trail(delta)
		State.ATTACK:
			_attack_tick(delta)
		State.BLINK:
			_blink_tick(delta)
		State.HURT:
			_play_anim("walk")
			velocity.x = move_toward(velocity.x, 0, 800 * delta)
			if not is_on_floor(): velocity.y += gravity * delta
			move_and_slide()
			if _hurt_timer <= 0.0:
				state = State.CHASE

func _chase(delta: float) -> void:
	var to_player: Vector2 = _player.global_position - global_position
	var dir: float = signf(to_player.x)
	
	# Movimento horizontal
	if absf(to_player.x) > 65.0:
		velocity.x = dir * move_speed
	else:
		velocity.x = 0.0
		
	# Gravidade
	if not is_on_floor():
		velocity.y += gravity * delta
	else:
		velocity.y = 0.0
		
	move_and_slide()
	
	if _state_timer > 0.0: return
	
	var dist := global_position.distance_to(_player.global_position)
	var pick := randf()
	
	# Verificar se deve entrar na Fase 2
	if not _phase_2 and float(current_hp) / float(max_hp) < 0.45:
		_enter_phase_2()
	
	var attack_1_chance = 0.45 if not _phase_2 else 0.60
	var attack_2_chance = 0.20 if not _phase_2 else 0.35
	var blink_chance = 0.05 if not _phase_2 else 0.15
	
	if dist < 75.0 and pick < attack_1_chance:
		_begin_attack("attack_1", 0.7 if not _phase_2 else 0.55, damage_basic)
	elif dist < 130.0 and pick < attack_2_chance:
		_begin_attack("attack_2", 1.4 if not _phase_2 else 1.1, damage_heavy)
	elif dist > 180.0 and pick < 0.35:
		velocity.x = dir * move_speed * 1.3
		_state_timer = 0.3
	elif pick < blink_chance:
		_begin_blink()
	elif dist < 110.0:
		_begin_attack("attack_1", 0.6, damage_basic)
	else:
		_state_timer = 0.65 if not _phase_2 else 0.40

func _begin_attack(anim_name: String, duration: float, _dmg: int) -> void:
	print("⚔️ Boss Atacando: ", anim_name)
	state = State.ATTACK
	_state_timer = duration
	_attack_dealt = false
	velocity.x = 0.0
	if attack_hit:
		attack_hit.monitoring = true
	_play_anim(anim_name)
	
	if anim_name == "attack_2":
		_screen_darken_effect()

func _attack_tick(delta: float) -> void:
	if not is_on_floor():
		velocity.y += gravity * delta
	velocity.x = move_toward(velocity.x, 0, 400 * delta)
	move_and_slide()

	if not _attack_dealt and attack_hit and _state_timer < duration_helper() * 0.55:
		_deal_damage_in_area(attack_hit, damage_basic if sprite.animation == "attack_1" else damage_heavy)
	
	if _state_timer <= 0.0:
		if attack_hit:
			attack_hit.monitoring = false
		
		# Chance de combo imediato na Fase 2 reduzida
		if _phase_2 and randf() < 0.15:
			state = State.CHASE
			_state_timer = 0.3
		else:
			state = State.CHASE
			_state_timer = 1.0 if not _phase_2 else 0.6

func duration_helper() -> float:
	if sprite.animation == "attack_1": return 0.6
	return 1.2

func _begin_blink() -> void:
	print("✨ Boss Blink!")
	state = State.BLINK
	_state_timer = 0.6
	velocity = Vector2.ZERO
	_create_dark_flash(global_position)
	if sprite: sprite.visible = false
	if hurtbox: hurtbox.monitoring = false

func _blink_tick(_delta: float) -> void:
	if _state_timer <= 0.3 and sprite and not sprite.visible:
		# Determinar a direção "atrás" do jogador com base para onde ele está a olhar
		var player_sprite = _player.get_node_or_null("Sprite2D")
		var behind_offset = 75.0
		if player_sprite:
			# Se flip_h for falso, olha para a direita, então atrás é para a esquerda (-1)
			# Se flip_h for verdadeiro, olha para a esquerda, então atrás é para a direita (1)
			behind_offset = 75.0 if player_sprite.flip_h else -75.0
			
		global_position = _player.global_position + Vector2(behind_offset, 0)
		sprite.visible = true
		if hurtbox: hurtbox.monitoring = true
		_create_dark_flash(global_position)
		
	if _state_timer <= 0.0:
		_begin_attack("attack_1" if randf() < 0.7 else "attack_2", 0.6, damage_basic)

func take_damage(amount: int) -> void:
	if state == State.DEAD or state == State.BLINK:
		return
	
	current_hp = maxi(current_hp - amount, 0)
	print("💥 Boss Levou Dano! HP: ", current_hp)
	GameManager.notify_boss_health(float(current_hp) / float(max_hp), "Vírgula")
	
	# --- Diálogos por limiar de vida ---
	var hp_ratio := float(current_hp) / float(max_hp)
	if not _dialogue_70_done and hp_ratio <= 0.70:
		_dialogue_70_done = true
		_show_virgula_dialogue(["SABES O QUE É SERES ESQUECIDO ATÉ PELA PRÓPRIA FAMÍLIA?"], 3.5)
	if not _dialogue_30_done and hp_ratio <= 0.30:
		_dialogue_30_done = true
		_show_virgula_dialogue([
			"POR ISSO EU NÃO ME SINTO CULPADO DE OS SACRIFICAR...",
			"PARA QUE EU POSSA ALCANÇAR O MEU SONHO DE SER USADO!"
		], 3.5)
	
	if current_hp <= 0:
		_die()
		return
		
	if sprite:
		sprite.modulate = Color(2, 2, 2) # Brilho de dano
		var tw = create_tween()
		tw.tween_property(sprite, "modulate", Color(0.8, 0.3, 0.9), 0.2)
	
	# Reaão defensiva: Blink ao levar dano
	var reaction_chance = 0.25 if not _phase_2 else 0.5
	if randf() < reaction_chance and state != State.ATTACK:
		_begin_blink()
	else:
		state = State.HURT
		_hurt_timer = 0.25
		velocity.x = -_facing * 150.0
		if attack_hit: attack_hit.monitoring = false

func _die() -> void:
	print("💀 Boss Morreu!")
	state = State.DEAD
	active = false
	MusicManager.stop_all_music()
	if attack_hit: attack_hit.monitoring = false
	if hurtbox: hurtbox.monitoring = false
	velocity = Vector2.ZERO
	if sprite: 
		sprite.modulate = Color.WHITE # Reset color on death
		_play_anim("death")
		# Diminuir o tamanho do sprite ao morrer como pedido
		var scale_tw = create_tween()
		scale_tw.tween_property(sprite, "scale", sprite.scale * 0.6, 4.0)
		await scale_tw.finished
	else:
		await get_tree().create_timer(1.0).timeout
		
	died.emit()

func _enter_phase_2() -> void:
	if _phase_2: return
	_phase_2 = true
	# Aumento de dano na Fase 2
	damage_basic = 15
	damage_heavy = 35
	
	print("🔥 FASE 2: Virgula está enfurecida! DANO AUMENTADO!")
	
	# Diálogo de Fase 2
	_show_virgula_dialogue([
		"SE HÁ ALGO QUE EU PODERIA FAZER PELOS QUE FORAM ESQUECIDOS...",
		"ESSA COISA É VENCER!"
	], 3.0)
	
	# Efeito visual de fúria
	if sprite:
		var tw = create_tween()
		tw.tween_property(sprite, "modulate", Color(1.2, 0.2, 0.4), 0.5)
		
	# Screen shake dramático
	var camera = get_viewport().get_camera_2d()
	if camera:
		var tw = create_tween()
		tw.set_loops(20) # Tremer durante cerca de 2 segundos
		tw.tween_property(camera, "offset", Vector2(randf_range(-15,15), randf_range(-15,15)), 0.05)
		tw.chain().tween_property(camera, "offset", Vector2.ZERO, 0.2)
	
	_start_crumbling_effect()

## Mostra legendas cinemáticas da Vírgula em sequência.
## lines: lista de frases. duration: segundos por frase.
func _show_virgula_dialogue(lines: Array, duration: float) -> void:
	# Matar legenda anterior se ainda estiver visível
	if _sub_layer and is_instance_valid(_sub_layer):
		_sub_layer.queue_free()
		_sub_layer = null
	
	_sub_layer = CanvasLayer.new()
	_sub_layer.layer = 15
	get_parent().add_child(_sub_layer)
	
	# Fundo semi-transparente para melhor leitura
	var bg = ColorRect.new()
	bg.color = Color(0.0, 0.0, 0.0, 0.55)
	bg.set_anchors_preset(Control.PRESET_BOTTOM_WIDE)
	bg.offset_top = -70.0
	bg.offset_bottom = 0.0
	_sub_layer.add_child(bg)
	
	var lbl = Label.new()
	lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	lbl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	lbl.set_anchors_preset(Control.PRESET_BOTTOM_WIDE)
	lbl.offset_left = 40.0
	lbl.offset_right = -40.0
	lbl.offset_top = -65.0
	lbl.offset_bottom = -8.0
	lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	
	# Estilo: roxo brilhante (a cor da Vírgula) com contorno preto
	lbl.add_theme_color_override("font_color", Color(0.85, 0.25, 1.0))
	lbl.add_theme_font_size_override("font_size", 17)
	lbl.add_theme_color_override("font_outline_color", Color(0.0, 0.0, 0.0, 1.0))
	lbl.add_theme_constant_override("outline_size", 5)
	lbl.add_theme_color_override("font_shadow_color", Color(0.0, 0.0, 0.0, 0.7))
	lbl.add_theme_constant_override("shadow_offset_x", 2)
	lbl.add_theme_constant_override("shadow_offset_y", 2)
	_sub_layer.add_child(lbl)
	
	# Mostrar cada frase em sequência
	_sequence_virgula_lines(lines, duration, lbl)

func _sequence_virgula_lines(lines: Array, duration: float, lbl: Label) -> void:
	for line in lines:
		if not is_instance_valid(lbl):
			break
		lbl.text = "Vírgula: " + line
		lbl.modulate.a = 0.0
		
		# Fade in
		var tw_in = create_tween()
		tw_in.tween_property(lbl, "modulate:a", 1.0, 0.3)
		await tw_in.finished
		
		# Manter visível
		await get_tree().create_timer(duration).timeout
		
		if not is_instance_valid(lbl):
			break
		
		# Fade out
		var tw_out = create_tween()
		tw_out.tween_property(lbl, "modulate:a", 0.0, 0.3)
		await tw_out.finished
		
		# Pausa curta entre frases
		await get_tree().create_timer(0.2).timeout
	
	# Limpar após todas as frases
	if _sub_layer and is_instance_valid(_sub_layer):
		_sub_layer.queue_free()
		_sub_layer = null

func _start_crumbling_effect() -> void:
	# Criar emissor de partículas para a arena a despedaçar-se
	var particles = CPUParticles2D.new()
	particles.name = "CrumblingParticles"
	
	# Configurar partículas (pedaços de teto a cair)
	particles.amount = 40
	particles.lifetime = 2.0
	particles.explosiveness = 0.1
	particles.emission_shape = CPUParticles2D.EMISSION_SHAPE_RECTANGLE
	particles.emission_rect_extents = Vector2(800, 1) # Cobrir largura do ecrã
	
	particles.direction = Vector2(0, 1) # Cair para baixo
	particles.spread = 20.0
	particles.gravity = Vector2(0, 500)
	particles.initial_velocity_min = 100.0
	particles.initial_velocity_max = 300.0
	
	particles.scale_amount_min = 4.0
	particles.scale_amount_max = 12.0
	
	# Cor castanha escura
	particles.color = Color(0.25, 0.15, 0.1, 1.0)
	
	# Adicionar à cena, mas acima do boss
	get_parent().add_child(particles)
	
	# Posicionar no topo da visão da câmara
	var camera = get_viewport().get_camera_2d()
	if camera:
		particles.global_position = camera.get_screen_center_position() + Vector2(0, -400)
	else:
		particles.global_position = global_position + Vector2(0, -600)
	
	# As partículas continuam a cair durante o resto da luta

func _update_facing() -> void:
	if _player == null or sprite == null: return
	var dx := _player.global_position.x - global_position.x
	if absf(dx) > 5.0:
		_facing = signf(dx)
		sprite.flip_h = _facing < 0
	if attack_hit:
		attack_hit.position.x = 40.0 * _facing

func _on_attack_hitbox_area_entered(area: Area2D) -> void:
	if not active or _attack_dealt: return
	
	if area.is_in_group("player_hurtbox"):
		var p = area.get_parent()
		if p and p.has_method("take_damage"):
			var dmg = damage_basic if sprite.animation == "attack_1" else damage_heavy
			print("⚔️ Boss atingiu o player! Dano: ", dmg)
			p.take_damage(dmg)
			_attack_dealt = true # Apenas um hit por animação de ataque

func _deal_damage_in_area(hit: Area2D, amount: int) -> void:
	if not hit or _attack_dealt:
		return
	for a in hit.get_overlapping_areas():
		if a.is_in_group("player_hurtbox"):
			var p = a.get_parent()
			if p and p.has_method("take_damage"):
				p.take_damage(amount)
				_attack_dealt = true
				return
	if _player and is_instance_valid(_player) and global_position.distance_to(_player.global_position) <= 75.0:
		if _player.has_method("take_damage"):
			_player.take_damage(amount)
			_attack_dealt = true

func _create_ghost_trail(delta: float) -> void:
	_ghost_timer += delta
	if _ghost_timer > 0.12 and abs(velocity.x) > 20 and sprite:
		_ghost_timer = 0.0
		var ghost = Sprite2D.new()
		if sprite.sprite_frames.has_animation(sprite.animation):
			ghost.texture = sprite.sprite_frames.get_frame_texture(sprite.animation, sprite.frame)
		ghost.global_position = global_position
		ghost.scale = sprite.scale
		ghost.flip_h = sprite.flip_h
		ghost.modulate = Color(0.5, 0.1, 0.8, 0.4)
		get_parent().add_child(ghost)
		var tw = create_tween()
		tw.tween_property(ghost, "modulate:a", 0.0, 0.35)
		tw.tween_callback(ghost.queue_free)

func _screen_darken_effect() -> void:
	var dark = ColorRect.new()
	dark.set_anchors_preset(Control.PRESET_FULL_RECT)
	dark.color = Color(0, 0, 0, 0.4)
	get_tree().root.add_child(dark)
	var tw = create_tween()
	tw.tween_property(dark, "color:a", 0.0, 1.0)
	tw.tween_callback(dark.queue_free)

func _create_slash_effect() -> void:
	var slash = ColorRect.new()
	slash.color = Color(0.9, 0, 0.1, 1.0)
	slash.size = Vector2(1000, 12)
	slash.pivot_offset = Vector2(500, 6)
	slash.rotation = randf_range(-0.5, 0.5)
	slash.global_position = global_position - Vector2(500, 6)
	get_tree().root.add_child(slash)
	var tw = create_tween()
	tw.tween_property(slash, "scale:y", 0.0, 0.25)
	tw.tween_callback(slash.queue_free)

func _create_dark_flash(pos: Vector2) -> void:
	var flash = Polygon2D.new()
	flash.polygon = PackedVector2Array([Vector2(-30, 0), Vector2(0, -50), Vector2(30, 0), Vector2(0, 50)])
	flash.color = Color(0.1, 0.0, 0.2, 0.8)
	flash.global_position = pos
	get_parent().add_child(flash)
	var tw = create_tween()
	tw.set_parallel(true)
	tw.tween_property(flash, "scale", Vector2(2.5, 2.5), 0.3)
	tw.tween_property(flash, "modulate:a", 0.0, 0.3)
	tw.chain().tween_callback(flash.queue_free)

func _on_hurtbox_area_entered(area: Area2D) -> void:
	if area and area.is_in_group("player_attack"):
		take_damage(10)
