extends Area2D

func _on_body_entered(body: Node) -> void:
	if body.name == "player":
		GameManager.last_scene = "quartodoA"
		Transition.fade_to_scene("res://CasadoA.tscn")
