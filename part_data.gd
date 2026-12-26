class_name PartData
extends Resource

enum PartType { CASE, MOTHERBOARD, CPU, COOLER, RAM, GPU, PSU, SSD, FAN }

@export var part_name: String = "Деталь"
@export var brand: String = "RigTech"
@export var type: PartType = PartType.CASE
@export var price: int = 100
@export var color_name: String = "Черный"
@export var performance_score: int = 500
@export var socket: String = "AM4"
@export var ram_type: String = "DDR4"
@export var power_watt: int = 65
@export var is_aio: bool = false
@export var case_style: String = "STANDARD"
