extends CharacterBody2D

enum State { IDLE, CHASE, ATTACK, DASH, ULTIMATE, HURT, DEAD }

signal died
signal boss_defeated
signal health_changed(current: int, max_hp: int)

@export var max_hp: int = 300
@export var move_speed: float = 70.0
@export var dash_speed: float = 300.0
@export var damage_basic: int = 8
@export var damage_dash: int = 12
@export var damage_ultimate: int = 20

var current_hp: int
var state: State = State.IDLE
var active: bool = false
var is_enraged: bool = false
var is_mid_rage: bool = false
var attack_flash_timer: float = 0.0
var blood_drips: Array = []
var rage_text: Label

var _player: Node2D
var _state_timer: float = 0.0
var _hurt_timer: float = 0.0
var _dash_vector: Vector2 = Vector2.ZERO
var _attack_dealt: bool = false
var _dash_damage_done: bool = false
var _ult_phase: int = 0
var _ult_damage_done: bool = false
var _facing: float = 1.0

# Safe node references
var hurtbox: Area2D
var hurtbox_shape: CollisionShape2D
var melee_hit: Area2D
var dash_hit: Area2D
var ultimate_hit: Area2D
var sprite: Sprite2D
var telegraph_poly: Polygon2D

var animation: AnimationPlayer = null
var gravity: float = ProjectSettings.get_setting("physics/2d/default_gravity")

func _ready() -> void:
	current_hp = max_hp
	collision_layer = 2
	collision_mask = 1
	
	# Safe node initialization
	_initialize_nodes()
	
	# Setup basic systems
	if hurtbox:
		hurtbox.add_to_group("boss_hurtbox")
		# Configure collision layer to be detected by player AttackHitbox
		hurtbox.collision_layer = 4  # Boss hurtbox layer
		hurtbox.collision_mask = 0   # Don't detect anything by default
		print("Boss T: Added to boss_hurtbox group")
		print("Boss T: Hurtbox collision - layer:", hurtbox.collision_layer, "mask:", hurtbox.collision_mask)
	else:
		print("Boss T: No hurtbox found, cannot add to group")
	
	# Simple animation setup
	_setup_simple_animations()
	
	# Start with default animation
	if animation:
		animation.play("walk")
	
	# Set larger sprite size
	if sprite:
		sprite.scale = Vector2(1.5, 1.5)

func _initialize_nodes() -> void:
	# Initialize all nodes safely with debug
	hurtbox = get_node_or_null("Hurtbox")
	print("Boss T: Hurtbox node: ", hurtbox.name if hurtbox else "NULL")
	
	hurtbox_shape = get_node_or_null("Hurtbox/CollisionShape2D")
	print("Boss T: Hurtbox shape: ", hurtbox_shape.name if hurtbox_shape else "NULL")
	
	melee_hit = get_node_or_null("MeleeHit")
	print("Boss T: Melee hit: ", melee_hit.name if melee_hit else "NULL")
	
	dash_hit = get_node_or_null("DashHit")
	print("Boss T: Dash hit: ", dash_hit.name if dash_hit else "NULL")
	
	ultimate_hit = get_node_or_null("UltimateHit")
	print("Boss T: Ultimate hit: ", ultimate_hit.name if ultimate_hit else "NULL")
	
	sprite = get_node_or_null("Sprite2D")
	print("Boss T: Sprite: ", sprite.name if sprite else "NULL")
	
	telegraph_poly = get_node_or_null("Telegraph")
	print("Boss T: Telegraph: ", telegraph_poly.name if telegraph_poly else "NULL")

func _setup_simple_animations() -> void:
	# Get or create AnimationPlayer
	animation = get_node_or_null("AnimationPlayer")
	if animation == null:
		animation = AnimationPlayer.new()
		animation.name = "AnimationPlayer"
		add_child(animation)
	
	# Create simple animations without complex texture loading
	_create_basic_animations()

