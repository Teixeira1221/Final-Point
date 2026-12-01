extends Sprite2D

## Pedra interativa com runas antigas que contam história

signal rock_interacted(story_text: String)

@export var story_id: int = 0
@export var glow_color: Color = Color.WHITE

@onready var interaction_area: Area2D = $InteractionArea
@onready var rune_glow: Sprite2D = $RuneGlow

var is_player_near: bool = false
var glow_tween: Tween
var story_texts: Array = [
	"Antigas runas falam de guerreiros caídos...",
	"O poder dos elementos reside nestas pedras...",
	"O caminho para o Final Point está guardado...",
	"Apenas os dignos podem passar..."
]

func _ready() -> void:
	_setup_rune_glow()
	_connect_signals()

func _setup_rune_glow() -> void:
	rune_glow.modulate = glow_color
	rune_glow.visible = false

func _connect_signals() -> void:
	interaction_area.body_entered.connect(_on_player_entered)
	interaction_area.body_exited.connect(_on_player_exited)

func _on_player_entered(body: Node) -> void:
	if body.is_in_group("player"):
		is_player_near = true
		_show_glow()
		_show_interaction_hint()

func _on_player_exited(body: Node) -> void:
	if body.is_in_group("player"):
		is_player_near = false
		_hide_glow()

func _show_glow() -> void:
	rune_glow.visible = true
	if glow_tween:
		glow_tween.kill()
	
	glow_tween = create_tween()
	glow_tween.set_looped()
	glow_tween.set_parallel(true)
	
	# Pulsar suave
	glow_tween.tween_property(rune_glow, "modulate:a", 0.6, 1.5)
	glow_tween.tween_property(rune_glow, "modulate:a", 0.2, 1.5)
	
	# Leve flutuação
	glow_tween.tween_property(rune_glow, "position:y", -25, 2.0)
	glow_tween.tween_property(rune_glow, "position:y", -15, 2.0)

func _hide_glow() -> void:
	if glow_tween:
		glow_tween.kill()
	
	var fade_tween := create_tween()
	fade_tween.tween_property(rune_glow, "modulate:a", 0.0, 0.5)
	fade_tween.tween_callback(func(): rune_glow.visible = false)

func _show_interaction_hint() -> void:
	GameManager.message_requested.emit("Pressiona [E] para examinar as runas", 2.0)

func _unhandled_input(event: InputEvent) -> void:
	if is_player_near and event.is_action_pressed("interagir"):
		_interact_with_rock()

func _interact_with_rock() -> void:
	var story_text: String = story_texts[story_id % story_texts.size()]
	
	# Efeito visual mais forte ao interagir
	_create_interaction_effect()
	
	# Enviar história para o GameManager
	GameManager.message_requested.emit(story_text, 4.0)
	
	# Sinal para a cena principal
	rock_interacted.emit(story_text)

func _create_interaction_effect() -> void:
	# Efeito de brilho intenso
	var flash_tween := create_tween()
	flash_tween.tween_property(rune_glow, "modulate:a", 1.0, 0.2)
	flash_tween.tween_property(rune_glow, "scale", Vector2(2.5, 2.5), 0.2)
	flash_tween.tween_property(rune_glow, "scale", Vector2(1.5, 1.5), 0.3)
	flash_tween.tween_property(rune_glow, "modulate:a", 0.3, 0.3)
