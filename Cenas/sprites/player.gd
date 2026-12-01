extends CharacterBody2D

@export var speed: float = 150.0
@export var jump_velocity: float = 450.0
@export var dodge_speed: float = 380.0
@export var dodge_duration: float = 0.28
@export var max_health: float = 100.0
@export var max_stamina: float = 100.0
@export var dodge_stamina_cost: float = 28.0
@export var stamina_regen: float = 22.0

@onready var animation: AnimationPlayer = $AnimationPlayer
@onready var sprite: Sprite2D = $Sprite2D
var attack_hitbox: Area2D
var hurtbox: Area2D
var dodge_fx: Polygon2D
var _attack_audio_player: AudioStreamPlayer
var _jump_audio_player: AudioStreamPlayer
var _dash_audio_player: AudioStreamPlayer

var gravity: float = ProjectSettings.get_setting("physics/2d/default_gravity")
var direction: float
var attacking: bool = false
var dodging: bool = false
var _dodge_timer: float = 0.0
var _dodge_dir: float = 1.0
var _iframes: float = 0.0
var _strike_dealt: bool = false
var _can_air_dodge: bool = true

var health: float
var stamina: float
var _default_sprite_scale: Vector2 = Vector2.ONE
var _base_max_health: float = 100.0
var _dash_message_shown: bool = false

const SWORD_SPRITE_SCALE := Vector2(0.335, 0.360)

func _using_sword_anims() -> bool:
	return GameManager.has_sword_equipped()


func _attack_animation_name() -> StringName:
	if _using_sword_anims():
		return &"ataque espada"
	return &"ataque"
	
func _jump_animation_name() -> StringName:
	if _using_sword_anims():
		return &"salto espada"
	return &"salto"


func _run_animation_name() -> StringName:
	if _using_sword_anims():
		return &"correr espada"
	return &"andar"


func _idle_animation_name() -> StringName:
	if _using_sword_anims():
		return &"arma parado"
	return &"pisca"


func _ready() -> void:
	add_to_group("player")
	z_index = 10 # Garante que o jogador desenha sempre à frente do mapa e dos checkpoints
	_base_max_health = max_health
	apply_stat_bonus()
	health = max_health
	stamina = max_stamina
	attack_hitbox = get_node_or_null("AttackHitbox") as Area2D
	hurtbox = get_node_or_null("Hurtbox") as Area2D
	dodge_fx = get_node_or_null("DodgeFX") as Polygon2D
	
	# Setup audio player dinâmico para som de ataque
	_attack_audio_player = AudioStreamPlayer.new()
	_attack_audio_player.name = "AttackAudioPlayer"
	var sound = load("res://espada sound.MP3")
	if sound:
		_attack_audio_player.stream = sound
		print("Player: Attack sound loaded successfully!")
	else:
		print("Player: ERROR - Could not load attack sound 'res://espada sound.MP3'")
	add_child(_attack_audio_player)
	
	# Setup audio player dinâmico para som de salto
	_jump_audio_player = AudioStreamPlayer.new()
	_jump_audio_player.name = "JumpAudioPlayer"
	var jump_sound = load("res://pulo.mp3")
	if jump_sound:
		_jump_audio_player.stream = jump_sound
		print("Player: Jump sound loaded successfully!")
	else:
		print("Player: WARNING - Could not load jump sound 'res://pulo.mp3'")
	add_child(_jump_audio_player)
	
	# Setup audio player dinâmico para som de dash
	_dash_audio_player = AudioStreamPlayer.new()
	_dash_audio_player.name = "DashAudioPlayer"
	var dash_sound = load("res://dash.MP3")
	if dash_sound:
		_dash_audio_player.stream = dash_sound
		print("Player: Dash sound loaded successfully!")
	else:
		print("Player: WARNING - Could not load dash sound 'res://dash.MP3'")
	add_child(_dash_audio_player)
	
	# Mostrar mensagem simples de boas-vindas
	_show_welcome_message()
	
	print("Player: AttackHitbox found: ", attack_hitbox.name if attack_hitbox else "NULL")
	print("Player: Hurtbox found: ", hurtbox.name if hurtbox else "NULL")
	
	if attack_hitbox:
		attack_hitbox.monitoring = false
		attack_hitbox.area_entered.connect(_on_attack_hitbox_area_entered)
		# Setup collision layers to detect Boss T hurtbox
		attack_hitbox.collision_layer = 16  # Player attack layer
		attack_hitbox.collision_mask = 4   # Detect boss hurtbox layer (layer 4)
		# Add to player_attack group for Boss A detection
		attack_hitbox.add_to_group("player_attack")
		print("Player: AttackHitbox connected to signal")
		print("Player: AttackHitbox collision - layer:", attack_hitbox.collision_layer, "mask:", attack_hitbox.collision_mask)
		print("Player: AttackHitbox added to player_attack group")
	else:
		print("Player: ERROR - No AttackHitbox found!")
	if hurtbox:
		hurtbox.add_to_group("player_hurtbox")
		hurtbox.collision_layer = 2 # Garante que o boss consegue detetar o player
		hurtbox.collision_mask = 0
		print("Player: Hurtbox configured on layer 2")
	if dodge_fx:
		dodge_fx.visible = false
	_default_sprite_scale = sprite.scale
	_push_hud_stats()


