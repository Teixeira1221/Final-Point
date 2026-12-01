extends Node2D

## Cena para reproduzir o vídeo de final de jogo.
## O ficheiro do vídeo deve estar em: res://Final-bom.ogv, res://Final Bom.webm, res://Final bom.ogv ou res://video_fuga.ogv

@onready var video_player: VideoStreamPlayer = $CanvasLayer/AspectRatioContainer/VideoStreamPlayer

func _ready() -> void:
	GameManager.set_game_state(GameManager.GameState.CUTSCENE)
	MusicManager.stop_all_music()
	
	if video_player:
		# Ligar sinal de fim do vídeo
		video_player.finished.connect(_on_video_finished)
		
		var video_path = "res://Final-bom.ogv"
		if GameManager.final_choice == "fuga":
			if FileAccess.file_exists("res://video_fuga.ogv"):
				video_path = "res://video_fuga.ogv"
			elif FileAccess.file_exists("res://video_escape.ogv"):
				video_path = "res://video_escape.ogv"
			else:
				video_path = "res://video_fuga.ogv" # Nome padrão esperado
		else:
			if FileAccess.file_exists("res://Final-bom.ogv"):
				video_path = "res://Final-bom.ogv"
			elif FileAccess.file_exists("res://Final bom.ogv"):
				video_path = "res://Final bom.ogv"
			elif FileAccess.file_exists("res://Final Bom.webm"):
				video_path = "res://Final Bom.webm"
			elif FileAccess.file_exists("res://video_final.ogv"):
				video_path = "res://video_final.ogv"
		
		# Verificar se o ficheiro existe antes de reproduzir
		if FileAccess.file_exists(video_path):
			video_player.stream = load(video_path)
			
			# Procurar áudio separado de alta qualidade (.mp3, .ogg ou .wav) para contornar travamentos de áudio em .ogv
			var base_name = video_path.get_basename()
			var audio_path = ""
			
			# Caso especial para diferenças de hifenização ou espaços ("Final-bom" vs "Final bom")
			var possible_bases = [base_name]
			if base_name.ends_with("Final-bom"):
				possible_bases.append(base_name.replace("Final-bom", "Final bom"))
			elif base_name.ends_with("Final bom"):
				possible_bases.append(base_name.replace("Final bom", "Final-bom"))
			
			for b in possible_bases:
				for ext in [".mp3", ".ogg", ".wav", ".MP3", ".OGG", ".WAV"]:
					if FileAccess.file_exists(b + ext):
						audio_path = b + ext
						break
				if audio_path != "":
					break
			
			var audio_player = get_node_or_null("AudioPlayer")
			if audio_path != "" and audio_player:
				audio_player.stream = load(audio_path)
				video_player.volume_db = -80.0  # Mutar áudio nativo do vídeo
				video_player.play()
				audio_player.play()
				print("Playing video with separate audio track: ", audio_path)
			else:
				video_player.volume_db = 0.0  # Reproduzir áudio nativo
				video_player.play()
				print("Playing video with native audio track: ", video_path)
		else:
			print("❌ Vídeo '", video_path, "' não encontrado! A saltar para os créditos.")
			# Se o vídeo não existir, vai diretamente para os créditos após 2 segundos
			await get_tree().create_timer(2.0).timeout
			_on_video_finished()

func _process(_delta: float) -> void:
	# Permitir saltar o vídeo pressionando ESC (ui_cancel) ou a tecla de interação (E)
	if Input.is_action_just_pressed("ui_cancel") or Input.is_action_just_pressed("interagir"):
		print("Vídeo saltado pelo jogador.")
		_on_video_finished()

func _on_video_finished() -> void:
	# Evitar múltiplas transições se pressionado muitas vezes
	set_process(false)
	var audio_player = get_node_or_null("AudioPlayer")
	if audio_player and audio_player.playing:
		audio_player.stop()
	Transition.fade_to_scene("res://scenes/Ending_Scene.tscn")
