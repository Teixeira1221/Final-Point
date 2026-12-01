extends CanvasLayer

var rect: ColorRect

func _ready():
	layer = 100

	rect = ColorRect.new()
	rect.color = Color(0, 0, 0, 1)
	rect.set_anchors_preset(Control.PRESET_FULL_RECT)
	rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(rect)

	_fade_in()

func _fade_in():
	rect.modulate.a = 1.0
	var tween = create_tween()
	tween.tween_property(rect, "modulate:a", 0.0, 0.6)

func fade_to_scene(caminho_cena: String, force: bool = false) -> void:
	if not force and GameManager.blocks_voluntary_scene_change():
		GameManager.message_requested.emit("Não podes sair durante o combate!", 2.5)
		return
	rect.modulate.a = 0.0
	var tween = create_tween()
	tween.tween_property(rect, "modulate:a", 1.0, 0.5)
	await tween.finished
	get_tree().change_scene_to_file(caminho_cena)
	var tween2 = create_tween()
	tween2.tween_property(rect, "modulate:a", 0.0, 0.6)

func change_scene_from_black(caminho_cena: String, force: bool = false) -> void:
	if not force and GameManager.blocks_voluntary_scene_change():
		GameManager.message_requested.emit("Não podes sair durante o combate!", 2.5)
		return
	rect.modulate.a = 1.0
	get_tree().change_scene_to_file(caminho_cena)
	var tween = create_tween()
	tween.tween_property(rect, "modulate:a", 0.0, 0.6)
