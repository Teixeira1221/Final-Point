extends Node

## Persistent run state for Final Point (boss slice, inventory, checkpoints, stats).

signal health_changed(current: float, max_health: float)
signal stamina_changed(current: float, max_stamina: float)
signal inventory_updated
signal boss_bar_changed(visible: bool, ratio: float, display_name: String)
signal message_requested(text: String, duration: float)
signal stat_points_changed(points: int)
signal game_state_changed(new_state: GameState)

enum GameState { EXPLORATION, COMBAT, CUTSCENE, TRANSITION }

var current_game_state: GameState = GameState.EXPLORATION

## Game State Management
func set_game_state(new_state: GameState) -> void:
	if current_game_state != new_state:
		current_game_state = new_state
		game_state_changed.emit(new_state)
		print("Game state changed to: ", new_state)

func is_in_combat() -> bool:
	return current_game_state == GameState.COMBAT

func is_in_exploration() -> bool:
	return current_game_state == GameState.EXPLORATION

func is_in_cutscene() -> bool:
	return current_game_state == GameState.CUTSCENE

func is_in_transition() -> bool:
	return current_game_state == GameState.TRANSITION


func blocks_voluntary_scene_change() -> bool:
	return in_boss_arena or current_game_state == GameState.COMBAT

const SLOT_MASK := 0
const SLOT_CONSUMABLE := 1
const SLOT_POTION := 2
const SLOT_WEAPON := 3
const SLOT_COUNT := 4

var last_scene: String = ""

var death_count: int = 0
var boss_a_defeated: bool = false
var boss_t_defeated: bool = false
var boss_virgula_defeated: bool = false

var checkpoint_scene_path: String = "res://CasadoA.tscn"
var checkpoint_spawn_node_name: String = "SpawnBossDeath"
var unlocked_checkpoints: Array = [] # Array of Dictionaries {name, scene, node}

var in_boss_arena: bool = false
var _pending_death_message: String = ""

var slot_item_ids: Array[String] = ["", "", "", ""]

var potion_taken_from_nightstand: bool = false

var stat_points: int = 0
var stat_vida: int = 0
var stat_forca: int = 0

var final_choice: String = "" # "feliz" se o ritual for feito

## Story Papers System
var collected_papers: Array[String] = []

func mark_paper_collected(paper_id: String) -> void:
	if paper_id not in collected_papers:
		collected_papers.append(paper_id)
		print("Paper collected: ", paper_id)
		save_game() # Auto-save ao apanhar papéis da história!

func is_paper_collected(paper_id: String) -> bool:
	return paper_id in collected_papers

func get_collected_papers_count() -> int:
	return collected_papers.size()

func reset_run_state_for_new_game() -> void:
	death_count = 0
	boss_a_defeated = false
	boss_t_defeated = false
	boss_virgula_defeated = false
	slot_item_ids = ["", "", "", ""]
	potion_taken_from_nightstand = false
	in_boss_arena = false
	_pending_death_message = ""
	checkpoint_scene_path = "res://CasadoA.tscn"
	checkpoint_spawn_node_name = "SpawnBossDeath"
	stat_points = 0
	stat_vida = 0
	stat_forca = 0
	unlocked_checkpoints = []
	collected_papers = []
	final_choice = ""
	
	# Delete save file so there's no pre-existing save on disk for a new game
	if FileAccess.file_exists("user://savegame.dat"):
		DirAccess.remove_absolute("user://savegame.dat")
		print("Save file deleted for new game start.")
		
	var hud = get_node_or_null("/root/HUD_PAP")
	if hud:
		hud.force_hidden = false
		
	inventory_updated.emit()
	stat_points_changed.emit(stat_points)


func set_checkpoint(scene_path: String, spawn_node_name: String) -> void:
	checkpoint_scene_path = scene_path
	checkpoint_spawn_node_name = spawn_node_name
	_add_to_unlocked_checkpoints(scene_path, spawn_node_name)
	save_game() # Auto-save imediato sempre que um checkpoint é obtido/desbloqueado!

func _add_to_unlocked_checkpoints(scene_path: String, spawn_node_name: String) -> void:
	# Ignorar locais que não são arenas (checkpoints de caneta)
	if scene_path.contains("CasadoA") or scene_path.contains("fora de casa"):
		return
		
	# Determinar nome amigável
	var display_name := "Local Desconhecido"
	if scene_path.contains("CasadoA"): display_name = "Casa do A"
	elif scene_path.contains("fora de casa"): display_name = "Fora de Casa"
	elif scene_path.contains("Forest"): display_name = "Floresta"
	elif scene_path.contains("BATTLE A") or scene_path.contains("battle_arena_a"): display_name = "Arena A"
	elif scene_path.contains("boss_arena_2"): display_name = "Arena T"
	elif scene_path.contains("rock_area"): display_name = "Zona das Pedras"
	elif scene_path.contains("Boss_Arena_Final"): display_name = "Arena Final"
	
	# Verificar se já existe
	for cp in unlocked_checkpoints:
		if cp.scene == scene_path:
			return
	
	unlocked_checkpoints.append({
		"name": display_name,
		"scene": scene_path,
		"node": spawn_node_name
	})
	print("Checkpoint desbloqueado: ", display_name)


