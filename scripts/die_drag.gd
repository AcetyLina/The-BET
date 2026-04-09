extends Control
class_name DieDrag

signal request_assign(die_id: String, slot_index: int)
signal request_unassign(slot_index: int)

@export var die_id: String = ""
@export var source_slot_index: int = -1

var _dragging := false
var _drag_offset := Vector2.ZERO
var _start_position := Vector2.ZERO

func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_STOP

func _gui_input(event: InputEvent) -> void:
	if event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT:
		if event.pressed:
			_dragging = true
			_drag_offset = get_global_mouse_position() - global_position
			_start_position = global_position
			z_index = 100
		else:
			if _dragging:
				_dragging = false
				z_index = 0
				_try_snap_or_revert()
	elif event is InputEventMouseMotion and _dragging:
		global_position = get_global_mouse_position() - _drag_offset

func _try_snap_or_revert() -> void:
	var slots := get_tree().get_nodes_in_group("dice_slot")
	var closest_slot: Control = null
	var closest_distance := INF

	for node in slots:
		if node is Control:
			var slot := node as Control
			var distance := global_position.distance_to(slot.global_position)
			if distance < closest_distance:
				closest_distance = distance
				closest_slot = slot

	if closest_slot != null and closest_distance <= 80.0:
		global_position = closest_slot.global_position
		request_assign.emit(die_id, closest_slot.get("slot_index"))
		return

	global_position = _start_position
	if source_slot_index >= 0:
		request_unassign.emit(source_slot_index)