func _process(delta: float) -> void:
	animate()
	fliph()
	if _iframes > 0.0:
		_iframes -= delta
		sprite.modulate.a = 0.45 + 0.55 * sin(Time.get_ticks_msec() / 40.0)
	else:
		sprite.modulate.a = 1.0


func _physics_process(delta: float) -> void:
	if GameManager.current_game_state == GameManager.GameState.CUTSCENE or GameManager.current_game_state == GameManager.GameState.TRANSITION:
		velocity = Vector2.ZERO
		move_and_slide()
		return

	if is_on_floor():
		_can_air_dodge = true
		
	if stamina < max_stamina:
		stamina = minf(stamina + stamina_regen * delta, max_stamina)
		_push_hud_stats()

	if dodging:
		_dodge_timer -= delta
		# Menos gravidade durante o dash para permitir dash horizontal no ar
		velocity.y = move_toward(velocity.y, 0, gravity * delta * 2.0)
		velocity.x = _dodge_dir * dodge_speed
		move_and_slide()
		if _dodge_timer <= 0.0:
			dodging = false
			if dodge_fx:
				dodge_fx.visible = false
		return

	gravidade(delta)
	mover()


func _input(_event: InputEvent) -> void:
	if GameManager.current_game_state == GameManager.GameState.CUTSCENE or GameManager.current_game_state == GameManager.GameState.TRANSITION:
		direction = 0.0
		return

	if Input.is_action_just_pressed("jump") and is_on_floor() and not attacking and not dodging:
		jump()

	if Input.is_action_just_pressed("attack") and not attacking and not dodging:
		attack()

	if Input.is_action_just_pressed("dodge") and not attacking and not dodging:
		if is_on_floor() or _can_air_dodge:
			_try_dodge()

	direction = Input.get_axis("esquerda", "direita")


func _try_dodge() -> void:
	if stamina < dodge_stamina_cost:
		return
		
	if not is_on_floor():
		_can_air_dodge = false
		velocity.y = 0 # Dash aéreo limpa a velocidade vertical para ser mais preciso
		
	stamina -= dodge_stamina_cost
	_push_hud_stats()
	dodging = true
	_dodge_timer = dodge_duration
	_dodge_dir = direction if absf(direction) > 0.1 else (1.0 if not sprite.flip_h else -1.0)
	_iframes = dodge_duration + 0.08
	if dodge_fx:
		dodge_fx.visible = true
	# Tocar som de dash
	if _dash_audio_player and _dash_audio_player.stream:
		_dash_audio_player.play()


func mover() -> void:
	if attacking:
		velocity.x = 0
	else:
		velocity.x = direction * speed
	move_and_slide()


func gravidade(delta: float) -> void:
	if not is_on_floor():
		velocity.y += gravity * delta


func jump() -> void:
	velocity.y = -jump_velocity
	# Tocar som de salto
	if _jump_audio_player and _jump_audio_player.stream:
		_jump_audio_player.play()


func attack() -> void:
	print("Player: Attack called - AttackHitbox: ", attack_hitbox.name if attack_hitbox else "NULL")
	attacking = true
	_strike_dealt = false
	velocity.x = 0
	animation.stop()
	animation.play(_attack_animation_name())
	
	# Som de espada só depois de equipar a arma
	if _using_sword_anims() and _attack_audio_player and _attack_audio_player.stream:
		_attack_audio_player.play()
		
	if attack_hitbox:
		attack_hitbox.monitoring = true
		print("Player: AttackHitbox monitoring enabled")
	else:
		print("Player: ERROR - Cannot attack, no AttackHitbox!")


