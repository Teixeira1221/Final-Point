extends CharacterBody2D



enum State { IDLE, CHASE, ATTACK, DASH, ULTIMATE, HURT, DEAD }



signal died



@export var max_hp: int = 100

@export var move_speed: float = 70.0

@export var dash_speed: float = 300.0

@export var damage_basic: int = 8

@export var damage_dash: int = 12

@export var damage_ultimate: int = 20



var current_hp: int

var state: State = State.IDLE

var active: bool = false



var _player: Node2D

var _state_timer: float = 0.0

var _hurt_timer: float = 0.0

var _dash_vector: Vector2 = Vector2.ZERO

var _attack_dealt: bool = false

var _dash_damage_done: bool = false

var _ult_phase: int = 0

var _ult_damage_done: bool = false

var _facing: float = 1.0



@onready var hurtbox: Area2D = $Hurtbox

@onready var hurtbox_shape: CollisionShape2D = $Hurtbox/CollisionShape2D

@onready var melee_hit: Area2D = $MeleeHit

@onready var dash_hit: Area2D = $DashHit

@onready var ultimate_hit: Area2D = $UltimateHit

@onready var sprite: Sprite2D = $Sprite2D

@onready var telegraph_poly: Polygon2D = $Telegraph



var animation: AnimationPlayer = null

var gravity: float = ProjectSettings.get_setting("physics/2d/default_gravity")





func _ready() -> void:
	print("Boss A: _ready() called!")
	current_hp = max_hp

	# O corpo do boss não bloqueia o player (layer 0 = invisível para outros CharacterBody2D)

	# mas o boss ainda colide com o chão (mask 1). Dano feito por hitboxes (Area2D).

	collision_layer = 0

	collision_mask = 1

	_set_hitboxes_enabled(false)

	telegraph_poly.visible = false

	# Setup hurtbox for player detection
	hurtbox.add_to_group("boss_hurtbox")
	hurtbox.collision_layer = 4  # Boss hurtbox layer
	hurtbox.collision_mask = 0   # Don't detect anything by default
	hurtbox.monitoring = true
	print("Boss A: Hurtbox setup - layer:", hurtbox.collision_layer, "monitoring:", hurtbox.monitoring)
	
	# Connect area_entered signal
	if not hurtbox.is_connected("area_entered", _on_hurtbox_area_entered):
		hurtbox.area_entered.connect(_on_hurtbox_area_entered)
		print("Boss A: Hurtbox area_entered signal connected")

	melee_hit.monitoring = false

	dash_hit.monitoring = false

	ultimate_hit.monitoring = false

	_setup_attack_hitboxes()

	_setup_animation_player()

	if animation:

		animation.play("walk")





var _last_attack: String = ""

var _consecutive_ultimates: int = 0



func _setup_attack_hitboxes() -> void:

	for hit in [melee_hit, dash_hit, ultimate_hit]:

		if hit == null:

			continue

		hit.collision_layer = 0

		hit.collision_mask = 2

		if not hit.area_entered.is_connected(_on_attack_hit_area_entered):

			hit.area_entered.connect(_on_attack_hit_area_entered)



func _on_attack_hit_area_entered(area: Area2D) -> void:

	if state == State.DEAD or state == State.HURT:

		return

	if not area.is_in_group("player_hurtbox"):

		return

	var p := area.get_parent()

	if p == null or not p.has_method("take_damage"):

		return

	match state:

		State.ATTACK:

			if _attack_dealt:

				return

			p.take_damage(damage_basic)

			_attack_dealt = true

		State.DASH:

			if _dash_damage_done:

				return

			p.take_damage(damage_dash)

			_dash_damage_done = true

		State.ULTIMATE:

			if _ult_damage_done:

				return

			p.take_damage(damage_ultimate)

			_ult_damage_done = true



