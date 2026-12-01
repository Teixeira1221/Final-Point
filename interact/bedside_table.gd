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
		if not GameManager.has_item(ItemDatabase.SWORD):
			if GameManager.try_grant_sword():
				GameManager.message_requested.emit("Apanhaste a espada.", 2.5)
		elif GameManager.nightstand_potion_available():
			GameManager.grant_nightstand_potion()
			GameManager.message_requested.emit("You found a magic drink in the drawer.", 3.0)
	_refresh_state()


func _on_body_entered(body: Node) -> void:
	if body.is_in_group("player"):
		_player_inside = true


func _on_body_exited(body: Node) -> void:
	if body.is_in_group("player"):
		_player_inside = false


func _refresh_state() -> void:
	var has_sword: bool = GameManager.has_item(ItemDatabase.SWORD)
	var can_take_potion: bool = GameManager.nightstand_potion_available()
	var active: bool = not has_sword or can_take_potion
	visible = active
	monitoring = active
	monitorable = active
	if not active:
		_player_inside = false
