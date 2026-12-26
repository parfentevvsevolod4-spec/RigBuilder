extends Node3D

@export var error_panel: Control
@export var error_label: Label

var installed_parts = {
	"case": null, "motherboard": null, "cpu": null, "cooler": null,
	"ram": null, "gpu": null, "psu": null, "ssd": null
}
var part_nodes = {}
var fans_count: int = 0

var mobo_node: Node3D = null
var has_thermal_paste: bool = false
var cables_connected: bool = false
var os_installed: bool = false
var overclock_bonus: int = 0
var rgb_time: float = 0.0

func _ready():
	if error_panel == null:
		var canvas = CanvasLayer.new()
		canvas.layer = 10
		add_child(canvas)
		var panel = PanelContainer.new()
		var style = StyleBoxFlat.new()
		style.bg_color = Color("#b91c1c")
		style.border_color = Color("#fca5a5")
		style.set_border_width_all(2)
		style.set_corner_radius_all(8)
		style.set_content_margin_all(14)
		panel.add_theme_stylebox_override("panel", style)
		panel.size = Vector2(360, 85)
		panel.position = Vector2(2000, 40)
		canvas.add_child(panel)
		var lbl = Label.new()
		lbl.autowrap_mode = TextServer.AUTOWRAP_WORD
		lbl.custom_minimum_size = Vector2(330, 0)
		lbl.add_theme_font_size_override("font_size", 15)
		panel.add_child(lbl)
		error_panel = panel
		error_label = lbl

func _process(delta: float):
	var is_powered = (installed_parts["psu"] != null and installed_parts["motherboard"] != null and cables_connected)
	rgb_time += delta * 2.5
	var pulse = (1.8 + sin(rgb_time) * 0.8) if is_powered else 0.0
	for node in get_tree().get_nodes_in_group("rgb_glow"):
		if is_ancestor_of(node) and node is MeshInstance3D and node.material_override is StandardMaterial3D:
			node.material_override.emission_energy_multiplier = pulse

func get_next_empty_hand_action() -> String:
	if installed_parts["cpu"] != null and not has_thermal_paste:
		return "[ЛКМ / E] Нанести термопасту на процессор"
	for k in installed_parts:
		if installed_parts[k] == null:
			return ""
	if not cables_connected:
		return "[ЛКМ / E] Подключить кабели питания"
	if not os_installed:
		return "[ЛКМ / E] Установить RigOS с флешки"
	return "[ЛКМ / E] Отправить готовый ПК на 2-й этаж"

func handle_empty_hand_action():
	if installed_parts["cpu"] != null and not has_thermal_paste:
		has_thermal_paste = true
		var paste = MeshInstance3D.new()
		var sph = SphereMesh.new()
		sph.radius = 0.014
		sph.height = 0.006
		paste.mesh = sph
		var mat = StandardMaterial3D.new()
		mat.albedo_color = Color("#94a3b8")
		mat.metallic = 0.6
		paste.material_override = mat
		paste.position = Vector3(-0.02, 0.014, -0.03)
		mobo_node.add_child(paste)
		var radio = get_tree().get_first_node_in_group("audio_radio")
		if radio: radio.play_install_click()
		return

	for k in installed_parts:
		if installed_parts[k] == null:
			trigger_error("Сначала установите все детали (не хватает: " + k.to_upper() + ")")
			return

	if not cables_connected:
		cables_connected = true
		build_3d_cables()
		var radio = get_tree().get_first_node_in_group("audio_radio")
		if radio: radio.play_install_click()
		return

	if not os_installed:
		os_installed = true
		trigger_info("✅ RigOS установлена! Можно отправлять ПК на 2-й этаж или разогнать на мониторе.")
		return

	send_pc_to_second_floor()

func build_3d_cables():
	var cable_black = PartModels.create_mat(Color("#09090b"), 0.1, 0.8)
	var cable_red = PartModels.create_mat(Color("#dc2626"), 0.1, 0.7)
	PartModels.add_cyl(self, 0.008, 0.24, Vector3(-0.04, 0.18, -0.04), Vector3(0, 0, -15), cable_black)
	PartModels.add_cyl(self, 0.006, 0.18, Vector3(0.02, 0.14, 0.02), Vector3(25, 0, 10), cable_red)
	PartModels.add_cyl(self, 0.006, 0.28, Vector3(-0.06, 0.22, -0.11), Vector3(-10, 0, 0), cable_black)