func add_stat_points(points: int) -> void:
	stat_points += points
	stat_points_changed.emit(stat_points)


func invest_vida(amount: int) -> void:
	if stat_points < amount:
		return
	stat_points -= amount
	stat_vida += amount
	stat_points_changed.emit(stat_points)
	var p := get_player_node()
	if p and p.has_method("apply_stat_bonus"):
		p.apply_stat_bonus()


func invest_forca(amount: int) -> void:
	if stat_points < amount:
		return
	stat_points -= amount
	stat_forca += amount
	stat_points_changed.emit(stat_points)


func get_forca_bonus() -> int:
	return stat_forca * 2


func has_save() -> bool:
	return FileAccess.file_exists("user://savegame.dat")


func save_game() -> void:
	var cfg := ConfigFile.new()
	cfg.set_value("checkpoint", "scene_path", checkpoint_scene_path)
	cfg.set_value("checkpoint", "spawn_node", checkpoint_spawn_node_name)
	cfg.set_value("progress", "boss_a_defeated", boss_a_defeated)
	cfg.set_value("progress", "boss_t_defeated", boss_t_defeated)
	cfg.set_value("progress", "boss_virgula_defeated", boss_virgula_defeated)
	cfg.set_value("progress", "death_count", death_count)
	cfg.set_value("progress", "potion_taken", potion_taken_from_nightstand)
	cfg.set_value("inventory", "slots", slot_item_ids)
	cfg.set_value("stats", "points", stat_points)
	cfg.set_value("stats", "vida", stat_vida)
	cfg.set_value("stats", "forca", stat_forca)
	cfg.set_value("checkpoints", "unlocked", unlocked_checkpoints)
	
	# Save music state
	var music_manager = get_node_or_null("/root/MusicManager")
	if music_manager and music_manager.has_method("save_music_state"):
		var music_state = music_manager.save_music_state()
		cfg.set_value("music", "state", music_state)
	
	cfg.save("user://savegame.dat")


func load_game() -> bool:
	var cfg := ConfigFile.new()
	if cfg.load("user://savegame.dat") != OK:
		return false
	checkpoint_scene_path = cfg.get_value("checkpoint", "scene_path", "res://CasadoA.tscn")
	checkpoint_spawn_node_name = cfg.get_value("checkpoint", "spawn_node", "SpawnBossDeath")
	boss_a_defeated = cfg.get_value("progress", "boss_a_defeated", false)
	boss_t_defeated = cfg.get_value("progress", "boss_t_defeated", false)
	boss_virgula_defeated = cfg.get_value("progress", "boss_virgula_defeated", false)
	death_count = cfg.get_value("progress", "death_count", 0)
	potion_taken_from_nightstand = cfg.get_value("progress", "potion_taken", false)
	var saved_slots: Array = cfg.get_value("inventory", "slots", ["", "", "", ""])
	slot_item_ids = ["", "", "", ""]
	for i in mini(saved_slots.size(), SLOT_COUNT):
		slot_item_ids[i] = saved_slots[i]
	stat_points = cfg.get_value("stats", "points", 0)
	stat_vida = cfg.get_value("stats", "vida", 0)
	stat_forca = cfg.get_value("stats", "forca", 0)
	var loaded_cp = cfg.get_value("checkpoints", "unlocked", [])
	
	# Filtrar para remover locais indesejados
	unlocked_checkpoints = []
	for cp in loaded_cp:
		if not (cp.scene.contains("CasadoA") or cp.scene.contains("fora de casa")):
			unlocked_checkpoints.append(cp)
	
	# Migration: Garantir que locais importantes estão na lista baseados no progresso
	if boss_a_defeated:
		_add_to_unlocked_checkpoints("res://BATTLE A.tscn", "SpawnSavePoint")
	if boss_t_defeated:
		_add_to_unlocked_checkpoints("res://scenes/boss_arena_2.tscn", "SpawnSavePoint")
	if boss_virgula_defeated:
		_add_to_unlocked_checkpoints("res://scenes/Boss_Arena_Final_Fake.tscn", "SavePoint")
	
	# Adicionar o checkpoint atual também (se for uma arena)
	_add_to_unlocked_checkpoints(checkpoint_scene_path, checkpoint_spawn_node_name)
	
	inventory_updated.emit()
	stat_points_changed.emit(stat_points)
	
	# Load music state
	var music_manager = get_node_or_null("/root/MusicManager")
	if music_manager and music_manager.has_method("load_music_state"):
		var music_state = cfg.get_value("music", "state", {})
		music_manager.load_music_state(music_state)
	
	return true


func nightstand_potion_available() -> bool:
	return death_count >= 3 and not potion_taken_from_nightstand


func has_sword_equipped() -> bool:
	var wid: String = slot_item_ids[SLOT_WEAPON]
	return wid == ItemDatabase.SWORD or wid == ItemDatabase.LEGACY_FIRE_CHAINS


func has_item(item_id: String) -> bool:
	for id in slot_item_ids:
		if item_id == ItemDatabase.SWORD and id == ItemDatabase.LEGACY_FIRE_CHAINS:
			return true
		if id == item_id:
			return true
	return false