func _create_basic_animations() -> void:
	# Create animations with Boss T sprites
	var lib = AnimationLibrary.new()
	
	# Create animations with Boss T sprites
	lib.add_animation("walk", _make_anim([
		"res://T WALK/1.png",
		"res://T WALK/2.png",
		"res://T WALK/3.png",
		"res://T WALK/4.png",
	], 0.1, true))
	
	lib.add_animation("meleehit", _make_anim([
		"res://T ATACK/1.png",
		"res://T ATACK/2.png",
		"res://T ATACK/3.png",
		"res://T ATACK/4.png",
		"res://T ATACK/5.png",
	], 0.12, false))
	
	lib.add_animation("dashhit", _make_anim([
		"res://T WALK/1.png",
		"res://T WALK/2.png",
		"res://T WALK/3.png",
		"res://T WALK/4.png",
	], 0.08, false))
	
	lib.add_animation("ultimatehit", _make_anim([
		"res://T ATACK2/1.png",
		"res://T ATACK2/2.png",
		"res://T ATACK2/3.png",
		"res://T ATACK2/4.png",
	], 0.12, false))
	
	lib.add_animation("death", _make_anim([
		"res://T DEATH/1.png",
		"res://T DEATH/2.png",
		"res://T DEATH/3.png",
		"res://T DEATH/4.png",
	], 0.2, false))
	
	# Add library
	if animation.has_animation_library(""):
		animation.remove_animation_library("")
	animation.add_animation_library("", lib)
	
	# Quando uma animação não-loop termina, voltar ao walk para evitar sprite invisível
	if not animation.animation_finished.is_connected(_on_anim_finished):
		animation.animation_finished.connect(_on_anim_finished)

func _on_anim_finished(anim_name: StringName) -> void:
	# Quando meleehit, dashhit ou ultimatehit terminam, forçar o walk
	if anim_name in [&"meleehit", &"dashhit", &"ultimatehit"]:
		if state != State.DEAD and animation:
			animation.play("walk")

func _make_anim(paths: Array, frame_time: float, loop: bool) -> Animation:
	var anim := Animation.new()
	anim.loop_mode = Animation.LOOP_LINEAR if loop else Animation.LOOP_NONE
	# Adicionar o último frame no final da animação para evitar sprite vazio
	anim.length = (paths.size() + 1) * frame_time if not loop else paths.size() * frame_time
	var track := anim.add_track(Animation.TYPE_VALUE)
	anim.track_set_path(track, NodePath("Sprite2D:texture"))
	anim.track_set_interpolation_type(track, Animation.INTERPOLATION_NEAREST)
	for i in paths.size():
		var tex: Texture2D = load(paths[i])
		if tex:
			anim.track_insert_key(track, i * frame_time, tex)
	# Para animações não-loop, inserir o primeiro frame no fim para não ficar vazio
	if not loop and paths.size() > 0:
		var first_tex: Texture2D = load(paths[0])
		if first_tex:
			anim.track_insert_key(track, paths.size() * frame_time, first_tex)
	return anim

func set_player_target(p: Node2D) -> void:
	_player = p

func set_aggro(on: bool) -> void:
	active = on
	if on and state == State.IDLE:
		state = State.CHASE
		_state_timer = 0.2

func _play_anim(anim_name: StringName) -> void:
	if animation == null:
		return
	if animation.current_animation != anim_name:
		animation.play(anim_name)

