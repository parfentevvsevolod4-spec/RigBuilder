extends Node

var coins: int = 1500
var current_order: Dictionary = {}
var order_accepted: bool = false
var finished_pcs: Array = []
var warehouse_parts: Array = []
var used_promos: Array = []
var coins_label: Label
var order_hud_label: Label

const SAVE_PATH = "user://rigbuilder_save.cfg"

const GAMES_DB = [
	{"name": "Solitaire: Raytraced", "req_score": 600, "reward": 1200},
	{"name": "Counter-Block: Global", "req_score": 1400, "reward": 2100},
	{"name": "BlockCraft: Ультра Шейдеры", "req_score": 2200, "reward": 3000},
	{"name": "The Witcher: Wild Build", "req_score": 3200, "reward": 4200},
	{"name": "Cyberpunk 2078: Path Tracing", "req_score": 4800, "reward": 6000}
]

const CASE_COLORS = ["Черный", "Белый", "Красный", "Синий", "Любой"]

func _ready():
	add_to_group("game_manager")
	var radio_script = load("res://audio_radio.gd")
	if radio_script:
		add_child(radio_script.new())
	build_coins_hud()
	load_game()
	if current_order.is_empty():
		generate_new_order()
	update_hud()

func _notification(what):
	if what == NOTIFICATION_WM_CLOSE_REQUEST:
		save_game()

func build_coins_hud():
	var canvas = CanvasLayer.new()
	canvas.layer = 5
	add_child(canvas)
	
	var vbox = VBoxContainer.new()
	vbox.position = Vector2(20, 20)
	vbox.add_theme_constant_override("separation", 8)
	canvas.add_child(vbox)
	
	var panel = PanelContainer.new()
	var style = StyleBoxFlat.new()
	style.bg_color = Color(0.06, 0.09, 0.16, 0.85)
	style.border_color = Color("#facc15")
	style.set_border_width_all(2)
	style.set_corner_radius_all(8)
	style.set_content_margin_all(10)
	panel.add_theme_stylebox_override("panel", style)
	vbox.add_child(panel)
	
	coins_label = Label.new()
	coins_label.add_theme_font_size_override("font_size", 18)
	coins_label.add_theme_color_override("font_color", Color("#facc15"))
	panel.add_child(coins_label)

	var ord_panel = PanelContainer.new()
	var ord_style = StyleBoxFlat.new()
	ord_style.bg_color = Color(0.06, 0.09, 0.16, 0.80)
	ord_style.border_color = Color("#38bdf8")
	ord_style.set_border_width_all(2)
	ord_style.set_corner_radius_all(8)
	ord_style.set_content_margin_all(10)
	ord_panel.add_theme_stylebox_override("panel", ord_style)
	vbox.add_child(ord_panel)
	
	order_hud_label = Label.new()
	order_hud_label.add_theme_font_size_override("font_size", 14)
	ord_panel.add_child(order_hud_label)

func update_hud():
	if coins_label:
		coins_label.text = "Монеты: " + str(coins) + " ₽  |  ПК на 2-м этаже: " + str(finished_pcs.size()) + "  |  [M] Музыка"
	if order_hud_label:
		if order_accepted and not current_order.is_empty():
			var type_txt = "🛠️ РЕМОНТ/АПГРЕЙД" if current_order.get("order_type", "NEW") == "UPGRADE" else "🖥️ СБОРКА НОВОГО ПК"
			order_hud_label.text = type_txt + " (" + current_order["client"] + "):\n" + \
				"Цель: " + current_order["game"] + " (от " + str(current_order["min_score"]) + " баллов)\n" + \
				"Цвет: " + current_order["color_req"] + " | Награда: " + str(current_order["reward"]) + " ₽"
		else:
			order_hud_label.text = "💬 Нет активного заказа (Подойдите к монитору)"
func accept_current_order():
	order_accepted = true
	update_hud()
	save_game()
	if current_order.get("order_type", "NEW") == "UPGRADE":
		var wb = get_tree().current_scene.get_node_or_null("Workbench")
		if wb and wb.has_method("spawn_client_upgrade_pc"):
			wb.spawn_client_upgrade_pc()

func add_coins(amount: int):
	coins += amount
	if amount > 0:
		var radio = get_tree().get_first_node_in_group("audio_radio")
		if radio: radio.play_coin_sound()
	update_hud()
	save_game()

