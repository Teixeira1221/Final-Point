extends Area2D

func _on_body_entered(body):
	if body.name == "player":
		GameManager.last_scene = "sala"
		get_tree().change_scene_to_file("res://fora de casa.tscn")