func spawn_client_upgrade_pc():
	clear_workbench()
	var old_parts = [
		{"name": "Office Beige 2005", "brand": "OldTech", "type": PartData.PartType.CASE, "col_n": "Бежевый", "score": 0, "col": Color("#d6cfc2"), "sock": "", "ram": "", "style": "RETRO"},
		{"name": "Huanan X79 DDR3", "brand": "ChinaTech", "type": PartData.PartType.MOTHERBOARD, "col_n": "Оранжевый", "score": 0, "col": Color("#ea580c"), "sock": "LGA2011", "ram": "DDR3", "style": ""},
		{"name": "Xeon E5-2670 v2", "brand": "Intell-Xeon", "type": PartData.PartType.CPU, "col_n": "Золотой", "score": 580, "col": Color("#eab308"), "sock": "LGA2011", "ram": "DDR3", "style": ""},
		{"name": "Box Cooler", "brand": "Intell", "type": PartData.PartType.COOLER, "col_n": "Серый", "score": 50, "col": Color("#94a3b8"), "sock": "", "ram": "", "style": ""},
		{"name": "4GB DDR3-1600", "brand": "KingSton", "type": PartData.PartType.RAM, "col_n": "Зеленый", "score": 120, "col": Color("#16a34a"), "sock": "", "ram": "DDR3", "style": ""},
		{"name": "A400 240GB", "brand": "KingSton", "type": PartData.PartType.SSD, "col_n": "Черный", "score": 150, "col": Color("#334155"), "sock": "", "ram": "", "style": ""},
		{"name": "БП 500W Office", "brand": "AeroCooler", "type": PartData.PartType.PSU, "col_n": "Черный", "score": 0, "col": Color("#475569"), "sock": "", "ram": "", "style": ""}
	]
	has_thermal_paste = true
	for op in old_parts:
		var d = PartData.new()
		d.part_name = op["name"]; d.brand = op["brand"]; d.type = op["type"]
		d.color_name = op["col_n"]; d.performance_score = op["score"]
		d.socket = op["sock"]; d.ram_type = op["ram"]; d.case_style = op["style"]
		install_part_visual(d, op["col"], true)
	trigger_info("🛠️ ПК клиента на столе! Установите мощную видеокарту (и замените детали при нужде)!")

func clear_workbench():
	for child in get_children():
		if not (child is StaticBody3D or child is CanvasLayer):
			child.queue_free()
	for k in installed_parts:
		installed_parts[k] = null
	part_nodes.clear()
	fans_count = 0
	mobo_node = null
	has_thermal_paste = false
	cables_connected = false
	os_installed = false
	overclock_bonus = 0

func send_pc_to_second_floor():
	var total_score = overclock_bonus + fans_count * 90
	for k in installed_parts:
		total_score += installed_parts[k].performance_score
	var pc_summary = {
		"title": installed_parts["cpu"].part_name + " + " + installed_parts["gpu"].part_name,
		"score": total_score,
		"case_color": installed_parts["case"].color_name
	}
	var gm = get_tree().get_first_node_in_group("game_manager")
	if gm:
		gm.register_finished_pc(pc_summary)
	clear_workbench()

func install_part(part: PartData, is_upgrade_replace: bool = false) -> bool:
	if part.type != PartData.PartType.CASE and installed_parts["case"] == null:
		trigger_error("Сначала поставьте корпус на стол!")
		return false
	if part.socket == "FAN":
		if fans_count >= 3:
			trigger_error("Максимум 3 дополнительных вентилятора!")
			return false
		fans_count += 1
		return true

	var type_key = get_key_by_type(part.type)
	if installed_parts[type_key] != null:
		if is_upgrade_replace and part_nodes.has(type_key) and is_instance_valid(part_nodes[type_key]):
			part_nodes[type_key].queue_free()
		else:
			trigger_error("Эта деталь уже установлена!")
			return false

	if part.type in [PartData.PartType.CPU, PartData.PartType.COOLER, PartData.PartType.RAM, PartData.PartType.GPU, PartData.PartType.SSD] and installed_parts["motherboard"] == null:
		trigger_error("Сначала установите материнскую плату!")
		return false
	if part.type == PartData.PartType.COOLER:
		if installed_parts["cpu"] == null:
			trigger_error("Сначала установите процессор!")
			return false
		if not has_thermal_paste:
			trigger_error("Сначала нанесите термопасту на процессор!")
			return false
	if part.type == PartData.PartType.CPU and part.socket != installed_parts["motherboard"].socket:
		trigger_error("Сокет " + part.socket + " не подходит к плате " + installed_parts["motherboard"].socket)
		return false
	if part.type == PartData.PartType.RAM and part.ram_type != "" and installed_parts["motherboard"].ram_type != "":
		if part.ram_type != installed_parts["motherboard"].ram_type:
			trigger_error("Плата требует " + installed_parts["motherboard"].ram_type + ", а у вас " + part.ram_type)
			return false
	installed_parts[type_key] = part
	return true

