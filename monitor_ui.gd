extends CanvasLayer

var panel: PanelContainer
var content_box: VBoxContainer
var status_lbl: Label
var current_shop_filter: String = "ALL"

func _ready():
	visible = false
	layer = 20
	build_monitor_screen()

func open_monitor():
	visible = true
	Input.set_mouse_mode(Input.MOUSE_MODE_VISIBLE)
	show_orders_tab()

func close_monitor():
	visible = false
	Input.set_mouse_mode(Input.MOUSE_MODE_CAPTURED)

func build_monitor_screen():
	var bg = ColorRect.new()
	bg.color = Color(0.02, 0.04, 0.08, 0.85)
	bg.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(bg)

	panel = PanelContainer.new()
	var style = StyleBoxFlat.new()
	style.bg_color = Color("#0f172a")
	style.border_color = Color("#38bdf8")
	style.set_border_width_all(3)
	style.set_corner_radius_all(12)
	style.set_content_margin_all(20)
	panel.add_theme_stylebox_override("panel", style)
	panel.set_anchors_preset(Control.PRESET_CENTER)
	panel.size = Vector2(880, 560)
	panel.position = Vector2(-440, -280)
	add_child(panel)

	var main_vbox = VBoxContainer.new()
	main_vbox.add_theme_constant_override("separation", 12)
	panel.add_child(main_vbox)

	var top_bar = HBoxContainer.new()
	top_bar.add_theme_constant_override("separation", 6)
	main_vbox.add_child(top_bar)

	var btn_orders = Button.new(); btn_orders.text = "💬 Заказы"; btn_orders.pressed.connect(show_orders_tab); top_bar.add_child(btn_orders)
	var btn_shop = Button.new(); btn_shop.text = "🛒 КиберЛавка"; btn_shop.pressed.connect(show_shop_tab); top_bar.add_child(btn_shop)
	var btn_bios = Button.new(); btn_bios.text = "⚡ BIOS"; btn_bios.pressed.connect(show_bios_tab); top_bar.add_child(btn_bios)
	var btn_sell = Button.new(); btn_sell.text = "📦 Склад"; btn_sell.pressed.connect(show_sell_tab); top_bar.add_child(btn_sell)
	var btn_promo = Button.new(); btn_promo.text = "🎁 Промокоды"; btn_promo.pressed.connect(show_promo_tab); top_bar.add_child(btn_promo)
	var btn_reset = Button.new(); btn_reset.text = "⚠️ Сброс"; btn_reset.pressed.connect(reset_save_data); top_bar.add_child(btn_reset)
	var btn_close = Button.new(); btn_close.text = "❌ [ESC]"; btn_close.pressed.connect(close_monitor); top_bar.add_child(btn_close)

	status_lbl = Label.new()
	status_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD
	status_lbl.add_theme_color_override("font_color", Color("#38bdf8"))
	main_vbox.add_child(status_lbl)

	var scroll = ScrollContainer.new()
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	main_vbox.add_child(scroll)

	content_box = VBoxContainer.new()
	content_box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	content_box.add_theme_constant_override("separation", 8)
	scroll.add_child(content_box)

func clear_content():
	for c in content_box.get_children():
		c.queue_free()

func reset_save_data():
	var dir = DirAccess.open("user://")
	if dir and dir.file_exists("rigbuilder_save.cfg"):
		dir.remove("rigbuilder_save.cfg")
	get_tree().reload_current_scene()

