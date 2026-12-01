extends Area2D

func _on_body_entered(body: Node) -> void:
	if body.name == "player":
		GameManager.last_scene = "CasadoA"
		Transition.fade_to_scene("res://fora de casa.tscn")
