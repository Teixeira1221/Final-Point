extends CanvasLayer

@export var empty_slot_texture: Texture2D
@export var fist_texture: Texture2D

@onready var health_fill: Panel = $Root/StatusContainer/Bars/HealthBar/HealthFill
@onready var stamina_fill: Panel = $Root/StatusContainer/Bars/StaminaBar/StaminaFill
@onready var health_label: Label = $Root/StatusContainer/Bars/HealthBar/HealthLabel
@onready var stamina_label: Label = $Root/StatusContainer/Bars/StaminaBar/StaminaLabel

@onready var slot_mask: TextureRect = $Root/InventoryContainer/SlotMask
@onready var slot_consumable: TextureRect = $Root/InventoryContainer/SlotConsumable
@onready var slot_potion: TextureRect = $Root/InventoryContainer/SlotPotion
@onready var slot_weapon: TextureRect = $Root/InventoryContainer/SlotWeapon

@onready var boss_hud: Control = $Root/BossHUD
@onready var boss_name_label: Label = $Root/BossHUD/BossName
@onready var boss_bar_fill: ColorRect = $Root/BossHUD/BossBar/BossBarFill
@onready var message_panel: Panel = $Root/MessageBanner
@onready var message_label: Label = $Root/MessageBanner/MessageLabel
@onready var inventory_container: Control = $Root/InventoryContainer

var _health_full_width: float = 200.0
var _stamina_full_width: float = 200.0
var _boss_bar_full_width: float = 440.0

var _current_slot: String = "weapon"
var _slot_backgrounds: Dictionary = {}

var _message_tween: Tween
var _inventory_open: bool = false
var _lbl_stat_points: Label = null
var force_hidden: bool = false


func _ready() -> void:
	add_to_group("HUD")
	process_mode = Node.PROCESS_MODE_ALWAYS
	boss_hud.visible = false
	message_panel.visible = false
	message_panel.modulate.a = 0.0

	_create_slot_backgrounds()
	_connect_game_manager()
	_refresh_all_slots_from_game_state()
	_update_selected_slot_visual()
	inventory_container.visible = false
	_inventory_open = false
	_create_points_label()
	call_deferred("_capture_bar_sizes_and_visibility")
	_sync_player_stats_if_any()


func _capture_bar_sizes_and_visibility() -> void:
	## Sizes are often 0 in _ready() before the first layout pass — bars would stay invisible.
	_health_full_width = maxf(health_fill.size.x, 1.0)
	_stamina_full_width = maxf(stamina_fill.size.x, 1.0)
	_boss_bar_full_width = maxf(boss_bar_fill.size.x, 1.0)
	if _health_full_width <= 1.0:
		_health_full_width = 200.0
	if _stamina_full_width <= 1.0:
		_stamina_full_width = 200.0
	if _boss_bar_full_width <= 1.0:
		_boss_bar_full_width = 440.0
	_update_visibility()
	## Re-apply ratios so fills get non-zero width after we know the full widths.
	var p := GameManager.get_player_node()
	if p and "health" in p and "max_health" in p and p.max_health > 0.0:
		_on_health_changed(p.health, p.max_health)
	if p and "stamina" in p and "max_stamina" in p and p.max_stamina > 0.0:
		_on_stamina_changed(p.stamina, p.max_stamina)


func _connect_game_manager() -> void:
	GameManager.health_changed.connect(_on_health_changed)
	GameManager.stamina_changed.connect(_on_stamina_changed)
	GameManager.boss_bar_changed.connect(_on_boss_bar_changed)
	GameManager.message_requested.connect(_show_message)
	GameManager.inventory_updated.connect(_refresh_all_slots_from_game_state)
	GameManager.stat_points_changed.connect(_on_stat_points_changed)


func _create_points_label() -> void:
	_lbl_stat_points = Label.new()
	_lbl_stat_points.add_theme_color_override("font_color", Color(0.95, 0.80, 0.20))
	_lbl_stat_points.add_theme_font_size_override("font_size", 16)
	_lbl_stat_points.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	_lbl_stat_points.anchor_left = 1.0
	_lbl_stat_points.anchor_right = 1.0
	_lbl_stat_points.anchor_top = 0.0
	_lbl_stat_points.anchor_bottom = 0.0
	_lbl_stat_points.offset_left = -180.0
	_lbl_stat_points.offset_right = -10.0
	_lbl_stat_points.offset_top = 10.0
	_lbl_stat_points.offset_bottom = 36.0
	_lbl_stat_points.mouse_filter = Control.MOUSE_FILTER_IGNORE
	get_node("Root").add_child(_lbl_stat_points)
	_on_stat_points_changed(GameManager.stat_points)