func _physics_process(delta: float) -> void:
	if state == State.DEAD:
		return
	if GameManager.current_game_state == GameManager.GameState.CUTSCENE:
		return
	
	# Update facing
	_update_facing()

	if not active:
		velocity.x = 0
		if not is_on_floor():
			velocity.y += gravity * delta
		move_and_slide()
		_play_anim(&"walk")
		return

	if _player == null or not is_instance_valid(_player):
		velocity.x = 0
		if not is_on_floor():
			velocity.y += gravity * delta
		move_and_slide()
		_play_anim(&"walk")
		return

	_state_timer -= delta
	if _hurt_timer > 0.0:
		_hurt_timer -= delta

	# Update attack flash timer
	if attack_flash_timer > 0:
		attack_flash_timer -= delta

	# Debug: print state every few seconds
	if Engine.get_frames_drawn() % 300 == 0:  # Every ~5 seconds at 60fps
		print("Boss T: _physics_process - state:", state, "active:", active)
		# Check if Boss T is in boss_hurtbox group
		var boss_hurtboxes = get_tree().get_nodes_in_group("boss_hurtbox")
		print("Boss T: Found ", boss_hurtboxes.size(), " nodes in boss_hurtbox group")
		for i in range(boss_hurtboxes.size()):
			var node = boss_hurtboxes[i]
			print("Boss T: boss_hurtbox[", i, "]:", node.name, " parent:", node.get_parent().name)

	match state:
		State.IDLE:
			state = State.CHASE
		State.CHASE:
			_play_anim(&"walk")
			_chase_state(delta)
		State.ATTACK:
			_play_anim(&"meleehit")
			_attack_state(delta)
		State.DASH:
			_play_anim(&"dashhit")
			_dash_state(delta)
		State.ULTIMATE:
			_play_anim(&"ultimatehit")
			_ultimate_state(delta)
		State.HURT:
			_play_anim(&"walk")
			_hurt_state(delta)
		State.DEAD:
			pass

func _chase_state(delta: float) -> void:
	if _player == null or not is_instance_valid(_player):
		return
		
	var to_player = _player.global_position - global_position
	var direction = signf(to_player.x)
	var speed_mult := 1.4 if is_enraged else (1.15 if is_mid_rage else 1.0)
	
	if absf(to_player.x) > 85.0:
		velocity.x = direction * move_speed * speed_mult
	else:
		velocity.x = 0.0

	if not is_on_floor():
		velocity.y += gravity * delta
	else:
		velocity.y = 0.0

	move_and_slide()

	if _state_timer > 0.0:
		return

	var distance = global_position.distance_to(_player.global_position)
	var random_choice = randf()
	var hp_ratio := float(current_hp) / float(max_hp)

	if distance < 95.0:
		if random_choice < 0.60:
			_start_melee_attack()
		elif random_choice < 0.85:
			_start_dash_attack()
		else:
			_start_ultimate_attack()
	elif distance < 240.0:
		if random_choice < 0.55:
			_start_dash_attack()
		elif random_choice < 0.80:
			_start_melee_attack()
		elif random_choice < 0.92:
			_start_ultimate_attack()
		else:
			_state_timer = 0.4 + randf() * 0.3
	else:
		velocity.x = signf(to_player.x) * move_speed * speed_mult * 1.2
		if random_choice < 0.40:
			_start_dash_attack()
		else:
			_state_timer = 0.25 + randf() * 0.2

	if hp_ratio < 0.3:
		move_speed = 100.0 if not is_mid_rage else move_speed

func _start_melee_attack() -> void:
	state = State.ATTACK
	_state_timer = 0.75
	_attack_dealt = false
	velocity.x = 0.0
	
	# Simple visual effect
	_add_simple_attack_effect()
	
	# Enable melee hitbox safely
	if melee_hit:
		melee_hit.monitoring = true
		print("Boss T: melee_hit monitoring enabled")
	else:
		print("Boss T: melee_hit is null, cannot enable monitoring")

func _attack_state(delta: float) -> void:
	if not is_on_floor():
		velocity.y += gravity * delta
	else:
		velocity.y = 0.0
	
	velocity.x = move_toward(velocity.x, 0, 400 * delta)
	move_and_slide()

	if not _attack_dealt and _state_timer < 0.28:
		_deal_damage_distance(damage_basic)
		_attack_dealt = true

	if _state_timer <= 0.0:
		if melee_hit:
			melee_hit.monitoring = false
		state = State.CHASE
		_state_timer = 0.45 + randf() * 0.35

