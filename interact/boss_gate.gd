extends Area2D


func _ready() -> void:
	body_entered.connect(_on_body_entered)


func _on_body_entered(body: Node) -> void:
	if body.is_in_group("player"):
		GameManager.set_checkpoint("res://fora de casa.tscn", "SpawnBeforeBoss")
		if GameManager.boss_a_defeated:
			Transition.fade_to_scene("res://BATTLE A.tscn")
			return
		GameManager.last_scene = "fora de casa"
		Transition.fade_to_scene("res://BATTLE A.tscn")
