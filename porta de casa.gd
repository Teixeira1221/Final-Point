extends Area2D

func _on_body_entered(body):
	if body.name == "player":
		GameManager.last_scene = "sala"
		Transition.fade_to_scene("res://fora de casa.tscn")