func _start_dash_attack() -> void:
	state = State.DASH
	_state_timer = 0.5
	_dash_damage_done = false
	
	var to_player = (_player.global_position - global_position).normalized()
	if to_player == Vector2.ZERO:
		to_player.x = _facing
	
	_dash_vector = to_player * dash_speed
	velocity = _dash_vector
	
	# Simple visual effect
	_add_simple_attack_effect()
	
	# Enable dash hitbox safely
	if dash_hit:
		dash_hit.monitoring = true
		print("Boss T: dash_hit monitoring enabled")
	else:
		print("Boss T: dash_hit is null, cannot enable monitoring")

func _dash_state(delta: float) -> void:
	velocity = _dash_vector
	
	if not is_on_floor():
		velocity.y += gravity * delta * 0.35
	
	move_and_slide()
	
	if not _dash_damage_done and _state_timer < 0.22:
		_deal_damage_distance(damage_dash)
		_dash_damage_done = true
	
	if _state_timer <= 0.0:
		if dash_hit:
			dash_hit.monitoring = false
		state = State.CHASE
		_state_timer = 0.55

func _start_ultimate_attack() -> void:
	state = State.ULTIMATE
	_ult_phase = 0
	_ult_damage_done = false
	_state_timer = 2.5
	velocity.x = 0.0
	
	# Simple visual effect
	_add_simple_attack_effect()
	
	# Setup telegraph safely
	if telegraph_poly:
		telegraph_poly.modulate = Color(1, 0.2, 0.2, 0.55)

func _ultimate_state(delta: float) -> void:
	if not is_on_floor():
		velocity.y += gravity * delta
	else:
		velocity.y = 0.0
	
	velocity.x = move_toward(velocity.x, 0, 500 * delta)
	move_and_slide()

	# Telegraph pulse effect
	if telegraph_poly:
		var pulse = 0.5 + 0.5 * sin(Time.get_ticks_msec() / 80.0)
		telegraph_poly.modulate.a = clampf(0.35 + pulse * 0.45, 0.2, 0.95)
	
	_state_timer -= delta
	
	if _ult_phase == 0:
		if _state_timer <= 0.0:
			_ult_phase = 1
			_state_timer = 0.4
			# Enable ultimate hitbox safely
			if ultimate_hit:
				ultimate_hit.monitoring = true
	
	elif _ult_phase == 1:
		if not _ult_damage_done:
			_deal_damage_distance(damage_ultimate)
			_ult_damage_done = true
		
		if _state_timer <= 0.0:
			if ultimate_hit:
				ultimate_hit.monitoring = false
			state = State.CHASE
			_state_timer = 0.9

func _hurt_state(delta: float) -> void:
	if not is_on_floor():
		velocity.y += gravity * delta
	
	velocity.x = move_toward(velocity.x, 0, 800 * delta)
	move_and_slide()
	
	if _hurt_timer <= 0.0:
		state = State.CHASE
		_state_timer = 0.35

