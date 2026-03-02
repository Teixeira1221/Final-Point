extends Area2D

func _on_body_entered(body):
	if body.name == "player":
		print("Voltando para o quarto")
		GameManager.last_scene = "sala"
		call_deferred("go_to_scene")

func go_to_scene():
	get_tree().change_scene_to_file("res://Cenas/inicio_contextual.tscn")
