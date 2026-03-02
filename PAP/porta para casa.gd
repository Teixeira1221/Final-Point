extends Area2D

func _on_body_entered(body):
	if body.name == "player":
		print("Voltando para casa")
		GameManager.last_scene = "fora de casa"
		call_deferred("go_to_scene")

func go_to_scene():
	get_tree().change_scene_to_file("res://sala.tscn")
