extends CharacterBody2D

## Base class para todos os bosses do jogo
## Contém sistema de vida, estados e sinais padrão

enum State { IDLE, CHASE, ATTACK, HURT, DEAD }

signal boss_defeated
signal health_changed(current: int, max: int)

@export var max_hp: int = 100
@export var move_speed: float = 50.0
@export var damage: int = 10

var current_hp: int
var state: State = State.IDLE
var active: bool = false

var _player: Node2D
var _state_timer: float = 0.0
var _hurt_timer: float = 0.0

@onready var hurtbox: Area2D = $Hurtbox
@onready var sprite: Sprite2D = $Sprite2D

func _ready() -> void:
	print("Boss A: _ready() called!")
	current_hp = max_hp
	health_changed.emit(current_hp, max_hp)
	add_to_group("boss")
	
	# Setup hurtbox for player detection
	if hurtbox:
		print("Boss A: Hurtbox found:", hurtbox.name)
		hurtbox.add_to_group("boss_hurtbox")
		hurtbox.collision_layer = 4  # Boss hurtbox layer
		hurtbox.collision_mask = 0   # Don't detect anything by default
		print("Boss A: Added to boss_hurtbox group, collision layer: ", hurtbox.collision_layer)
		
		# Enable monitoring for collision detection
		hurtbox.monitoring = true
		print("Boss A: Hurtbox monitoring enabled: ", hurtbox.monitoring)
		
		# Connect area_entered signal for debug
		if not hurtbox.is_connected("area_entered", _on_hurtbox_area_entered):
			hurtbox.area_entered.connect(_on_hurtbox_area_entered)
			print("Boss A: Hurtbox area_entered signal connected")
	else:
		print("Boss A: ERROR - No hurtbox found!")

func _physics_process(delta: float) -> void:
	# Debug: check hurtbox status every few seconds
	if Engine.get_frames_drawn() % 300 == 0:  # Every ~5 seconds at 60fps
		print("Boss A: Physics process - state:", state, "active:", active)
		if hurtbox:
			print("Boss A: Hurtbox monitoring:", hurtbox.monitoring, "layer:", hurtbox.collision_layer)
			print("Boss A: Hurtbox groups:", hurtbox.get_groups())
		else:
			print("Boss A: No hurtbox found!")
	
	match state:
		State.IDLE:
			_process_idle(delta)
		State.CHASE:
			_process_chase(delta)
		State.ATTACK:
			_process_attack(delta)
		State.HURT:
			_process_hurt(delta)
		State.DEAD:
			return
	
	if _hurt_timer > 0.0:
		_hurt_timer -= delta
		if _hurt_timer <= 0.0:
			_set_hitboxes_enabled(true)

func _process_idle(_delta: float) -> void:
	velocity.x = 0.0

func _process_chase(_delta: float) -> void:
	if _player == null:
		return
	
	var direction := (_player.global_position - global_position).normalized()
	velocity.x = direction.x * move_speed

func _process_attack(_delta: float) -> void:
	velocity.x = 0.0

func _process_hurt(_delta: float) -> void:
	velocity.x = 0.0

func set_player_target(player: Node2D) -> void:
	_player = player

func set_aggro(enabled: bool) -> void:
	active = enabled
	if enabled:
		state = State.CHASE
	else:
		state = State.IDLE

func take_damage(amount: int) -> void:
	if state == State.DEAD:
		return
	
	current_hp = maxi(current_hp - amount, 0)
	health_changed.emit(current_hp, max_hp)
	
	if current_hp <= 0:
		_die()
	else:
		_hurt()

func _hurt() -> void:
	state = State.HURT
	_hurt_timer = 0.5
	_set_hitboxes_enabled(false)

func _die() -> void:
	state = State.DEAD
	_set_hitboxes_enabled(false)
	active = false
	MusicManager.stop_all_music()
	boss_defeated.emit()

func _set_hitboxes_enabled(enabled: bool) -> void:
	if hurtbox:
		hurtbox.monitoring = enabled

func _on_hurtbox_area_entered(area: Area2D) -> void:
	print("Boss A: Area entered hurtbox: ", area.name if area else "null")
	print("Boss A: Area groups: ", area.get_groups() if area else [])
	
	# Check if it's the player's attack hitbox
	if area and area.is_in_group("player_attack"):
		print("Boss A: Player attack detected!")
		if area.get_parent() and area.get_parent().has_method("take_damage"):
			print("Boss A: Taking damage from player!")
			take_damage(10)  # Test damage
		else:
			print("Boss A: Player parent or take_damage method not found")
