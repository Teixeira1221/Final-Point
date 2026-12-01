extends Boss

## Segundo boss - mais rápido e com ataques diferentes

enum AttackType { BASIC, CHARGE, JUMP }

signal charge_started
signal jump_attack_started

@export var charge_speed: float = 400.0
@export var jump_damage: int = 15
@export var attack_cooldown: float = 2.0

var _attack_type: AttackType
var _charge_vector: Vector2
var _jump_target: Vector2
var _attack_cooldown_timer: float = 0.0

@onready var charge_hit: Area2D = $ChargeHit
@onready var jump_hit: Area2D = $JumpHit

func _ready() -> void:
	super._ready()
	max_hp = 120
	damage = 12
	current_hp = max_hp
	health_changed.emit(current_hp, max_hp)

func _physics_process(delta: float) -> void:
	super._physics_process(delta)
	
	if _attack_cooldown_timer > 0.0:
		_attack_cooldown_timer -= delta
	
	match state:
		State.IDLE:
			_process_idle_b(delta)
		State.CHASE:
			_process_chase_b(delta)
		State.ATTACK:
			_process_attack_b(delta)

func _process_idle_b(delta: float) -> void:
	super._process_idle(delta)
	if active and _attack_cooldown_timer <= 0.0:
		_choose_attack()

func _process_chase_b(delta: float) -> void:
	super._process_chase(delta)
	if active and _attack_cooldown_timer <= 0.0:
		_choose_attack()

func _process_attack_b(delta: float) -> void:
	match _attack_type:
		AttackType.CHARGE:
			_process_charge_attack(delta)
		AttackType.JUMP:
			_process_jump_attack(delta)
		_:
			super._process_attack(delta)

func _choose_attack() -> void:
	if not _player:
		return
	
	var distance := global_position.distance_to(_player.global_position)
	var pick := randf()
	
	if distance > 150.0 and pick < 0.4:
		_begin_charge_attack()
	elif distance < 100.0 and pick < 0.6:
		_begin_jump_attack()
	else:
		_begin_basic_attack()

func _begin_basic_attack() -> void:
	state = State.ATTACK
	_attack_type = AttackType.BASIC
	_state_timer = 0.8
	_attack_cooldown_timer = attack_cooldown

func _begin_charge_attack() -> void:
	state = State.ATTACK
	_attack_type = AttackType.CHARGE
	_state_timer = 1.2
	_attack_cooldown_timer = attack_cooldown + 1.0
	
	var to_p := (_player.global_position - global_position).normalized()
	if to_p == Vector2.ZERO:
		to_p.x = 1.0
	_charge_vector = to_p * charge_speed
	
	charge_started.emit()
	charge_hit.monitoring = true

func _begin_jump_attack() -> void:
	state = State.ATTACK
	_attack_type = AttackType.JUMP
	_state_timer = 1.5
	_attack_cooldown_timer = attack_cooldown
	
	_jump_target = _player.global_position
	jump_attack_started.emit()
	
	# Efeito visual de pulo (placeholder)
	sprite.modulate = Color.RED

func _process_charge_attack(delta: float) -> void:
	velocity = _charge_vector
	move_and_slide()

func _process_jump_attack(delta: float) -> void:
	# Mover para o alvo
	var direction := (_jump_target - global_position).normalized()
	velocity = direction * move_speed * 2.0
	move_and_slide()
	
	# Verificar se chegou perto do alvo
	if global_position.distance_to(_jump_target) < 20.0:
		_land_jump_attack()

func _land_jump_attack() -> void:
	# Efeito de aterrisagem
	sprite.modulate = Color.WHITE
	
	# Dano em área
	jump_hit.monitoring = true
	await get_tree().create_timer(0.2).timeout
	jump_hit.monitoring = false
	
	state = State.IDLE

func _set_hitboxes_enabled(enabled: bool) -> void:
	super._set_hitboxes_enabled(enabled)
	if charge_hit:
		charge_hit.monitoring = enabled
	if jump_hit:
		jump_hit.monitoring = enabled
