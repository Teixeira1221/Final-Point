extends Node

## Gerenciador de música do jogo
## Controla música de fundo e música de boss fight

signal music_changed(track_name: String)

var _current_player: AudioStreamPlayer
var _boss_player: AudioStreamPlayer
var _is_boss_music: bool = false

func _ready() -> void:
	add_to_group("music_manager")
	
	# Player para música normal
	_current_player = AudioStreamPlayer.new()
	_current_player.name = "BackgroundMusic"
	add_child(_current_player)
	
	# Player para música de boss
	_boss_player = AudioStreamPlayer.new()
	_boss_player.name = "BossMusic"
	add_child(_boss_player)

	# Ligar ao sinal do GameManager para detectar quando voltamos à exploração normal
	GameManager.game_state_changed.connect(_on_game_state_changed)

	# Timer periódico para garantir que a música principal toca nos momentos calmos
	var silence_timer = Timer.new()
	silence_timer.name = "SilenceTimer"
	silence_timer.wait_time = 1.5
	silence_timer.autostart = true
	add_child(silence_timer)
	silence_timer.timeout.connect(_check_and_play_ambient_music)

## Toca música de fundo em loop
func play_background_music(music_path: String) -> void:
	if _current_player.stream == null or _current_player.stream.resource_path != music_path or not _current_player.playing:
		var stream = load(music_path) as AudioStream
		if stream:
			_current_player.stream = stream
			_current_player.volume_db = -10.0  # Volume baixo para não incomodar
			_current_player.play()
			music_changed.emit("background")
			print("Playing background music: ", music_path)

## Toca música de boss fight
func play_boss_music(music_path: String) -> void:
	var stream = load(music_path) as AudioStream
	if stream:
		if stream is AudioStreamMP3:
			stream.loop = true
		elif stream is AudioStreamOggVorbis:
			stream.loop = true
		# Sempre parar música normal quando começar boss fight
		_current_player.stop()
		
		# Se a música de boss já está a tocar a mesma faixa, não reiniciar
		if _boss_player.playing and _boss_player.stream != null and _boss_player.stream.resource_path == music_path:
			_is_boss_music = true
			print("Boss music already playing, not restarting: ", music_path)
			return
		
		# Tocar música de boss
		_boss_player.stream = stream
		_boss_player.volume_db = -5.0  # Volume mais alto para boss fight
		_boss_player.play()
		_is_boss_music = true
		music_changed.emit("boss")
		print("Playing boss music: ", music_path)

## Volta para música de fundo normal
func resume_background_music() -> void:
	if _is_boss_music:
		_boss_player.stop()
		_is_boss_music = false
		if _current_player.stream:
			_current_player.play()
			music_changed.emit("background")
			print("Resumed background music")

## Save music state
func save_music_state() -> Dictionary:
	return {
		"is_boss_music": _is_boss_music,
		"current_music_path": _current_player.stream.resource_path if _current_player.stream else "",
		"boss_music_path": _boss_player.stream.resource_path if _boss_player.stream else "",
		"is_current_playing": _current_player.playing,
		"is_boss_playing": _boss_player.playing
	}

## Load music state
func load_music_state(state: Dictionary) -> void:
	if state.is_empty():
		return
	
	_is_boss_music = state.get("is_boss_music", false)
	var current_path = state.get("current_music_path", "")
	var boss_path = state.get("boss_music_path", "")
	var was_current_playing = state.get("is_current_playing", false)
	var was_boss_playing = state.get("is_boss_playing", false)
	
	print("Loading music state - is_boss_music:", _is_boss_music, "was_current_playing:", was_current_playing)
	
	# Don't auto-resume any music after loading - prevent unwanted music
	# Only load streams but don't play them automatically
	if current_path != "":
		var stream = load(current_path) as AudioStream
		if stream:
			_current_player.stream = stream
			print("Loaded background music stream but not playing")
	
	if boss_path != "":
		var stream = load(boss_path) as AudioStream
		if stream:
			_boss_player.stream = stream
			print("Loaded boss music stream but not playing")

## Para toda a música
func stop_all_music() -> void:
	_current_player.stop()
	_boss_player.stop()
	_is_boss_music = false

## Ajusta volume da música de fundo
func set_background_volume(volume_db: float) -> void:
	_current_player.volume_db = volume_db

## Ajusta volume da música de boss
func set_boss_volume(volume_db: float) -> void:
	_boss_player.volume_db = volume_db

# Lógica automática para momentos calmos de exploração
func _on_game_state_changed(new_state: int) -> void:
	if new_state == GameManager.GameState.EXPLORATION:
		_check_and_play_ambient_music()

func _check_and_play_ambient_music() -> void:
	# Só atuar se não estivermos a tocar música de boss
	if _is_boss_music:
		return
		
	# Só atuar se o GameManager estiver no estado de exploração normal
	if GameManager.current_game_state != GameManager.GameState.EXPLORATION:
		return
		
	# Verificar em que cena estamos para não incomodar cenas finais ou especiais
	var current_scene = get_tree().current_scene
	if current_scene:
		var scene_path = current_scene.scene_file_path
		# Se for a cena de créditos, vídeo de vitória ou menu principal, ignorar (eles têm controle próprio)
		if scene_path.contains("Ending_Scene") or scene_path.contains("video_ending") or scene_path.contains("ending_scene") or scene_path.contains("menu_principal"):
			return
			
		# Outras cenas que têm a sua própria música ambiente específica (como Zona das Pedras e Caverna)
		if scene_path.contains("rock_area") or scene_path.contains("Rock_Area") or scene_path.contains("cave_entrance") or scene_path.contains("Cave_Entrance"):
			# Deixar a música específica dessas cenas tocar, mas garantir que se estiver parado, retoma a música delas
			if not _current_player.playing:
				if scene_path.contains("rock_area") or scene_path.contains("Rock_Area"):
					play_background_music("res://music/rock_area_theme.ogg")
				elif scene_path.contains("cave_entrance") or scene_path.contains("Cave_Entrance"):
					play_background_music("res://music/cave_entrance_theme.ogg")
			return
			
	# Se a música de fundo principal não estiver a tocar, iniciá-la
	if not _current_player.playing:
		play_background_music("res://music/main_theme.ogg")
