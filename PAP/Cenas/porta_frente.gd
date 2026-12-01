extends Area2D

func _on_body_entered(body):
	if body.name == "player":
		GameManager.last_scene = "quarto"
		Transition.fade_to_scene("res://sala.tscn")