func install_part_visual(part: PartData, color: Color, skip_warehouse: bool = false) -> bool:
	var gm = get_tree().get_first_node_in_group("game_manager")
	var can_replace = (gm != null and gm.current_order.get("order_type", "NEW") == "UPGRADE")
	if not install_part(part, can_replace):
		return false
	var visual = PartModels.build_visual_model(part, color)
	
	if part.socket == "FAN":
		var f_idx = fans_count - 1
		if f_idx == 0: visual.position = Vector3(0.0, 0.33, -0.195)
		else:
			visual.position = Vector3(0.0, 0.41, -0.05 + f_idx * 0.11)
			visual.rotation_degrees = Vector3(90, 0, 0)
		add_child(visual)
		if not skip_warehouse and gm:
			gm.consume_part_from_warehouse(part.part_name)
		var radio_f = get_tree().get_first_node_in_group("audio_radio")
		if radio_f: radio_f.play_install_click()
		return true

	var type_key = get_key_by_type(part.type)
	if type_key != "":
		part_nodes[type_key] = visual

	match part.type:
		PartData.PartType.CASE:
			visual.position = Vector3.ZERO; add_child(visual)
		PartData.PartType.PSU:
			visual.position = Vector3(0.0, 0.068, -0.12); add_child(visual)
		PartData.PartType.MOTHERBOARD:
			visual.position = Vector3(-0.085, 0.265, -0.04)
			visual.rotation_degrees = Vector3(0, 0, -90)
			add_child(visual); mobo_node = visual
		PartData.PartType.CPU:
			visual.position = Vector3(-0.02, 0.008, -0.03); mobo_node.add_child(visual)
		PartData.PartType.COOLER:
			visual.position = Vector3(-0.02, 0.015, -0.03); mobo_node.add_child(visual)
		PartData.PartType.RAM:
			visual.position = Vector3(0.045, 0.011, -0.02); mobo_node.add_child(visual)
		PartData.PartType.SSD:
			visual.position = Vector3(-0.01, 0.009, 0.015); mobo_node.add_child(visual)
		PartData.PartType.GPU:
			visual.position = Vector3(0.01, 0.062, 0.02)
			visual.rotation_degrees = Vector3(0, 90, 90); mobo_node.add_child(visual)

	if not skip_warehouse and gm:
		gm.consume_part_from_warehouse(part.part_name)
	var radio = get_tree().get_first_node_in_group("audio_radio")
	if radio: radio.play_install_click()
	return true

func get_key_by_type(type: PartData.PartType) -> String:
	match type:
		PartData.PartType.CASE: return "case"
		PartData.PartType.MOTHERBOARD: return "motherboard"
		PartData.PartType.CPU: return "cpu"
		PartData.PartType.COOLER: return "cooler"
		PartData.PartType.RAM: return "ram"
		PartData.PartType.GPU: return "gpu"
		PartData.PartType.PSU: return "psu"
		PartData.PartType.SSD: return "ssd"
	return ""

func trigger_info(msg: String):
	trigger_error(msg)

func trigger_error(message: String):
	if error_label == null or error_panel == null:
		return
	error_label.text = message
	var viewport_width = get_viewport().get_visible_rect().size.x
	error_panel.position.x = viewport_width
	var tween = create_tween()
	tween.tween_property(error_panel, "position:x", viewport_width - error_panel.size.x - 20, 0.3).set_trans(Tween.TRANS_QUAD)
	tween.tween_interval(3.0)
	tween.tween_property(error_panel, "position:x", viewport_width, 0.3)