func fliph() -> void:
	if velocity.x > 0:
		sprite.flip_h = false
	if velocity.x < 0:
		sprite.flip_h = true
	if attack_hitbox:
		attack_hitbox.position.x = 16.0 if not sprite.flip_h else -16.0


func animate() -> void:
	if _using_sword_anims():
		sprite.scale = SWORD_SPRITE_SCALE
	else:
		sprite.scale = _default_sprite_scale
	
	if dodging:
		return
	if attacking:
		var attack_anim := _attack_animation_name()
		if animation.current_animation != attack_anim:
			animation.play(attack_anim)
		return

	if velocity.y != 0 and not is_on_floor():
		animation.play(_jump_animation_name())
		return

	if velocity.x != 0:
		animation.play(_run_animation_name())
		return

	animation.play(_idle_animation_name())


func take_damage(amount: int) -> void:
	if _iframes > 0.0 or dodging:
		return
	health = maxf(health - float(amount), 0.0)
	_iframes = 0.85
	_push_hud_stats()
	if health <= 0.0:
		_die()


func apply_stat_bonus() -> void:
	var bonus_hp := float(GameManager.stat_vida * 10)
	max_health = _base_max_health + bonus_hp
	health = minf(health, max_health) if health > 0 else max_health
	_push_hud_stats()


func reset_stats_for_spawn() -> void:
	health = max_health
	stamina = max_stamina
	set_physics_process(true)
	set_process(true)
	modulate = Color.WHITE
	_push_hud_stats()


func heal_percent(ratio: float) -> void:
	health = mini(health + max_health * ratio, max_health)
	_push_hud_stats()
	_iframes = 0.35
	if animation.has_animation(_idle_animation_name()):
		animation.play(_idle_animation_name())


func _die() -> void:
	set_physics_process(false)
	set_process(false)
	MusicManager.stop_all_music()
	if GameManager.in_boss_arena:
		GameManager.register_player_death_at_boss(not GameManager.has_sword_equipped())
	GameManager.last_scene = "BATTLE A"
	Transition.fade_to_scene(GameManager.checkpoint_scene_path, true)


func _on_attack_hitbox_area_entered(area: Area2D) -> void:
	print("Player: Attack hitbox entered area: ", area.name if area else "null")
	print("Player: Attacking: ", attacking, " Strike dealt: ", _strike_dealt)
	
	if not attacking or _strike_dealt:
		print("Player: Not attacking or already dealt strike")
		return
	
	print("Player: Area groups: ", area.get_groups() if area else [])
	if not area.is_in_group("boss_hurtbox"):
		print("Player: Area not in boss_hurtbox group")
		return
	
	print("Player: Found boss_hurtbox!")
	var boss: Node = area.get_parent()
	print("Player: Boss parent: ", boss.name if boss else "null")
	
	if boss and boss.has_method("take_damage"):
		var dmg: int = GameManager.get_player_attack_damage_for_boss()
		print("Player: Dealing ", dmg, " damage to boss")
		boss.take_damage(dmg)
		_strike_dealt = true
	else:
		print("Player: Boss has no take_damage method")


func _on_animation_player_animation_finished(anim_name: StringName) -> void:
	if anim_name == &"ataque" or anim_name == &"ataque espada":
		attacking = false
		if attack_hitbox:
			attack_hitbox.monitoring = false


func _push_hud_stats() -> void:
	GameManager.health_changed.emit(health, max_health)
	GameManager.stamina_changed.emit(stamina, max_stamina)

func _show_welcome_message() -> void:
	# Verificar se estamos na cena de inicio contextual
	var current_scene = get_tree().current_scene.scene_file_path
	if current_scene == "res://Cenas/inicio_contextual.tscn":
		# Mostrar primeira mensagem
		GameManager.message_requested.emit("WAD para andar", 6.0)
		
		# Esperar 6 segundos e mostrar segunda mensagem
		await get_tree().create_timer(6.0).timeout
		GameManager.message_requested.emit("Espaço para saltar", 4.0)
	elif current_scene == "res://fora de casa.tscn" and not _dash_message_shown:
		# Mostrar mensagem de dash quando entra em fora de casa (só uma vez)
		GameManager.message_requested.emit("Shift para dash", 4.0)
		_dash_message_shown = true
