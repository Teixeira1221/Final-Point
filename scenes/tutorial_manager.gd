extends Node

## Sistema de Tutoriais - Exibe textos no centro superior do ecrã

signal tutorial_completed(tutorial_id: String)
signal tutorial_started(tutorial_id: String)

# Configurações do tutorial
var tutorial_duration: float = 4.0
var fade_duration: float = 0.5
var current_tutorial: String = ""
var tutorial_queue: Array[String] = []

@onready var tutorial_label: Label
@onready var tutorial_panel: Panel
var fade_tween: Tween

# Tutoriais disponíveis
var tutorials: Dictionary = {
	"welcome": {
		"title": "Bem-vindo ao Final Point",
		"text": "Usa as setas para mover, Espaço para saltar",
		"duration": 5.0
	},
	"first_attack": {
		"title": "Combate",
		"text": "Pressiona [Click Esquerdo] para atacar",
		"duration": 4.0
	},
	"dodge": {
		"title": "Esquiva",
		"text": "Pressiona [Shift] para esquivar - consome stamina",
		"duration": 4.0
	},
	"inventory": {
		"title": "Inventário",
		"text": "Pressiona [F] para abrir/fechar o inventário",
		"duration": 3.5
	},
	"health": {
		"title": "Vida",
		"text": "Cura-te usando poções no inventário",
		"duration": 3.0
	},
	"sword": {
		"title": "Nova Arma!",
		"text": "Espada equipada - mais dano em combate",
		"duration": 3.5
	},
	"boss_approach": {
		"title": "Boss à vista",
		"text": "Prepara-te para um combate desafiador",
		"duration": 4.0
	},
	"stat_points": {
		"title": "Pontos de Habilidade",
		"text": "Usa pontos para melhorar as tuas estatísticas",
		"duration": 4.0
	}
}

func _ready() -> void:
	# Aguardar um frame para garantir que a cena está pronta
	await get_tree().process_frame
	_create_tutorial_ui()
	hide_tutorial()

func _create_tutorial_ui() -> void:
	# Criar painel principal
	tutorial_panel = Panel.new()
	tutorial_panel.name = "TutorialPanel"
	tutorial_panel.set_anchors_and_offsets_preset(Control.PRESET_TOP_WIDE)
	tutorial_panel.offset_top = 80
	tutorial_panel.offset_bottom = 140
	tutorial_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	
	# Estilo do painel
	var style := StyleBoxFlat.new()
	style.bg_color = Color(0.1, 0.1, 0.2, 0.9)
	style.border_color = Color(0.3, 0.5, 0.8, 1.0)
	style.border_width_left = 2
	style.border_width_right = 2
	style.border_width_top = 2
	style.border_width_bottom = 2
	style.corner_radius_top_left = 8
	style.corner_radius_top_right = 8
	style.corner_radius_bottom_left = 8
	style.corner_radius_bottom_right = 8
	tutorial_panel.add_theme_stylebox_override("panel", style)
	
	# Criar container para título e texto
	var container := VBoxContainer.new()
	container.name = "Container"
	container.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	container.offset_left = 20
	container.offset_right = -20
	container.offset_top = 10
	container.offset_bottom = -10
	container.add_theme_constant_override("separation", 8)
	tutorial_panel.add_child(container)
	
	# Label do título
	var title_label := Label.new()
	title_label.name = "TitleLabel"
	title_label.add_theme_color_override("font_color", Color(0.8, 0.9, 1.0, 1.0))
	title_label.add_theme_font_size_override("font_size", 18)
	title_label.add_theme_constant_override("outline_size", 1)
	title_label.add_theme_color_override("font_outline_color", Color(0.0, 0.0, 0.0, 0.8))
	title_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	container.add_child(title_label)
	
	# Label do texto do tutorial
	tutorial_label = Label.new()
	tutorial_label.name = "TextLabel"
	tutorial_label.add_theme_color_override("font_color", Color(1.0, 1.0, 1.0, 1.0))
	tutorial_label.add_theme_font_size_override("font_size", 14)
	tutorial_label.add_theme_constant_override("outline_size", 1)
	tutorial_label.add_theme_color_override("font_outline_color", Color(0.0, 0.0, 0.0, 0.8))
	tutorial_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	tutorial_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	tutorial_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	container.add_child(tutorial_label)
	
	# Adicionar à cena principal
	get_tree().current_scene.add_child(tutorial_panel)

