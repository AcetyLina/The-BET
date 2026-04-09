extends Node2D
class_name DieDrag

signal dropped_to_slot(die_id: String, slot_index: int)
signal dropped_to_hand(die_id: String)

@export var die_id: String = ""

@onready var sprite: Sprite2D = $Sprite2D

var _dragging := false
var _drag_offset := Vector2.ZERO
var _start_position := Vector2.ZERO

func setup(new_die_id: String, texture_2d: Texture2D) -> void:
	die_id = new_die_id
	sprite.texture = texture_2d

func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT:
		if event.pressed and _is_mouse_over_die():
			_dragging = true
			_drag_offset = global_position - get_global_mouse_position()
			_start_position = global_position
			z_index = 100
			get_viewport().set_input_as_handled()
		elif not event.pressed and _dragging:
			_dragging = false
			z_index = 0
			_try_snap_or_revert()
			get_viewport().set_input_as_handled()
	elif event is InputEventMouseMotion and _dragging:
		global_position = get_global_mouse_position() + _drag_offset
		get_viewport().set_input_as_handled()

func _is_mouse_over_die() -> bool:
	if sprite.texture == null:
		return false
	var local_mouse := to_local(get_global_mouse_position())
	var rect := Rect2(-sprite.texture.get_size() * 0.5, sprite.texture.get_size())
	return rect.has_point(local_mouse)

func _try_snap_or_revert() -> void:
	var slots := get_tree().get_nodes_in_group("dice_slot")
	var closest_slot: DiceSlot = null
	var closest_distance := INF

	for node in slots:
		if node is DiceSlot:
			var slot := node as DiceSlot
			var distance := global_position.distance_to(slot.get_snap_position())
			if distance < closest_distance:
				closest_distance = distance
				closest_slot = slot

	if closest_slot != null and closest_distance <= 90.0:
		global_position = closest_slot.get_snap_position()
		dropped_to_slot.emit(die_id, closest_slot.slot_index)
		return

	global_position = _start_position
	dropped_to_hand.emit(die_id)
