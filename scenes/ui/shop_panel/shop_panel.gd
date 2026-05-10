extends Control
class_name ShopPanel

const DEBUG_VERBOSE := false

signal next_wave_requested()

@onready var gold_label: Label = %GoldLabel
@onready var items_container: HBoxContainer = %ItemsContainer
@onready var reroll_button: Button = %RerollButton
@onready var next_wave_button: Button = %NextWaveButton
@onready var delete_cost_label: Label = %DeleteCostLabel
@onready var warehouse_grid: GridContainer = %WarehouseGrid
@onready var player_stats_label: Label = %PlayerStatsLabel
@onready var main_slots_label: Label = %MainSlotsLabel

var shop_item_card_scene: PackedScene = preload("res://scenes/ui/shop_panel/shop_item_card.tscn")
var item_cards: Array = []
var warehouse_slot_buttons: Array[Button] = []

func _ready() -> void:
	reroll_button.pressed.connect(_on_reroll_button_pressed)
	next_wave_button.pressed.connect(_on_next_wave_button_pressed)

	ShopManager.shop_items_generated.connect(_on_shop_items_generated)
	ShopManager.item_purchased.connect(_on_item_purchased)
	ShopManager.shop_rerolled.connect(_on_shop_rerolled)
	ShopManager.purchase_failed.connect(_on_purchase_failed)

	if DataManager.has_signal("run_gold_changed"):
		DataManager.run_gold_changed.connect(_on_gold_changed)
		if DEBUG_VERBOSE:
			print("[ShopPanel] connected run_gold_changed")
	elif DataManager.has_signal("gold_changed"):
		DataManager.gold_changed.connect(_on_gold_changed)
		if DEBUG_VERBOSE:
			print("[ShopPanel] connected gold_changed")
	else:
		printerr("[ShopPanel] DataManager has no gold signal")

	if WarehouseManager.has_signal("warehouse_changed"):
		WarehouseManager.warehouse_changed.connect(_on_warehouse_changed)
	if Global.has_signal("delete_cost_changed"):
		Global.delete_cost_changed.connect(_on_delete_cost_changed)

	visible = false

func show_shop(wave_number: int) -> void:
	if DEBUG_VERBOSE:
		print("[ShopPanel] show_shop wave=%d" % wave_number)
	next_wave_button.text = "开始第 %d 波" % wave_number
	ShopManager.generate_shop_items(3)
	_update_gold_display()
	_refresh_hub()
	visible = true
	SoundManager.play("ui_panel_open")
	PauseService.request_pause("shop_panel", get_tree())

func hide_shop() -> void:
	if DEBUG_VERBOSE:
		print("[ShopPanel] hide_shop")
	SoundManager.play("ui_panel_close")
	visible = false
	PauseService.release_pause("shop_panel", get_tree())

func _update_gold_display() -> void:
	var gold: int = RunStateService.get_run_gold()
	gold_label.text = "金币: %d" % gold

	var reroll_cost: int = ShopManager.get_reroll_cost()
	reroll_button.disabled = gold < reroll_cost
	reroll_button.text = "刷新 (%d金币)" % reroll_cost

	for card in item_cards:
		if card is ShopItemCard:
			var item_price: int = int(card.item_data.get("price", 0))
			card.set_affordable(gold >= item_price)

	_update_delete_cost_display()
	_refresh_warehouse_slot_affordability()

func _clear_item_cards() -> void:
	for card in item_cards:
		card.queue_free()
	item_cards.clear()

func _create_item_cards(items: Array) -> void:
	_clear_item_cards()

	for i in range(items.size()):
		var item: Dictionary = items[i]
		var card := shop_item_card_scene.instantiate() as ShopItemCard
		items_container.add_child(card)
		item_cards.append(card)
		card.setup(i, item)
		card.purchase_requested.connect(_on_card_purchase_requested)
		if ShopManager.is_item_purchased(i):
			card.set_purchased(true)

	_update_gold_display()

func _on_shop_items_generated(items: Array) -> void:
	if DEBUG_VERBOSE:
		print("[ShopPanel] generated items=%d" % items.size())
	_create_item_cards(items)

func _on_card_purchase_requested(card_index: int) -> void:
	ShopManager.purchase_item(card_index)

func _on_item_purchased(item_id: String, index: int) -> void:
	if DEBUG_VERBOSE:
		print("[ShopPanel] purchased item=%s index=%d" % [item_id, index])
	SoundManager.play("ui_purchase")
	if index >= 0 and index < item_cards.size():
		var card = item_cards[index]
		if card is ShopItemCard:
			card.set_purchased(true)
	_update_gold_display()
	_refresh_hub()

func _on_shop_rerolled() -> void:
	if DEBUG_VERBOSE:
		print("[ShopPanel] rerolled")

func _on_purchase_failed(reason: String) -> void:
	if DEBUG_VERBOSE:
		print("[ShopPanel] purchase failed: %s" % reason)
	SoundManager.play("ui_error")

func _on_gold_changed(_new_gold: int) -> void:
	_update_gold_display()

func _on_reroll_button_pressed() -> void:
	SoundManager.play("ui_click")
	ShopManager.reroll_shop()

func _on_next_wave_button_pressed() -> void:
	SoundManager.play("ui_click")
	hide_shop()
	next_wave_requested.emit()