func show_orders_tab():
	clear_content()
	var gm = get_tree().get_first_node_in_group("game_manager")
	var ord = gm.current_order
	var is_upg = ord.get("order_type", "NEW") == "UPGRADE"
	status_lbl.text = ("🛠️ Заказ на АПГРЕЙД ПК клиента!" if is_upg else "✅ Заказ на сборку нового ПК!") if gm.order_accepted else "📩 Новый заказ от клиента:"
	
	var lbl = Label.new()
	lbl.text = "Тип заказа: " + ("Ремонт и апгрейд старого ПК (появится на верстаке при принятии)" if is_upg else "Сборка нового ПК с нуля") + "\n" + \
		"Клиент: " + ord.get("client", "Иван") + "\n" + \
		"Игра клиента: " + ord.get("game", "") + "\n" + \
		"Требуемая мощность ПК: от " + str(ord.get("min_score", 500)) + " баллов\n" + \
		"Цвет корпуса: " + ord.get("color_req", "Любой") + "\n" + \
		"Оплата за заказ: " + str(ord.get("reward", 1000)) + " ₽"
	lbl.add_theme_font_size_override("font_size", 17)
	content_box.add_child(lbl)

	if not gm.order_accepted:
		var btn_accept = Button.new()
		btn_accept.text = "✅ Согласиться на заказ"
		btn_accept.pressed.connect(func():
			gm.accept_current_order()
			show_orders_tab()
		)
		content_box.add_child(btn_accept)

	if not gm.finished_pcs.is_empty():
		content_box.add_child(HSeparator.new())
		for i in range(gm.finished_pcs.size()):
			var pc = gm.finished_pcs[i]
			var btn_ship = Button.new()
			btn_ship.text = "🚚 Отправить заказчику ПК #" + str(i + 1) + " (" + pc["title"] + " | Мощность: " + str(pc["score"]) + " | Цвет: " + pc["case_color"] + ")"
			btn_ship.pressed.connect(func(): try_ship_pc(i))
			content_box.add_child(btn_ship)

	var btn_new = Button.new()
	btn_new.text = "🔄 Отказаться и взять другой заказ"
	btn_new.pressed.connect(func():
		gm.generate_new_order()
		show_orders_tab()
	)
	content_box.add_child(btn_new)

func try_ship_pc(pc_index: int):
	var gm = get_tree().get_first_node_in_group("game_manager")
	var ord = gm.current_order
	var pc = gm.finished_pcs[pc_index]
	if not gm.order_accepted: gm.accept_current_order()
	if pc["score"] < ord["min_score"]:
		status_lbl.text = "❌ Отказ! ПК слишком слабый (" + str(pc["score"]) + " из " + str(ord["min_score"]) + " баллов)!"
		return
	if ord["color_req"] != "Любой" and pc["case_color"] != ord["color_req"]:
		status_lbl.text = "❌ Отказ! Клиент просил корпус цвета: " + ord["color_req"] + " (у вас " + pc["case_color"] + ")!"
		return
	var reward = ord["reward"]
	gm.finished_pcs.remove_at(pc_index)
	gm.add_coins(reward)
	gm.generate_new_order()
	var decor = get_tree().current_scene.find_child("Decor", true, false)
	if decor and decor.has_method("refresh_2nd_floor_pcs"):
		decor.refresh_2nd_floor_pcs(gm.finished_pcs)
	show_orders_tab()
	status_lbl.text = "🎉 Заказ выполнен! Получено +" + str(reward) + " ₽!"
func show_shop_tab():
	clear_content()
	var gm = get_tree().get_first_node_in_group("game_manager")
	status_lbl.text = "КиберЛавка (Баланс: " + str(gm.coins) + " ₽) — Полный каталог от DDR3 до RTX 5090:"
	
	var filter_bar = HBoxContainer.new()
	filter_bar.add_theme_constant_override("separation", 5)
	content_box.add_child(filter_bar)
	
	var filters = [
		{"id": "ALL", "label": "Все"},
		{"id": "CASE", "label": "Корпуса"},
		{"id": "MOBO", "label": "Платы"},
		{"id": "CPU", "label": "Процессоры"},
		{"id": "COOLER", "label": "Кулеры/СЖО"},
		{"id": "FAN", "label": "Вентиляторы"},
		{"id": "GPU", "label": "Видеокарты"},
		{"id": "RAM", "label": "ОЗУ"},
		{"id": "OTHER", "label": "SSD / БП"}
	]
	for f in filters:
		var fbtn = Button.new()
		fbtn.text = f["label"]
		fbtn.pressed.connect(func():
			current_shop_filter = f["id"]
			show_shop_tab()
		)
		filter_bar.add_child(fbtn)
	
	var shop_items = get_catalog_items()
	for item in shop_items:
		if current_shop_filter != "ALL" and item["cat"] != current_shop_filter:
			continue
		var extra = ""
		if item["sock"] != "": extra += " [" + item["sock"] + "]"
		if item["ram"] != "": extra += " [" + item["ram"] + "]"
		if item["score"] > 0: extra += " (+" + str(item["score"]) + " баллов)"
		var btn = Button.new()
		btn.text = "Купить: " + item["brand"] + " " + item["name"] + extra + " — " + str(item["price"]) + " ₽"
		btn.pressed.connect(func():
			if gm.coins >= item["price"]:
				gm.add_coins(-item["price"])
				gm.buy_part(item)
				show_shop_tab()
				status_lbl.text = "✅ Куплено и разложено на стеллаж: " + item["name"]
			else:
				status_lbl.text = "❌ Недостаточно монет!"
		)
		content_box.add_child(btn)

