extends CharacterBody2D

@export var speed = 150.0
@export var jump_velocity = 300.0

@onready var animation: AnimationPlayer = $AnimationPlayer
@onready var sprite: Sprite2D = $Sprite2D

# Get the gravity from the project settings to be synced with RigidBody nodes.
var gravity = ProjectSettings.get_setting("physics/2d/default_gravity")
var direction: float
var attacking := false


func _process(delta):
	animate()
	fliph()


func _physics_process(delta):
	gravidade(delta)
	mover()


func _input(event: InputEvent):
	if Input.is_action_just_pressed("jump") and is_on_floor() and not attacking:
		jump()

	if Input.is_action_just_pressed("attack") and not attacking:
		attack()

	direction = Input.get_axis("esquerda", "direita")


func mover():
	if attacking:
		velocity.x = 0
	else:
		velocity.x = direction * speed
	move_and_slide()


func gravidade(delta: float):
	if not is_on_floor():
		velocity.y += gravity * delta


func jump():
	velocity.y = -jump_velocity


func attack():
	attacking = true
	velocity.x = 0
	animation.stop()
	animation.play("ataque")


func fliph():
	if velocity.x > 0:
		sprite.flip_h = false
	if velocity.x < 0:
		sprite.flip_h = true


func animate():
	if attacking:
		if animation.current_animation != "ataque":
			animation.play("ataque")
		return

	if velocity.y != 0 and not is_on_floor():
		animation.play("salto")
		return

	if velocity.x != 0:
		animation.play("andar")
		return

	animation.play("pisca")


# ⚠️ Conecte o sinal animation_finished do AnimationPlayer
func _on_animation_player_animation_finished(anim_name):
	if anim_name == "ataque":
		attacking = false
		
