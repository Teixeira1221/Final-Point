extends Node2D

@onready var player = $player
@onready var bedside: Area2D = get_node_or_null("BedsideTablePickup") as Area2D

var sword_message_active: bool = false
var sword_message_id: String = ""


func _ready() -> void:
	if GameManager.last_scene == "CasadoA":
		player.global_position = $SpawnFromCasa.global_position
	_update_bedside()


func _process(_delta: float) -> void:
	_update_bedside()


func _update_bedside() -> void:
	if bedside == null or not is_instance_valid(bedside):
		return
	
	var has_sword: bool = GameManager.has_item(ItemDatabase.SWORD)
	var on: bool = not has_sword or GameManager.nightstand_potion_available()
	
	# Mostrar mensagem para apanhar espada se não tiver espada e estiver perto
	if not has_sword and bedside.monitoring:
		if not sword_message_active:
			# Verificar se o jogador está perto
			var player_near = _is_player_near_bedside()
			if player_near:
				_show_sword_message()
			else:
				_hide_sword_message()
	else:
		# Esconder mensagem se tiver espada
		_hide_sword_message()
	
	bedside.visible = on
	bedside.monitoring = on
	bedside.monitorable = on

func _is_player_near_bedside() -> bool:
	if not player or not bedside:
		return false
	var distance = player.global_position.distance_to(bedside.global_position)
	return distance < 50.0  # Distância razoável para interagir

func _show_sword_message() -> void:
	if not sword_message_active:
		GameManager.message_requested.emit("[E] para apanhar espada", 999.0)
		sword_message_active = true

func _hide_sword_message() -> void:
	if sword_message_active:
		# Esconder mensagem (simulado - o sistema de mensagens não tem hide direto)
		# Na prática, a mensagem desaparece quando o jogador apanha a espada
		sword_message_active = false
		sword_message_id = ""
