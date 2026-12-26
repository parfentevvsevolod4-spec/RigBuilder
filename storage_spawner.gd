extends Node3D

const SHELF_ZONES = {
	PartData.PartType.CASE: {"x": -3.0, "z": -0.8},
	PartData.PartType.GPU: {"x": 3.0, "z": -0.8},
	PartData.PartType.MOTHERBOARD: {"x": -3.0, "z": -2.15},
	PartData.PartType.COOLER: {"x": 3.0, "z": -2.15},
	PartData.PartType.FAN: {"x": 3.0, "z": -2.15},
	PartData.PartType.PSU: {"x": -3.0, "z": -3.5},
	PartData.PartType.CPU: {"x": 3.0, "z": -3.5},
	PartData.PartType.SSD: {"x": -3.0, "z": -4.65},
	PartData.PartType.RAM: {"x": 3.0, "z": -4.65}
}

var type_counts = {}

func _ready():
	add_to_group("storage_spawner")

func spawn_purchased_part(item_dict: Dictionary):
	var d = PartData.new()
	d.part_name = item_dict["name"]
	d.brand = item_dict["brand"]
	d.type = item_dict["type"]
	d.price = item_dict["price"]
	d.color_name = item_dict["col_n"]
	d.performance_score = item_dict["score"]
	d.socket = item_dict.get("sock", "")
	d.ram_type = item_dict.get("ram", "")
	d.is_aio = item_dict.get("aio", false)
	d.case_style = item_dict.get("style", "STANDARD")
	
	var count = type_counts.get(d.type, 0)
	type_counts[d.type] = count + 1
	
	var zone = SHELF_ZONES.get(d.type, {"x": 0.0, "z": 3.85})
	var shelf_level = 0.27 if (count % 6) < 3 else 0.72
	var offset_x = -0.6 + (count % 3) * 0.6
	
	var p = PickupPart.new()
	p.position = Vector3(zone["x"] + offset_x, shelf_level, zone["z"])
	add_child(p)
	p.setup(d, Color(item_dict["col_hex"]))