func take_damage(amount: int) -> void:
	print("Boss T: take_damage called with amount: ", amount)
	
	if state == State.DEAD:
		print("Boss T: Already dead")
		return
	if amount <= 0:
		print("Boss T: No damage")
		return

	# Debug: print state every few seconds
	if Engine.get_frames_drawn() % 300 == 0:  # Every ~5 seconds at 60fps
		print("Boss T: _physics_process - state:", state, "active:", active)
		# Check if Boss T is in boss_hurtbox group
		var boss_hurtboxes = get_tree().get_nodes_in_group("boss_hurtbox")
		print("Boss T: Found ", boss_hurtboxes.size(), " nodes in boss_hurtbox group")
		for i in range(boss_hurtboxes.size()):
			var node = boss_hurtboxes[i]
			print("Boss T: boss_hurtbox[", i, "]:", node.name, " parent:", node.get_parent().name)
	
	# Calculate player damage based on stats
	var player_damage = amount
	if GameManager and GameManager.has_method("get_player_attack_damage_for_boss"):
		player_damage = GameManager.get_player_attack_damage_for_boss()
		print("Boss T: Using boss damage: ", player_damage)
	elif GameManager and GameManager.has_method("get_player_attack_damage_default"):
		player_damage = GameManager.get_player_attack_damage_default()
		print("Boss T: Using default damage: ", player_damage)

	current_hp = maxi(current_hp - player_damage, 0)
	print("Boss T: HP now: ", current_hp, "/", max_hp)
	
	# Check for mid-life rage and enraged state
	_check_mid_rage_state()
	_check_enraged_state()
	
	# Emit health changed signal
	health_changed.emit(current_hp, max_hp)
	
	# Update GameManager
	if GameManager and GameManager.has_method("notify_boss_health"):
		GameManager.notify_boss_health(float(current_hp) / float(max_hp), "T")

	if current_hp <= 0:
		_die()
		return

	state = State.HURT
	_hurt_timer = 0.22
	velocity.x = -_facing * 140.0
	_disable_hitboxes()

func _die() -> void:
	state = State.DEAD
	active = false
	MusicManager.stop_all_music()
	_disable_hitboxes()
	
	# Safe hurtbox disable
	if hurtbox_shape:
		hurtbox_shape.set_deferred("disabled", true)
	
	# Play death animation
	if animation and animation.has_animation("death"):
		animation.play("death")
		await animation.animation_finished
	
	# Emit signal
	died.emit()
	boss_defeated.emit()

func _deal_damage_distance(amount: int) -> void:
	# Simple distance-based damage system
	if _player == null or not is_instance_valid(_player):
		print("Boss T: No valid player for damage")
		return
	
	var distance = global_position.distance_to(_player.global_position)
	var damage_range = 80.0  # Damage range in pixels
	
	print("Boss T: Distance to player: ", distance, " damage range: ", damage_range)
	
	if distance <= damage_range:
		print("Boss T: Player in range, dealing ", amount, " damage")
		if _player.has_method("take_damage"):
			_player.take_damage(amount)
		else:
			print("Boss T: Player has no take_damage method")
	else:
		print("Boss T: Player too far for damage")

func _add_screen_shake(intensity: float, duration: float) -> void:
	# Add screen shake effect for epic battles
	if _player and is_instance_valid(_player):
		var camera = _player.get_node_or_null("Camera2D")
		if camera and camera.has_method("add_screen_shake"):
			camera.add_screen_shake(intensity, duration)
		elif camera:
			# Fallback: simple position shake
			var shake_tween = create_tween()
			shake_tween.set_parallel(true)
			shake_tween.tween_property(camera, "offset", Vector2(intensity, 0), 0.1)
			shake_tween.tween_property(camera, "offset", Vector2(-intensity, 0), 0.1)
			shake_tween.tween_property(camera, "offset", Vector2(0, intensity), 0.1)
			shake_tween.tween_property(camera, "offset", Vector2(0, -intensity), 0.1)
			shake_tween.tween_property(camera, "offset", Vector2.ZERO, 0.1)

func _add_simple_attack_effect() -> void:
	# Simple safe visual effect - handle different sizes
	if sprite:
		var original_modulate = sprite.modulate
		sprite.modulate = Color.RED
		var tween = create_tween()
		tween.tween_property(sprite, "modulate", original_modulate, 0.3)
		# Ensure scale stays appropriate
		if is_mid_rage:
			sprite.scale = Vector2(2.0, 2.0)  # ROID RAGE size
		else:
			sprite.scale = Vector2(1.5, 1.5)  # Normal large size

