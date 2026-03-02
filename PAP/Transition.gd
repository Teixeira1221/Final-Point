extends CanvasLayer

@onready var rect = $ColorRect

func fade_to_scene(target_scene: String):
	rect.modulate.a = 0
	rect.show()
	
	var tween = create_tween()
	tween.tween_property(rect, "modulate:a", 1.0, 0.4)
	
	await tween.finished
	
	get_tree().change_scene_to_file(target_scene)
	
	var tween2 = create_tween()
	tween2.tween_property(rect, "modulate:a", 0.0, 0.4)