func _on_stat_points_changed(pts: int) -> void:
	if _lbl_stat_points == null:
		return
	_lbl_stat_points.visible = pts > 0
	_lbl_stat_points.text = "Pontos: %d" % pts


func _sync_player_stats_if_any() -> void:
	await get_tree().process_frame
	var p := GameManager.get_player_node()
	if p and "health" in p and "max_health" in p:
		_on_health_changed(p.health, p.max_health)
	if p and "stamina" in p and "max_stamina" in p:
		_on_stamina_changed(p.stamina, p.max_stamina)


func _process(_delta: float) -> void:
	_update_visibility()


func _unhandled_input(event: InputEvent) -> void:
	if not visible:
		return

	if event.is_action_pressed("toggle_inventory"):
		_toggle_inventory()
		get_viewport().set_input_as_handled()
		return

	if not _inventory_open:
		return

	if event.is_action_pressed("ui_left"):
		_move_selection("left")
	elif event.is_action_pressed("ui_right"):
		_move_selection("right")
	elif event.is_action_pressed("ui_up"):
		_move_selection("up")
	elif event.is_action_pressed("ui_down"):
		_move_selection("down")
	elif event.is_action_pressed("use_item"):
		GameManager.use_selected_inventory_slot(_current_slot)


func _toggle_inventory() -> void:
	_inventory_open = not _inventory_open
	inventory_container.visible = _inventory_open
	var title: Label = inventory_container.get_node_or_null("InventoryTitle") as Label
	if title:
		if _inventory_open:
			title.text = "INVENTORY  [F] Fechar  |  [Q] Usar slot"
		else:
			title.text = "INVENTORY"


func _on_health_changed(current: float, max_h: float) -> void:
	if max_h <= 0.0:
		return
	# Update the maximum width based on max health (base 100 HP = 200px width)
	_health_full_width = 200.0 * (max_h / 100.0)
	# Ensure the health bar background also grows
	var health_bg = health_fill.get_parent() as Panel
	if health_bg:
		health_bg.size.x = _health_full_width
	# Update health label
	health_label.text = "HP: %d/%d" % [int(current), int(max_h)]
	set_health_ratio(current / max_h)


func _on_stamina_changed(current: float, max_s: float) -> void:
	if max_s <= 0.0:
		return
	# Update stamina label
	stamina_label.text = "ST: %d/%d" % [int(current), int(max_s)]
	set_stamina_ratio(current / max_s)


func _on_boss_bar_changed(show_bar: bool, ratio: float, display_name: String) -> void:
	boss_hud.visible = show_bar
	if not show_bar:
		return
	boss_name_label.text = display_name
	if _boss_bar_full_width <= 0.0:
		_boss_bar_full_width = 440.0
	var clamped := clampf(ratio, 0.0, 1.0)
	boss_bar_fill.size.x = _boss_bar_full_width * clamped


func _show_message(text: String, duration: float) -> void:
	if _message_tween:
		_message_tween.kill()
	message_label.text = text
	message_panel.visible = true
	message_panel.modulate.a = 0.0
	_message_tween = create_tween()
	_message_tween.tween_property(message_panel, "modulate:a", 1.0, 0.35)
	_message_tween.tween_interval(duration)
	_message_tween.tween_property(message_panel, "modulate:a", 0.0, 0.5)
	_message_tween.finished.connect(_hide_message_banner, CONNECT_ONE_SHOT)


func _hide_message_banner() -> void:
	message_panel.visible = false


func _refresh_all_slots_from_game_state() -> void:
	_apply_slot_texture(slot_mask, GameManager.slot_item_ids[GameManager.SLOT_MASK])
	_apply_slot_texture(slot_consumable, GameManager.slot_item_ids[GameManager.SLOT_CONSUMABLE])
	_apply_slot_texture(slot_potion, GameManager.slot_item_ids[GameManager.SLOT_POTION])
	var wid: String = GameManager.slot_item_ids[GameManager.SLOT_WEAPON]
	if wid == "":
		set_weapon_texture(fist_texture)
	else:
		_apply_slot_texture(slot_weapon, wid)


func _apply_slot_texture(slot: TextureRect, item_id: String) -> void:
	if item_id == "":
		_set_slot_texture(slot, null)
		return
	var tex: Texture2D = ItemDatabase.icon_texture(item_id)
	_set_slot_texture(slot, tex)


