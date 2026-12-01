extends Boss

## "Falso" boss final - parece ser o final mas trigger evento inesperado

signal fake_defeated_event

@export var fake_hp: int = 80  # Menos vida para parecer mais fácil

func _ready() -> void:
	super._ready()
	max_hp = fake_hp
	damage = 8
	current_hp = max_hp
	health_changed.emit(current_hp, max_hp)

func _physics_process(delta: float) -> void:
	super._physics_process(delta)
	
	# Comportamento mais simples e previsível
	match state:
		State.IDLE:
			_process_idle_fake(delta)
		State.CHASE:
			_process_chase_fake(delta)
		State.ATTACK:
			_process_attack_fake(delta)

func _process_idle_fake(delta: float) -> void:
	super._process_idle(delta)
	if active:
		# Ataques mais lentos e previsíveis
		if randf() < 0.3:
			_begin_fake_attack()

func _process_chase_fake(delta: float) -> void:
	super._process_chase(delta)
	if randf() < 0.4:
		_begin_fake_attack()

func _process_attack_fake(delta: float) -> void:
	super._process_attack(delta)

func _begin_fake_attack() -> void:
	state = State.ATTACK
	_state_timer = 1.0  # Ataques mais lentos

func _die() -> void:
	super._die()
	# Trigger evento especial
	fake_defeated_event.emit()
	print("Fake boss defeated - triggering true boss!")
