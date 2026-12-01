extends Area2D

var _player_inside: bool = false


func _ready() -> void:
	body_entered.connect(_on_body_entered)
	body_exited.connect(_on_body_exited)
	_refresh_state()


func _physics_process(_delta: float) -> void:
	_refresh_state()
	if not monitoring or not _player_inside:
		return
	if Input.is_action_just_pressed("interagir"):
		if GameManager.try_grant_sword():
			GameManager.message_requested.emit("Apanhaste a espada.", 2.5)
	_refresh_state()


func _on_body_entered(body: Node) -> void:
	if body.is_in_group("player"):
		_player_inside = true


func _on_body_exited(body: Node) -> void:
	if body.is_in_group("player"):
		_player_inside = false


func _refresh_state() -> void:
	var has_weapon: bool = GameManager.has_sword_equipped()
	visible = not has_weapon
	monitoring = not has_weapon
	monitorable = not has_weapon
	if has_weapon:
		_player_inside = false
