extends Boss

## Verdadeiro boss final - o desafio mais difícil do jogo

enum Phase { PHASE_1, PHASE_2, PHASE_3 }

signal phase_changed(new_phase: Phase)
signal ultimate_attack_started

@export var phase_2_hp_threshold: int = 150
@export var phase_3_hp_threshold: int = 75
@export var ultimate_damage: int = 25

var current_phase: Phase = Phase.PHASE_1
var _attack_pattern: Array[String] = ["basic", "charge", "ultimate"]
var _pattern_index: int = 0

func _ready() -> void:
	super._ready()
	max_hp = 200  # Boss mais difícil
	damage = 15
	current_hp = max_hp
	health_changed.emit(current_hp, max_hp)

func _physics_process(delta: float) -> void:
	super._physics_process(delta)
	
	# Verificar mudança de fase
	_check_phase_transition()
	
	# Comportamento baseado na fase
	match current_phase:
		Phase.PHASE_1:
			_process_phase_1(delta)
		Phase.PHASE_2:
			_process_phase_2(delta)
		Phase.PHASE_3:
			_process_phase_3(delta)

func _check_phase_transition() -> void:
	if current_phase == Phase.PHASE_1 and current_hp <= phase_2_hp_threshold:
		_enter_phase_2()
	elif current_phase == Phase.PHASE_2 and current_hp <= phase_3_hp_threshold:
		_enter_phase_3()

func _enter_phase_2() -> void:
	current_phase = Phase.PHASE_2
	phase_changed.emit(Phase.PHASE_2)
	GameManager.message_requested.emit("O boss fica mais forte!", 2.0)
	move_speed = 80.0  # Mais rápido
	damage = 18  # Mais dano

func _enter_phase_3() -> void:
	current_phase = Phase.PHASE_3
	phase_changed.emit(Phase.PHASE_3)
	GameManager.message_requested.emit("FURIA MÁXIMA ATIVADA!", 2.0)
	move_speed = 100.0  # Muito mais rápido
	damage = 22  # Muito mais dano

func _process_phase_1(delta: float) -> void:
	_process_basic_combat(delta)

func _process_phase_2(delta: float) -> void:
	_process_advanced_combat(delta)

func _process_phase_3(delta: float) -> void:
	_process_berserk_combat(delta)

func _process_basic_combat(delta: float) -> void:
	if state == State.IDLE and active:
		if randf() < 0.4:
			_execute_attack_pattern()

func _process_advanced_combat(delta: float) -> void:
	if state == State.IDLE and active:
		if randf() < 0.6:  # Mais agressivo
			_execute_attack_pattern()

func _process_berserk_combat(delta: float) -> void:
	if state == State.IDLE and active:
		if randf() < 0.8:  # Extremamente agressivo
			_execute_attack_pattern()

func _execute_attack_pattern() -> void:
	var attack = _attack_pattern[_pattern_index]
	_pattern_index = (_pattern_index + 1) % _attack_pattern.size()
	
	match attack:
		"basic":
			_begin_basic_attack()
		"charge":
			_begin_charge_attack()
		"ultimate":
			_begin_ultimate_attack()

func _begin_basic_attack() -> void:
	state = State.ATTACK
	_state_timer = 0.6  # Mais rápido

func _begin_charge_attack() -> void:
	state = State.ATTACK
	_state_timer = 1.0
	# Lógica de charge (placeholder)
	velocity.x = move_speed * 3.0 * (1 if _player else 1)

func _begin_ultimate_attack() -> void:
	state = State.ATTACK
	_state_timer = 2.0
	ultimate_attack_started.emit()
	GameManager.message_requested.emit("ATAQUE ULTIMADO!", 1.5)
	# Efeito visual (placeholder)
	sprite.modulate = Color.PURPLE

func _die() -> void:
	super._die()
	GameManager.message_requested.emit("O VERDADEIRO BOSS FINAL FOI DERROTADO!", 4.0)