func buy_part(item_dict: Dictionary):
	warehouse_parts.append(item_dict.duplicate())
	var spawner = get_tree().get_first_node_in_group("storage_spawner")
	if spawner and spawner.has_method("spawn_purchased_part"):
		spawner.spawn_purchased_part(item_dict)
	save_game()

func redeem_promo(raw_code: String) -> String:
	var code = raw_code.strip_edges().to_upper()
	if code == "":
		return "⚠️ Введите промокод!"
	if code in used_promos:
		return "❌ Этот промокод уже был активирован!"
	if code == "СВЯЗЬИШАКДЫРЯВЫЙ":
		used_promos.append(code)
		add_coins(10000)
		var promo_case = {
			"cat": "CASE",
			"name": "Sakura Waifu Anime VIP",
			"brand": "ROGxAnime",
			"type": PartData.PartType.CASE,
			"price": 500,
			"col_n": "Розовый",
			"score": 0,
			"col_hex": "#f472b6",
			"sock": "",
			"ram": "",
			"aio": false,
			"style": "ANIME"
		}
		buy_part(promo_case)
		return "🎉 Промокод активирован! Получено +10 000 ₽ и кастомный аниме-корпус Sakura Waifu Anime VIP!"
	return "❌ Неверный промокод!"

func consume_part_from_warehouse(part_name: String):
	for i in range(warehouse_parts.size()):
		if warehouse_parts[i]["name"] == part_name:
			warehouse_parts.remove_at(i)
			save_game()
			return

func sell_warehouse_part(index: int) -> int:
	if index < 0 or index >= warehouse_parts.size():
		return 0
	var item = warehouse_parts[index]
	var sell_price = int(item["price"] * 0.7)
	var target_name = item["name"]
	warehouse_parts.remove_at(index)
	
	for node in get_tree().get_nodes_in_group("pickup_items"):
		if node is PickupPart and node.data and node.data.part_name == target_name:
			node.queue_free()
			break
			
	add_coins(sell_price)
	return sell_price

func generate_new_order():
	var g = GAMES_DB.pick_random()
	var is_upgrade = randf() < 0.4
	current_order = {
		"order_type": "UPGRADE" if is_upgrade else "NEW",
		"client": ["Алексей", "Дмитрий", "Максим", "Елена", "Артём"].pick_random(),
		"game": g["name"],
		"min_score": g["req_score"],
		"reward": int(g["reward"] * (0.85 if is_upgrade else 1.0)),
		"color_req": "Бежевый" if is_upgrade else CASE_COLORS.pick_random()
	}
	order_accepted = false
	update_hud()
	save_game()

func register_finished_pc(pc_info: Dictionary):
	finished_pcs.append(pc_info)
	update_hud()
	save_game()
	var decor = get_tree().current_scene.find_child("Decor", true, false)
	if decor and decor.has_method("refresh_2nd_floor_pcs"):
		decor.refresh_2nd_floor_pcs(finished_pcs)

func save_game():
	var cfg = ConfigFile.new()
	cfg.set_value("player", "coins", coins)
	cfg.set_value("player", "current_order", current_order)
	cfg.set_value("player", "order_accepted", order_accepted)
	cfg.set_value("player", "finished_pcs", finished_pcs)
	cfg.set_value("player", "warehouse_parts", warehouse_parts)
	cfg.set_value("player", "used_promos", used_promos)
	cfg.save(SAVE_PATH)

func load_game():
	var cfg = ConfigFile.new()
	if cfg.load(SAVE_PATH) == OK:
		coins = cfg.get_value("player", "coins", 1500)
		current_order = cfg.get_value("player", "current_order", {})
		order_accepted = cfg.get_value("player", "order_accepted", false)
		finished_pcs = cfg.get_value("player", "finished_pcs", [])
		warehouse_parts = cfg.get_value("player", "warehouse_parts", [])
		used_promos = cfg.get_value("player", "used_promos", [])
	update_hud()
	await get_tree().process_frame
	var decor = get_tree().current_scene.find_child("Decor", true, false)
	if decor and decor.has_method("refresh_2nd_floor_pcs"):
		decor.refresh_2nd_floor_pcs(finished_pcs)
	var spawner = get_tree().get_first_node_in_group("storage_spawner")
	if spawner and spawner.has_method("spawn_purchased_part"):
		for item in warehouse_parts:
			spawner.spawn_purchased_part(item)
