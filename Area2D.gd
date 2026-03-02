extends Area2D

func _on_body_entered(body):
	print("Algo entrou na porta")
	get_tree().change_scene_to_file("res://Cenas/inicio_contextual.tscn")