func _update_visibility() -> void:
	var scene_path := ""
	if get_tree().current_scene != null:
		scene_path = get_tree().current_scene.scene_file_path

	var is_menu := scene_path == "res://menu_principal.tscn"
	
	## Esconder só no menu principal e se forçado por cutscenes específicas (como o sacrifício)
	visible = (not is_menu) and (not force_hidden)


func _create_slot_backgrounds() -> void:
	var slots := [
		slot_mask,
		slot_consumable,
		slot_potion,
		slot_weapon
	]
	for slot in slots:
		if slot == null:
			continue
		var bg := ColorRect.new()
		bg.color = Color(0.0, 0.0, 0.0, 0.6)
		bg.set_anchors_preset(Control.PRESET_FULL_RECT)
		bg.mouse_filter = Control.MOUSE_FILTER_IGNORE
		slot.add_child(bg)
		slot.move_child(bg, 0)
		_slot_backgrounds[slot] = bg


func _initialize_slot_textures() -> void:
	set_mask_texture(null)
	set_consumable_texture(null)
	set_potion_texture(null)
	set_weapon_texture(fist_texture)
	_current_slot = "weapon"


func set_health_ratio(ratio: float) -> void:
	if _health_full_width <= 0.0:
		_health_full_width = 200.0
	var clamped := clampf(ratio, 0.0, 1.0)
	var target_width := _health_full_width * clamped
	# Smooth animation with tween
	var tween := create_tween()
	tween.set_ease(Tween.EASE_OUT)
	tween.set_trans(Tween.TRANS_CUBIC)
	tween.tween_property(health_fill, "size:x", target_width, 0.3)


func set_stamina_ratio(ratio: float) -> void:
	if _stamina_full_width <= 0.0:
		_stamina_full_width = 200.0
	var clamped := clampf(ratio, 0.0, 1.0)
	var target_width := _stamina_full_width * clamped
	# Smooth animation with tween
	var tween := create_tween()
	tween.set_ease(Tween.EASE_OUT)
	tween.set_trans(Tween.TRANS_CUBIC)
	tween.tween_property(stamina_fill, "size:x", target_width, 0.3)


func clear_slots() -> void:
	_set_slot_texture(slot_mask, null)
	_set_slot_texture(slot_consumable, null)
	_set_slot_texture(slot_potion, null)
	_set_slot_texture(slot_weapon, null)


func set_mask_texture(texture: Texture2D) -> void:
	_set_slot_texture(slot_mask, texture)


func set_consumable_texture(texture: Texture2D) -> void:
	_set_slot_texture(slot_consumable, texture)


func set_potion_texture(texture: Texture2D) -> void:
	_set_slot_texture(slot_potion, texture)


func set_weapon_texture(texture: Texture2D) -> void:
	_set_slot_texture(slot_weapon, texture)


func _set_slot_texture(slot: TextureRect, texture: Texture2D) -> void:
	if texture == null:
		slot.texture = empty_slot_texture
	else:
		slot.texture = texture


func _move_selection(direction: String) -> void:
	match _current_slot:
		"weapon":
			if direction == "left":
				_set_current_slot("mask")
			elif direction == "up":
				_set_current_slot("consumable")
			elif direction == "down":
				_set_current_slot("potion")
		"mask":
			if direction == "right":
				_set_current_slot("weapon")
			elif direction == "up":
				_set_current_slot("consumable")
			elif direction == "down":
				_set_current_slot("potion")
		"consumable":
			if direction == "down":
				_set_current_slot("potion")
			elif direction == "right":
				_set_current_slot("weapon")
			elif direction == "left":
				_set_current_slot("mask")
		"potion":
			if direction == "up":
				_set_current_slot("consumable")
			elif direction == "right":
				_set_current_slot("weapon")
			elif direction == "left":
				_set_current_slot("mask")


func _set_current_slot(slot_name: String) -> void:
	if _current_slot == slot_name:
		return
	_current_slot = slot_name
	_update_selected_slot_visual()


func _update_selected_slot_visual() -> void:
	var slots := {
		"mask": slot_mask,
		"consumable": slot_consumable,
		"potion": slot_potion,
		"weapon": slot_weapon
	}

	for name in slots.keys():
		var slot: TextureRect = slots[name]
		if slot == null or not _slot_backgrounds.has(slot):
			continue
		var bg: ColorRect = _slot_backgrounds[slot]
		if name == _current_slot:
			bg.color = Color(1.0, 1.0, 0.0, 0.8)
		else:
			bg.color = Color(0.0, 0.0, 0.0, 0.6)