func _setup_animation_player() -> void:

	animation = get_node_or_null("AnimationPlayer")

	if animation == null:

		animation = AnimationPlayer.new()

		animation.name = "AnimationPlayer"

		add_child(animation)



	var lib := AnimationLibrary.new()



	lib.add_animation("walk", _make_anim([

		"res://entities/boss_a/sprites/walk/Boss-Monsters-Pixel-Art5 WALK1-1.png.png",

		"res://entities/boss_a/sprites/walk/Boss-Monsters-Pixel-Art5walk22.png",

		"res://entities/boss_a/sprites/walk/Boss-Monsters-Pixel-Art5walk3.png",

		"res://entities/boss_a/sprites/walk/Boss-Monsters-Pixel-Art5walk4.png",

		"res://entities/boss_a/sprites/walk/Boss-Monsters-Pixel-Art5walk5.png",

		"res://entities/boss_a/sprites/walk/Boss-Monsters-Pixel-Art5walk6.png",

	], 0.1, true))



	lib.add_animation("meleehit", _make_anim([

		"res://entities/boss_a/sprites/meleehit/Boss-Monsters-Pixel-Art5.png",

		"res://entities/boss_a/sprites/meleehit/Boss-Monsters-Pixel-Art51.png",

		"res://entities/boss_a/sprites/meleehit/Boss-Monsters-Pixel-Art52.png",

		"res://entities/boss_a/sprites/meleehit/Boss-Monsters-Pixel-Art53.png",

	], 0.12, false))



	lib.add_animation("dashhit", _make_anim([

		"res://entities/boss_a/sprites/dashhit/Boss-Monsters-Pixel-Art5.png",

		"res://entities/boss_a/sprites/dashhit/Boss-Monsters-Pixel-Art51.png",

		"res://entities/boss_a/sprites/dashhit/Boss-Monsters-Pixel-Art52.png",

		"res://entities/boss_a/sprites/dashhit/Boss-Monsters-Pixel-Art53.png",

		"res://entities/boss_a/sprites/dashhit/Boss-Monsters-Pixel-Art54.png",

		"res://entities/boss_a/sprites/dashhit/Boss-Monsters-Pixel-Art55.png",

	], 0.08, false))



	lib.add_animation("ultimatehit", _make_anim([

		"res://entities/boss_a/sprites/ultimatehit/1.png",

		"res://entities/boss_a/sprites/ultimatehit/2.png",

		"res://entities/boss_a/sprites/ultimatehit/3.png",

		"res://entities/boss_a/sprites/ultimatehit/4.png",

		"res://entities/boss_a/sprites/ultimatehit/5.png",

	], 0.12, false))



	lib.add_animation("death", _make_anim([

		"res://entities/boss_a/sprites/death/1.png",

		"res://entities/boss_a/sprites/death/2.png",

		"res://entities/boss_a/sprites/death/3.png",

		"res://entities/boss_a/sprites/death/4.png",

	], 0.2, false))



	if animation.has_animation_library(""):

		animation.remove_animation_library("")

	animation.add_animation_library("", lib)





func _make_anim(paths: Array, frame_time: float, loop: bool) -> Animation:

	var anim := Animation.new()

	anim.loop_mode = Animation.LOOP_LINEAR if loop else Animation.LOOP_NONE

	anim.length = paths.size() * frame_time

	var track := anim.add_track(Animation.TYPE_VALUE)

	anim.track_set_path(track, NodePath("Sprite2D:texture"))

	anim.track_set_interpolation_type(track, Animation.INTERPOLATION_NEAREST)

	for i in paths.size():

		var tex: Texture2D = load(paths[i])

		anim.track_insert_key(track, i * frame_time, tex)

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



	# Actualiza facing antes de qualquer lógica para garantir que o boss

	# olha sempre para o player, incluindo durante ataques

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



	match state:

		State.IDLE:

			state = State.CHASE

		State.CHASE:

			_play_anim(&"walk")

			_chase(delta)

		State.ATTACK:

			_play_anim(&"meleehit")

			_attack_tick(delta)

		State.DASH:

			_play_anim(&"dashhit")

			_dash_tick(delta)

		State.ULTIMATE:

			_play_anim(&"ultimatehit")

			_ultimate_tick(delta)

		State.HURT:

			_play_anim(&"walk")

			velocity.x = move_toward(velocity.x, 0, 800 * delta)

			if not is_on_floor():

				velocity.y += gravity * delta

			move_and_slide()

			if _hurt_timer <= 0.0:

				state = State.CHASE

				_state_timer = 0.35

		State.DEAD:

			pass