func _check_mid_rage_state() -> void:
	# Boss T transforms at 50% HP with blood drips and ROID RAGE
	if current_hp < max_hp * 0.5 and not is_mid_rage:
		is_mid_rage = true
		print("Boss T: MID-LIFE ROID RAGE ACTIVATED!")
		
		# Create ROID RAGE text
		_create_rage_text()
		
		# Blood drip effect
		_start_blood_drips()
		
		# Make boss larger and red
		if sprite:
			sprite.scale = Vector2(2.0, 2.0)  # Even larger
			sprite.modulate = Color.RED
		
		# Increase stats significantly
		move_speed *= 1.8
		damage_basic = int(damage_basic * 1.5)
		damage_dash = int(damage_dash * 1.5)
		damage_ultimate = int(damage_ultimate * 1.5)

func _check_enraged_state() -> void:
	# Boss T becomes enraged at low HP
	if current_hp < max_hp * 0.3 and not is_enraged:
		is_enraged = true
		print("Boss T: ENRAGED MODE ACTIVATED!")
		
		# Simple visual change
		if sprite:
			sprite.modulate = Color.DARK_RED
		
		# Further increase speed and damage
		move_speed *= 1.3
		damage_basic = int(damage_basic * 1.2)
		damage_dash = int(damage_dash * 1.2)
		damage_ultimate = int(damage_ultimate * 1.2)

func _create_rage_text() -> void:
	# Create ROID RAGE floating text
	rage_text = Label.new()
	rage_text.text = "ROID RAGE"
	rage_text.add_theme_font_size_override("font_size", 24)
	rage_text.modulate = Color.RED
	rage_text.position = Vector2(0, -50)
	
	# Add to scene
	add_child(rage_text)
	
	# Animate text
	var tween = create_tween()
	tween.set_parallel(true)
	tween.tween_property(rage_text, "position:y", -100, 2.0)
	tween.tween_property(rage_text, "modulate:a", 0.0, 2.0)
	tween.tween_callback(_remove_rage_text).set_delay(2.0)

func _remove_rage_text() -> void:
	if rage_text and is_instance_valid(rage_text):
		rage_text.queue_free()
		rage_text = null

func _start_blood_drips() -> void:
	# Create continuous blood drip effect
	for i in range(5):
		_create_blood_drip()
		await get_tree().create_timer(0.2).timeout

func _create_blood_drip() -> void:
	if not is_mid_rage:
		return
	
	# Create blood drip particle
	var drip = ColorRect.new()
	drip.size = Vector2(4, 8)
	drip.color = Color.RED
	drip.position = Vector2(randf_range(-20, 20), 20)
	drip.rotation = randf_range(0, PI)
	
	add_child(drip)
	blood_drips.append(drip)
	
	# Animate drip falling
	var tween = create_tween()
	tween.set_parallel(true)
	tween.tween_property(drip, "position:y", 100, 1.5)
	tween.tween_property(drip, "modulate:a", 0.0, 1.5)
	tween.tween_callback(_remove_blood_drip.bind(drip)).set_delay(1.5)
	
	# Create next drip
	if is_mid_rage:
		get_tree().create_timer(0.3).timeout.connect(_create_blood_drip, CONNECT_ONE_SHOT)

func _remove_blood_drip(drip: ColorRect) -> void:
	if drip and is_instance_valid(drip):
		drip.queue_free()
		blood_drips.erase(drip)

func _disable_hitboxes() -> void:
	if melee_hit:
		melee_hit.monitoring = false
	if dash_hit:
		dash_hit.monitoring = false
	if ultimate_hit:
		ultimate_hit.monitoring = false

func _update_facing() -> void:
	if _player == null or not is_instance_valid(_player):
		return
	
	var dx = _player.global_position.x - global_position.x
	if absf(dx) > 4.0:
		_facing = signf(dx)
		
		# Update sprite safely - handle different sizes
		if sprite:
			if is_mid_rage:
				sprite.scale = Vector2(2.0, 2.0)  # ROID RAGE size
			else:
				sprite.scale = Vector2(1.5, 1.5)  # Normal large size
			sprite.flip_h = _facing > 0
		
		# Update melee hitbox position safely
		if melee_hit:
			melee_hit.position.x = 36.0 * _facing