func show_bios_tab():
	clear_content()
	var wb = get_tree().current_scene.get_node_or_null("Workbench")
	status_lbl.text = "⚡ RigBIOS v2.6 — Разгон процессора и памяти на верстаке:"
	if not wb or wb.installed_parts["cpu"] == null or not wb.cables_connected:
		var lbl = Label.new()
		lbl.text = "Сначала соберите ПК на верстаке и подключите кабели питания, чтобы войти в BIOS!"
		content_box.add_child(lbl)
		return
	
	var info = Label.new()
	info.text = "Процессор: " + wb.installed_parts["cpu"].part_name + "\n" + \
		"Текущий бонус от разгона: +" + str(wb.overclock_bonus) + " баллов мощности"
	info.add_theme_font_size_override("font_size", 18)
	content_box.add_child(info)
	
	var btn_oc = Button.new()
	btn_oc.text = "🔥 Активировать XMP + Turbo Overclock (+450 баллов к мощности ПК)"
	btn_oc.pressed.connect(func():
		wb.overclock_bonus = 450
		show_bios_tab()
		status_lbl.text = "✅ Разгон успешно применён! Мощность ПК увеличена на +450 баллов!"
	)
	content_box.add_child(btn_oc)
func show_sell_tab():
	clear_content()
	var gm = get_tree().get_first_node_in_group("game_manager")
	var ord = gm.current_order
	status_lbl.text = "Склад готовых ПК (2-й этаж) и продажа лишних комплектующих:"
	
	var pc_header = Label.new()
	pc_header.text = "🖥️ Готовые ПК на 2-м этаже:"
	pc_header.add_theme_color_override("font_color", Color("#facc15"))
	content_box.add_child(pc_header)

	if gm.finished_pcs.is_empty():
		var empty_lbl = Label.new()
		empty_lbl.text = "На 2-м этаже пока нет готовых ПК."
		content_box.add_child(empty_lbl)
	else:
		for i in range(gm.finished_pcs.size()):
			var pc = gm.finished_pcs[i]
			var hbox = HBoxContainer.new()
			hbox.add_theme_constant_override("separation", 10)
			content_box.add_child(hbox)
			
			var btn_test = Button.new()
			btn_test.text = "🎮 Тест FPS (" + ord.get("game", "Игра") + ")"
			btn_test.pressed.connect(func():
				var fps = int((float(pc["score"]) / float(max(ord["min_score"], 1))) * 60.0)
				var verdict = "🔥 Отлично (Играбельно)" if fps >= 60 else "⚠️ Низкий FPS (Слабый ПК)"
				status_lbl.text = "📊 Бенчмарк ПК #" + str(i + 1) + " в игре «" + ord["game"] + "»: " + str(fps) + " FPS — " + verdict
			)
			hbox.add_child(btn_test)

			var btn_ship = Button.new()
			btn_ship.text = "🚚 Продать ПК #" + str(i + 1) + ": " + pc["title"] + " (" + pc["case_color"] + ")"
			btn_ship.pressed.connect(func():
				try_ship_pc(i)
				show_sell_tab()
			)
			hbox.add_child(btn_ship)

	content_box.add_child(HSeparator.new())

	var parts_header = Label.new()
	parts_header.text = "🔩 Комплектующие на стеллажах склада (Продажа за 70% цены):"
	parts_header.add_theme_color_override("font_color", Color("#38bdf8"))
	content_box.add_child(parts_header)

	if gm.warehouse_parts.is_empty():
		var no_parts = Label.new()
		no_parts.text = "На стеллажах сейчас нет свободных деталей."
		content_box.add_child(no_parts)
	else:
		for j in range(gm.warehouse_parts.size()):
			var part = gm.warehouse_parts[j]
			var sell_val = int(part["price"] * 0.7)
			var btn_sell_part = Button.new()
			btn_sell_part.text = "💰 Продать: " + part["brand"] + " " + part["name"] + " (+" + str(sell_val) + " ₽)"
			btn_sell_part.pressed.connect(func():
				var earned = gm.sell_warehouse_part(j)
				show_sell_tab()
				status_lbl.text = "✅ Деталь продана! Начислено +" + str(earned) + " ₽"
			)
			content_box.add_child(btn_sell_part)