func _chase(_delta: float) -> void:

	var to_player: Vector2 = _player.global_position - global_position

	var dir: float = signf(to_player.x)

	if absf(to_player.x) > 85.0:

		velocity.x = dir * move_speed

	else:

		velocity.x = 0.0



	if not is_on_floor():

		velocity.y += gravity * _delta

	else:

		velocity.y = 0.0



	move_and_slide()



	if _state_timer > 0.0:

		return



	var dist := global_position.distance_to(_player.global_position)

	var pick := randf()

	var hp_ratio := float(current_hp) / float(max_hp)



	if dist < 90.0:

		if pick < 0.55:

			_begin_attack()

		elif pick < 0.80:

			_begin_dash()

		else:

			_begin_ultimate()

	elif dist < 220.0:

		if pick < 0.50:

			_begin_dash()

		elif pick < 0.75:

			_begin_attack()

		elif _consecutive_ultimates < 2 and pick < 0.90:

			_begin_ultimate()

		else:

			_state_timer = 0.5 + randf() * 0.4

	else:

		if pick < 0.35:

			_begin_dash()

		elif pick < 0.55 and _consecutive_ultimates < 1:

			_begin_ultimate()

		else:

			_state_timer = 0.35 + randf() * 0.25



	if hp_ratio < 0.35:

		move_speed = 95.0

		_state_timer = maxf(_state_timer, 0.2)





func _begin_attack() -> void:

	state = State.ATTACK

	_last_attack = "melee"

	_consecutive_ultimates = 0

	_state_timer = 0.75

	_attack_dealt = false

	velocity.x = 0.0

	melee_hit.monitoring = true





func _attack_tick(delta: float) -> void:

	if not is_on_floor():

		velocity.y += gravity * delta

	else:

		velocity.y = 0.0

	velocity.x = move_toward(velocity.x, 0, 400 * delta)

	move_and_slide()



	if not _attack_dealt and _state_timer < 0.28:

		_deal_damage_in_area(melee_hit, damage_basic)

		_attack_dealt = true



	if _state_timer <= 0.0:

		melee_hit.monitoring = false

		state = State.CHASE

		_state_timer = 0.45 + randf() * 0.35





func _begin_dash() -> void:

	state = State.DASH

	_last_attack = "dash"

	_consecutive_ultimates = 0

	_state_timer = 0.5

	_dash_damage_done = false

	var to_p: Vector2 = (_player.global_position - global_position).normalized()

	if to_p == Vector2.ZERO:

		to_p.x = _facing

	_dash_vector = to_p * dash_speed

	velocity = _dash_vector

	dash_hit.monitoring = true





func _dash_tick(delta: float) -> void:

	velocity = _dash_vector

	if not is_on_floor():

		velocity.y += gravity * delta * 0.35

	move_and_slide()

	if not _dash_damage_done and _state_timer < 0.22:

		_deal_damage_in_area(dash_hit, damage_dash)

		_dash_damage_done = true

	if _state_timer <= 0.0:

		dash_hit.monitoring = false

		state = State.CHASE

		_state_timer = 0.55