func _refresh_hub() -> void:
	_refresh_warehouse_grid()
	_refresh_player_stats()
	_refresh_main_slots()
	_update_delete_cost_display()

func _refresh_warehouse_grid() -> void:
	if warehouse_grid == null:
		return

	for child in warehouse_grid.get_children():
		child.queue_free()
	warehouse_slot_buttons.clear()

	var items: Dictionary = WarehouseManager.get_all_items()
	var visible_slot_count: int = max(8, items.size())

	for slot_index in range(visible_slot_count):
		var slot_button := Button.new()
		slot_button.custom_minimum_size = Vector2(120, 72)
		slot_button.expand_icon = true
		slot_button.icon_alignment = HORIZONTAL_ALIGNMENT_CENTER
		slot_button.alignment = HORIZONTAL_ALIGNMENT_CENTER

		if items.has(slot_index):
			var item_type: int = int(items.get(slot_index, 0))
			var item_config: Dictionary = WarehouseManager.get_item_config(item_type)
			var item_name: String = str(item_config.get("display_name", item_config.get("name", "未知道具")))
			var icon_path: String = str(item_config.get("resourcePath", item_config.get("icon_path", "")))
			slot_button.text = "%s\n删除" % item_name
			slot_button.tooltip_text = "%s\n删除费用: %d" % [item_name, int(Global.delete_cost)]
			if not icon_path.is_empty() and ResourceLoader.exists(icon_path):
				var icon_texture: Texture2D = load(icon_path) as Texture2D
				if icon_texture:
					slot_button.icon = icon_texture
			slot_button.pressed.connect(_on_delete_item_requested.bind(slot_index))
		else:
			slot_button.text = "空槽"
			slot_button.disabled = true

		warehouse_grid.add_child(slot_button)
		warehouse_slot_buttons.append(slot_button)

	_refresh_warehouse_slot_affordability()

func _refresh_warehouse_slot_affordability() -> void:
	var current_gold: int = RunStateService.get_run_gold()
	var current_cost: int = int(Global.delete_cost)
	var items: Dictionary = WarehouseManager.get_all_items()

	for slot_index in range(warehouse_slot_buttons.size()):
		var slot_button: Button = warehouse_slot_buttons[slot_index]
		if slot_button == null:
			continue
		if not items.has(slot_index):
			slot_button.disabled = true
			continue
		slot_button.disabled = current_gold < current_cost

func _refresh_player_stats() -> void:
	if player_stats_label == null:
		return
	if not is_instance_valid(Global.player) or not (Global.player is PlayerBase):
		player_stats_label.text = "当前没有有效角色"
		return

	var player_ref: PlayerBase = Global.player as PlayerBase
	var max_health: float = player_ref.health_component.max_health if player_ref.health_component else player_ref.health
	var current_health: float = player_ref.health_component.current_health if player_ref.health_component else player_ref.health
	player_stats_label.text = "生命: %d / %d\n攻击: %d\n护甲上限: %d\n当前护甲: %d\n移动速度: %d" % [
		int(round(current_health)),
		int(round(max_health)),
		int(round(player_ref.damage)),
		int(player_ref.max_armor),
		int(player_ref.armor),
		int(round(player_ref.speed))
	]

func _refresh_main_slots() -> void:
	if main_slots_label == null:
		return
	if not is_instance_valid(Global.player) or not (Global.player is PlayerBase):
		main_slots_label.text = "主武器槽: 无"
		return

	var player_ref: PlayerBase = Global.player as PlayerBase
	var weapon_names: Array[String] = []
	for weapon_variant in player_ref.current_weapons:
		if not (weapon_variant is Weapon):
			continue
		var weapon_node: Weapon = weapon_variant as Weapon
		if weapon_node.data:
			weapon_names.append(str(weapon_node.data.item_name))

	if weapon_names.is_empty():
		var fallback_weapon: String = str(Global.selected_player_weapons.get(player_ref.player_id, ""))
		if fallback_weapon.is_empty():
			main_slots_label.text = "主武器槽: 无"
		else:
			main_slots_label.text = "主武器槽:\n%s" % fallback_weapon
		return

	main_slots_label.text = "主武器槽:\n%s" % "\n".join(weapon_names)

func _update_delete_cost_display() -> void:
	if delete_cost_label:
		delete_cost_label.text = "删卡费用: %d 碎片" % int(Global.delete_cost)

func _on_delete_item_requested(slot_index: int) -> void:
	var current_cost: int = int(Global.delete_cost)
	if current_cost <= 0:
		return
	if not WarehouseManager.get_all_items().has(slot_index):
		SoundManager.play("ui_error")
		return
	if not RunStateService.spend_run_gold(current_cost):
		SoundManager.play("ui_error")
		return
	if not WarehouseManager.remove_item(slot_index):
		RunStateService.add_run_gold(current_cost)
		SoundManager.play("ui_error")
		return

	Global.inflate_delete_cost()
	SoundManager.play("ui_purchase")
	_update_gold_display()
	_refresh_hub()

func _on_warehouse_changed(_items: Dictionary) -> void:
	_refresh_hub()

func _on_delete_cost_changed(_new_cost: int) -> void:
	_update_delete_cost_display()
	_refresh_warehouse_slot_affordability()