func armor_damage_bonus() -> int:
	if slot_item_ids[SLOT_MASK] == ItemDatabase.SKULL_ARMOR:
		return 8
	return 0


func get_player_attack_damage_for_boss() -> int:
	if not has_sword_equipped():
		return 0
	return 12 + armor_damage_bonus() + get_forca_bonus()


func get_player_attack_damage_default() -> int:
	var d := 8
	if has_sword_equipped():
		d = 12
	d += armor_damage_bonus() + get_forca_bonus()
	return d


func set_slot_item(slot: int, item_id: String) -> void:
	if slot < 0 or slot >= SLOT_COUNT:
		return
	slot_item_ids[slot] = item_id
	inventory_updated.emit()


func swap_slots(a: int, b: int) -> void:
	if a < 0 or a >= SLOT_COUNT or b < 0 or b >= SLOT_COUNT:
		return
	var t: String = slot_item_ids[a]
	slot_item_ids[a] = slot_item_ids[b]
	slot_item_ids[b] = t
	inventory_updated.emit()


func add_item_to_first_empty_slot(item_id: String) -> bool:
	for i in range(SLOT_COUNT):
		if slot_item_ids[i] == "":
			slot_item_ids[i] = item_id
			inventory_updated.emit()
			return true
	return false


func try_grant_sword() -> bool:
	if has_sword_equipped():
		return false
	if slot_item_ids[SLOT_WEAPON] == "":
		slot_item_ids[SLOT_WEAPON] = ItemDatabase.SWORD
	else:
		if not add_item_to_first_empty_slot(ItemDatabase.SWORD):
			return false
	inventory_updated.emit()
	return true


func try_grant_fire_chains() -> bool:
	return try_grant_sword()


func grant_nightstand_potion() -> void:
	if potion_taken_from_nightstand:
		return
	if slot_item_ids[SLOT_POTION] != "":
		return
	slot_item_ids[SLOT_POTION] = ItemDatabase.MAGIC_DRINK
	potion_taken_from_nightstand = true
	inventory_updated.emit()


func use_selected_inventory_slot(slot_name: String) -> void:
	var slot := _slot_name_to_index(slot_name)
	if slot < 0:
		return
	var id: String = slot_item_ids[slot]
	if id == ItemDatabase.MAGIC_DRINK:
		slot_item_ids[slot] = ""
		inventory_updated.emit()
		var p := get_player_node()
		if p and p.has_method("heal_percent"):
			p.heal_percent(0.45)
		message_requested.emit("Restored health.", 2.0)
	elif id == ItemDatabase.SKULL_ARMOR and slot != SLOT_MASK:
		if slot_item_ids[SLOT_MASK] == "":
			slot_item_ids[SLOT_MASK] = id
			slot_item_ids[slot] = ""
			inventory_updated.emit()


func use_potion_slot() -> void:
	if slot_item_ids[SLOT_POTION] == ItemDatabase.MAGIC_DRINK:
		use_selected_inventory_slot("potion")


func _slot_name_to_index(slot_name: String) -> int:
	match slot_name:
		"mask":
			return SLOT_MASK
		"consumable":
			return SLOT_CONSUMABLE
		"potion":
			return SLOT_POTION
		"weapon":
			return SLOT_WEAPON
		_:
			return -1


func get_player_node() -> Node:
	var tree := get_tree()
	if tree == null:
		return null
	var nodes := tree.get_nodes_in_group("player")
	if nodes.is_empty():
		return null
	return nodes[0]


func register_player_death_at_boss(died_without_weapon: bool) -> void:
	death_count += 1
	in_boss_arena = false
	set_game_state(GameState.TRANSITION)
	boss_bar_changed.emit(false, 0.0, "")
	if died_without_weapon:
		_pending_death_message = "Talvez devas procurar algo maior para derrotar o inimigo..."


func flush_pending_death_message() -> void:
	if _pending_death_message.is_empty():
		return
	var msg := _pending_death_message
	_pending_death_message = ""
	message_requested.emit(msg, 5.0)


func notify_boss_health(ratio: float, boss_name: String) -> void:
	boss_bar_changed.emit(true, clampf(ratio, 0.0, 1.0), boss_name)


func hide_boss_bar() -> void:
	boss_bar_changed.emit(false, 0.0, "")


func grant_skull_armor() -> void:
	if slot_item_ids[SLOT_MASK] == ItemDatabase.SKULL_ARMOR:
		return
	if slot_item_ids[SLOT_MASK] == "":
		slot_item_ids[SLOT_MASK] = ItemDatabase.SKULL_ARMOR
	elif not add_item_to_first_empty_slot(ItemDatabase.SKULL_ARMOR):
		return
	inventory_updated.emit()
	message_requested.emit("Cabeça do A obtida.", 2.5)


func _notification(what: int) -> void:
	if what == NOTIFICATION_WM_CLOSE_REQUEST or what == NOTIFICATION_WM_GO_BACK_REQUEST:
		save_game()
		print("Jogo auto-guardado com sucesso ao fechar a janela!")