func show_tutorial(tutorial_id: String) -> void:
	if not tutorials.has(tutorial_id):
		print("Tutorial não encontrado: ", tutorial_id)
		return
	
	# Verificar se os nós existem antes de usar
	if not tutorial_panel or not tutorial_label:
		print("Erro: Tutorial UI não está disponível")
		return
	
	var tutorial_data = tutorials[tutorial_id]
	current_tutorial = tutorial_id
	
	# Atualizar texto com verificação de segurança
	if tutorial_label and tutorial_label.get_node_or_null("../TitleLabel"):
		tutorial_label.text = tutorial_data.text
		tutorial_label.get_node("../TitleLabel").text = tutorial_data.title
	
	# Mostrar painel com animação
	_show_tutorial_with_animation()
	
	# Emitir sinal
	tutorial_started.emit(tutorial_id)
	
	# Esconder após duração
	var duration = tutorial_data.get("duration", tutorial_duration)
	await get_tree().create_timer(duration).timeout
	if tutorial_panel:  # Verificação adicional
		hide_tutorial()
		tutorial_completed.emit(tutorial_id)

func _show_tutorial_with_animation() -> void:
	if not tutorial_panel:
		return
	
	tutorial_panel.modulate.a = 0.0
	tutorial_panel.visible = true
	
	if fade_tween:
		fade_tween.kill()
	
	fade_tween = create_tween()
	fade_tween.set_ease(Tween.EASE_OUT)
	fade_tween.set_trans(Tween.TRANS_CUBIC)
	fade_tween.tween_property(tutorial_panel, "modulate:a", 1.0, fade_duration)

func hide_tutorial() -> void:
	if not tutorial_panel:
		return
	
	if fade_tween:
		fade_tween.kill()
	
	fade_tween = create_tween()
	fade_tween.set_ease(Tween.EASE_IN)
	fade_tween.set_trans(Tween.TRANS_CUBIC)
	fade_tween.tween_property(tutorial_panel, "modulate:a", 0.0, fade_duration)
	fade_tween.tween_callback(func(): 
		if tutorial_panel and is_instance_valid(tutorial_panel):
			tutorial_panel.visible = false
	)

func queue_tutorial(tutorial_id: String) -> void:
	tutorial_queue.append(tutorial_id)
	if not tutorial_panel.visible:
		_process_next_tutorial()

func _process_next_tutorial() -> void:
	if tutorial_queue.is_empty():
		return
	
	var next_tutorial = tutorial_queue.pop_front()
	show_tutorial(next_tutorial)

# Funções de conveniência para tutoriais específicos
func show_welcome() -> void:
	show_tutorial("welcome")

func show_first_attack() -> void:
	show_tutorial("first_attack")

func show_dodge() -> void:
	show_tutorial("dodge")

func show_inventory() -> void:
	show_tutorial("inventory")

func show_health_tutorial() -> void:
	show_tutorial("health")

func show_sword_tutorial() -> void:
	show_tutorial("sword")

func show_boss_warning() -> void:
	show_tutorial("boss_approach")

func show_stat_points_tutorial() -> void:
	show_tutorial("stat_points")

# Verificar se tutorial já foi mostrado (persistência)
func has_seen_tutorial(tutorial_id: String) -> bool:
	return GameManager.get_seen_tutorials().has(tutorial_id)

func mark_tutorial_seen(tutorial_id: String) -> void:
	GameManager.add_seen_tutorial(tutorial_id)

# Mostrar tutorial apenas se não tiver sido visto
func show_tutorial_once(tutorial_id: String) -> void:
	if not has_seen_tutorial(tutorial_id):
		show_tutorial(tutorial_id)
		mark_tutorial_seen(tutorial_id)