func _begin_ultimate() -> void:

	state = State.ULTIMATE

	_last_attack = "ultimate"

	_consecutive_ultimates += 1

	_ult_phase = 0

	_ult_damage_done = false

	_state_timer = 2.5

	velocity.x = 0.0

	telegraph_poly.visible = true

	telegraph_poly.modulate = Color(1, 0.2, 0.2, 0.55)

	ultimate_hit.monitoring = false





func _ultimate_tick(delta: float) -> void:

	if not is_on_floor():

		velocity.y += gravity * delta

	else:

		velocity.y = 0.0

	velocity.x = move_toward(velocity.x, 0, 500 * delta)

	move_and_slide()



	var pulse := 0.5 + 0.5 * sin(Time.get_ticks_msec() / 80.0)

	telegraph_poly.modulate.a = clampf(0.35 + pulse * 0.45, 0.2, 0.95)



	_state_timer -= delta

	if _ult_phase == 0:

		if _state_timer <= 0.0:

			_ult_phase = 1

			_state_timer = 0.4

			ultimate_hit.monitoring = true

	elif _ult_phase == 1:

		if not _ult_damage_done:

			_deal_damage_in_area(ultimate_hit, damage_ultimate)

			_ult_damage_done = true

		if _state_timer <= 0.0:

			ultimate_hit.monitoring = false

			telegraph_poly.visible = false

			state = State.CHASE

			_state_timer = 0.9





func take_damage(amount: int) -> void:

	if state == State.DEAD:

		return

	if amount <= 0:

		return

	current_hp = maxi(current_hp - amount, 0)

	GameManager.notify_boss_health(float(current_hp) / float(max_hp), "A")

	if current_hp <= 0:

		_die()

		return

	state = State.HURT

	_hurt_timer = 0.22

	velocity.x = -_facing * 140.0

	_set_hitboxes_enabled(false)





func _die() -> void:

	state = State.DEAD

	active = false

	MusicManager.stop_all_music()

	_set_hitboxes_enabled(false)

	telegraph_poly.visible = false

	hurtbox.monitoring = false

	hurtbox_shape.set_deferred("disabled", true)

	if animation and animation.has_animation("death"):

		animation.play("death")

		await animation.animation_finished

	died.emit()





func _deal_damage_in_area(hit: Area2D, amount: int) -> void:

	if hit == null or _player == null or not is_instance_valid(_player):

		return

	for a in hit.get_overlapping_areas():

		if a.is_in_group("player_hurtbox"):

			var p := a.get_parent()

			if p and p.has_method("take_damage"):

				p.take_damage(amount)

				return

	# Fallback por distância se a hitbox não detetar overlap

	var range_px := 70.0

	if hit == dash_hit:

		range_px = 90.0

	elif hit == ultimate_hit:

		range_px = 110.0

	if global_position.distance_to(_player.global_position) <= range_px:

		if _player.has_method("take_damage"):

			_player.take_damage(amount)





func _set_hitboxes_enabled(_on: bool) -> void:

	melee_hit.monitoring = false

	dash_hit.monitoring = false

	ultimate_hit.monitoring = false

func _on_hurtbox_area_entered(area: Area2D) -> void:
	print("Boss A: Area entered hurtbox: ", area.name if area else "null")
	print("Boss A: Area groups: ", area.get_groups() if area else [])
	
	# Check if it's the player's attack hitbox
	if area and area.is_in_group("player_attack"):
		print("Boss A: Player attack detected!")
		take_damage(10)  # Test damage
	else:
		print("Boss A: Not player attack - groups:", area.get_groups() if area else [])





func _update_facing() -> void:

	if _player == null:

		return

	var dx := _player.global_position.x - global_position.x

	if absf(dx) > 4.0:

		_facing = signf(dx)

		sprite.scale.y = absf(sprite.scale.y)

		# Tentar flip oposto - se o sprite original está virado para esquerda

		sprite.flip_h = _facing > 0

	if melee_hit:

		melee_hit.position.x = 36.0 * _facing