func show_promo_tab():
	clear_content()
	var gm = get_tree().get_first_node_in_group("game_manager")
	status_lbl.text = "🎁 Активация секретных промокодов:"
	
	var desc = Label.new()
	desc.text = "Введите промокод ниже, чтобы получить бонусные монеты и эксклюзивные комплектующие на склад:"
	desc.autowrap_mode = TextServer.AUTOWRAP_WORD
	content_box.add_child(desc)
	
	var promo_input = LineEdit.new()
	promo_input.placeholder_text = "Введите промокод..."
	promo_input.custom_minimum_size = Vector2(400, 42)
	content_box.add_child(promo_input)
	
	var btn_activate = Button.new()
	btn_activate.text = "✨ Активировать промокод"
	btn_activate.pressed.connect(func():
		var res = gm.redeem_promo(promo_input.text)
		status_lbl.text = res
		promo_input.text = ""
	)
	content_box.add_child(btn_activate)
func get_catalog_items() -> Array:
	return [
		{"cat": "CASE", "name": "Office Beige 2005 (Без стекла)", "brand": "OldTech", "type": PartData.PartType.CASE, "price": 45, "col_n": "Бежевый", "score": 0, "col_hex": "#d6cfc2", "sock": "", "ram": "", "aio": false, "style": "RETRO"},
		{"cat": "CASE", "name": "H5 Flow Black", "brand": "NZX-Tech", "type": PartData.PartType.CASE, "price": 120, "col_n": "Черный", "score": 0, "col_hex": "#1f2937", "sock": "", "ram": "", "aio": false, "style": "STANDARD"},
		{"cat": "CASE", "name": "4000D Snow White", "brand": "CorsAir-X", "type": PartData.PartType.CASE, "price": 140, "col_n": "Белый", "score": 0, "col_hex": "#f1f5f9", "sock": "", "ram": "", "aio": false, "style": "STANDARD"},
		{"cat": "CASE", "name": "O11 Dynamic Aquarium", "brand": "Lian-LiX", "type": PartData.PartType.CASE, "price": 230, "col_n": "Белый", "score": 0, "col_hex": "#e2e8f0", "sock": "", "ram": "", "aio": false, "style": "AQUARIUM"},
		{"cat": "CASE", "name": "Sakura Waifu Anime Edition", "brand": "ROGxAnime", "type": PartData.PartType.CASE, "price": 290, "col_n": "Розовый", "score": 0, "col_hex": "#f472b6", "sock": "", "ram": "", "aio": false, "style": "ANIME"},
		{"cat": "CASE", "name": "Core P3 Open-Frame (Открытый)", "brand": "ThermalTake-X", "type": PartData.PartType.CASE, "price": 270, "col_n": "Красный", "score": 0, "col_hex": "#dc2626", "sock": "", "ram": "", "aio": false, "style": "OPEN_FRAME"},
		{"cat": "MOBO", "name": "Huanan X79 DDR3 (LGA2011)", "brand": "ChinaTech", "type": PartData.PartType.MOTHERBOARD, "price": 65, "col_n": "Оранжевый", "score": 0, "col_hex": "#ea580c", "sock": "LGA2011", "ram": "DDR3", "aio": false, "style": ""},
		{"cat": "MOBO", "name": "P8H61-M LX DDR3 (LGA1155)", "brand": "ASRock-et", "type": PartData.PartType.MOTHERBOARD, "price": 55, "col_n": "Синий", "score": 0, "col_hex": "#2563eb", "sock": "LGA1155", "ram": "DDR3", "aio": false, "style": ""},
		{"cat": "MOBO", "name": "B550 AORUS Elite (AM4)", "brand": "GigaByte-ik", "type": PartData.PartType.MOTHERBOARD, "price": 170, "col_n": "Красный", "score": 0, "col_hex": "#dc2626", "sock": "AM4", "ram": "DDR4", "aio": false, "style": ""},
		{"cat": "MOBO", "name": "Z790 ROG Strix (LGA1700)", "brand": "ASRock-et", "type": PartData.PartType.MOTHERBOARD, "price": 280, "col_n": "Белый", "score": 0, "col_hex": "#38bdf8", "sock": "LGA1700", "ram": "DDR5", "aio": false, "style": ""},
		{"cat": "MOBO", "name": "B850 Tomahawk MAX WIFI (AM5)", "brand": "MS-Eye", "type": PartData.PartType.MOTHERBOARD, "price": 340, "col_n": "Зеленый", "score": 0, "col_hex": "#22c55e", "sock": "AM5", "ram": "DDR5", "aio": false, "style": ""},
		{"cat": "CPU", "name": "Core i5-3470 (LGA1155)", "brand": "Intell", "type": PartData.PartType.CPU, "price": 40, "col_n": "Серебро", "score": 320, "col_hex": "#94a3b8", "sock": "LGA1155", "ram": "DDR3", "aio": false, "style": ""},
		{"cat": "CPU", "name": "Xeon E5-2670 v2 (LGA2011)", "brand": "Intell-Xeon", "type": PartData.PartType.CPU, "price": 55, "col_n": "Золотой", "score": 580, "col_hex": "#eab308", "sock": "LGA2011", "ram": "DDR3", "aio": false, "style": ""},
		{"cat": "CPU", "name": "Ryzan 5 5600X (AM4)", "brand": "AMD-Ryzan", "type": PartData.PartType.CPU, "price": 190, "col_n": "Оранжевый", "score": 1050, "col_hex": "#ea580c", "sock": "AM4", "ram": "DDR4", "aio": false, "style": ""},
		{"cat": "CPU", "name": "Ryzan 7 5800X3D (AM4)", "brand": "AMD-Ryzan", "type": PartData.PartType.CPU, "price": 340, "col_n": "Красный", "score": 1750, "col_hex": "#dc2626", "sock": "AM4", "ram": "DDR4", "aio": false, "style": ""},
		{"cat": "CPU", "name": "Core i7-14700K (LGA1700)", "brand": "Intell", "type": PartData.PartType.CPU, "price": 460, "col_n": "Синий", "score": 2150, "col_hex": "#2563eb", "sock": "LGA1700", "ram": "DDR5", "aio": false, "style": ""},
		{"cat": "CPU", "name": "Ryzan 9 9950X3D2 (AM5)", "brand": "AMD-Ryzan", "type": PartData.PartType.CPU, "price": 890, "col_n": "Золотой", "score": 3400, "col_hex": "#facc15", "sock": "AM5", "ram": "DDR5", "aio": false, "style": ""},
		{"cat": "RAM", "name": "4GB DDR3-1600 Green", "brand": "KingSton", "type": PartData.PartType.RAM, "price": 20, "col_n": "Зеленый", "score": 120, "col_hex": "#16a34a", "sock": "", "ram": "DDR3", "aio": false, "style": ""},
		{"cat": "RAM", "name": "16GB DDR4-3200 Fury RGB", "brand": "KingSton", "type": PartData.PartType.RAM, "price": 75, "col_n": "Красный", "score": 520, "col_hex": "#ef4444", "sock": "", "ram": "DDR4", "aio": false, "style": ""},
		{"cat": "RAM", "name": "ADATA XPG Lancer CUDIMM DDR5-8400 CL40 (2x24)", "brand": "ADATA-XPG", "type": PartData.PartType.RAM, "price": 390, "col_n": "Золотой", "score": 1850, "col_hex": "#facc15", "sock": "", "ram": "DDR5", "aio": false, "style": ""},
		{"cat": "GPU", "name": "RX 580 8GB Nitro+", "brand": "Sapphire-X", "type": PartData.PartType.GPU, "price": 110, "col_n": "Синий", "score": 480, "col_hex": "#2563eb", "sock": "", "ram": "", "aio": false, "style": ""},
		{"cat": "GPU", "name": "RTX 4060 Ti 16GB", "brand": "GeForse", "type": PartData.PartType.GPU, "price": 460, "col_n": "Черный", "score": 1500, "col_hex": "#334155", "sock": "", "ram": "", "aio": false, "style": ""},
		{"cat": "GPU", "name": "RX 7900 XTX 24GB Red Devil", "brand": "Radion", "type": PartData.PartType.GPU, "price": 980, "col_n": "Красный", "score": 2950, "col_hex": "#dc2626", "sock": "", "ram": "", "aio": false, "style": ""},
		{"cat": "GPU", "name": "RTX 4090 24GB Strix", "brand": "GeForse", "type": PartData.PartType.GPU, "price": 1550, "col_n": "Белый", "score": 3900, "col_hex": "#38bdf8", "sock": "", "ram": "", "aio": false, "style": ""},
		{"cat": "GPU", "name": "RTX 5090 32GB Founders", "brand": "GeForse", "type": PartData.PartType.GPU, "price": 2450, "col_n": "Золотой", "score": 5200, "col_hex": "#facc15", "sock": "", "ram": "", "aio": false, "style": ""},
		{"cat": "COOLER", "name": "Box Cooler Aluminum", "brand": "Intell", "type": PartData.PartType.COOLER, "price": 20, "col_n": "Серый", "score": 50, "col_hex": "#94a3b8", "sock": "", "ram": "", "aio": false, "style": ""},
		{"cat": "COOLER", "name": "AK620 Digital Tower", "brand": "DeepCooler", "type": PartData.PartType.COOLER, "price": 95, "col_n": "Черный", "score": 220, "col_hex": "#00aaff", "sock": "", "ram": "", "aio": false, "style": ""},
		{"cat": "COOLER", "name": "Kraken 360 Elite AIO", "brand": "NZX-Tech", "type": PartData.PartType.COOLER, "price": 240, "col_n": "Розовый", "score": 480, "col_hex": "#ec4899", "sock": "", "ram": "", "aio": true, "style": ""},
		{"cat": "FAN", "name": "Uni Fan SL120 RGB (Доп. кулер)", "brand": "Lian-LiX", "type": PartData.PartType.COOLER, "price": 35, "col_n": "Голубой", "score": 80, "col_hex": "#38bdf8", "sock": "FAN", "ram": "", "aio": false, "style": ""},
		{"cat": "OTHER", "name": "A400 240GB SATA/M.2", "brand": "KingSton", "type": PartData.PartType.SSD, "price": 35, "col_n": "Черный", "score": 150, "col_hex": "#334155", "sock": "", "ram": "", "aio": false, "style": ""},
		{"cat": "OTHER", "name": "990 PRO 4TB PCIe 5.0", "brand": "SamSung", "type": PartData.PartType.SSD, "price": 290, "col_n": "Золотой", "score": 980, "col_hex": "#eab308", "sock": "", "ram": "", "aio": false, "style": ""},
		{"cat": "OTHER", "name": "БП 500W Office", "brand": "AeroCooler", "type": PartData.PartType.PSU, "price": 50, "col_n": "Черный", "score": 0, "col_hex": "#475569", "sock": "", "ram": "", "aio": false, "style": ""},
		{"cat": "OTHER", "name": "БП 1600W Titanium (Под RTX 5090)", "brand": "CorsAir-X", "type": PartData.PartType.PSU, "price": 380, "col_n": "Белый", "score": 0, "col_hex": "#38bdf8", "sock": "", "ram": "", "aio": false, "style": ""}
	]
