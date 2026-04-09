extends Control
class_name DiceSlot

@export var slot_index: int = 0

var occupied_die_id: String = ""

func _ready() -> void:
	add_to_group("dice_slot")

func get_snap_position() -> Vector2:
	return global_position + (size * 0.5)

func set_occupied_die(die_id: String) -> void:
	occupied_die_id = die_id
