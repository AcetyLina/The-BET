extends Node2D
class_name BattleEngine

signal phase_changed(new_phase: Phase)
signal hand_updated(hand: Array[Dictionary])
signal slots_updated(slots: Array[Dictionary])
signal roll_finished(player_total: int, enemy_total: int)
signal hp_changed(player_hp: int, enemy_hp: int)
signal battle_over(player_won: bool)

enum Phase {
	DRAW,
	PREPARE,
	ROLL,
	RESOLVE,
}

const STARTING_PLAYER_HP := 3
const STARTING_ENEMY_HP := 6
const STARTING_SLOTS := 4
const STARTING_DRAW_COUNT := 6

@export var die_scene: PackedScene
@export var hand_anchor_path: NodePath
@export var slot_paths: Array[NodePath]
@export var d4_texture: Texture2D
@export var d6_texture: Texture2D
@export var d10_texture: Texture2D
@export var d12_texture: Texture2D
@export var hand_spacing: float = 110.0

var current_phase: Phase = Phase.DRAW

var player_hp: int = STARTING_PLAYER_HP
var enemy_hp: int = STARTING_ENEMY_HP

var dice_bag: Array[Dictionary] = []
var hand_dice: Array[Dictionary] = []
var slot_dice: Array[Dictionary] = []

var rng := RandomNumberGenerator.new()
var _hand_anchor: Node2D
var _slot_nodes: Array[DiceSlot] = []
var _die_nodes: Dictionary = {}

func _ready() -> void:
	rng.randomize()
	_cache_scene_nodes()
	hand_updated.connect(_refresh_hand_nodes)
	slots_updated.connect(_refresh_slot_nodes)
	setup_new_battle(STARTING_ENEMY_HP)

func _cache_scene_nodes() -> void:
	if not hand_anchor_path.is_empty():
		_hand_anchor = get_node_or_null(hand_anchor_path) as Node2D
	_slot_nodes.clear()
	for path in slot_paths:
		var slot := get_node_or_null(path) as DiceSlot
		if slot != null:
			_slot_nodes.append(slot)
	_slot_nodes.sort_custom(func(a: DiceSlot, b: DiceSlot): return a.slot_index < b.slot_index)

func setup_new_battle(enemy_starting_hp: int) -> void:
	player_hp = STARTING_PLAYER_HP
	enemy_hp = enemy_starting_hp
	slot_dice.clear()
	hand_dice.clear()
	_build_default_bag()
	start_draw_phase()
	emit_signal("hp_changed", player_hp, enemy_hp)

func _build_default_bag() -> void:
	dice_bag.clear()
	_add_dice_to_bag(4, 8)
	_add_dice_to_bag(6, 12)
	_add_dice_to_bag(10, 2)
	_add_dice_to_bag(12, 2)

func _add_dice_to_bag(sides: int, count: int) -> void:
	for i in count:
		dice_bag.append({
			"id": "d%s_%s" % [sides, i],
			"sides": sides,
			"face": 0,
			"effects": [],
		})

func start_draw_phase() -> void:
	_set_phase(Phase.DRAW)
	hand_dice.clear()
	slot_dice.clear()
	_draw_dice(STARTING_DRAW_COUNT)
	start_prepare_phase()

func _draw_dice(count: int) -> void:
	for _i in count:
		if dice_bag.is_empty():
			break
		var idx := rng.randi_range(0, dice_bag.size() - 1)
		hand_dice.append(dice_bag.pop_at(idx))
	emit_signal("hand_updated", hand_dice)

func start_prepare_phase() -> void:
	_set_phase(Phase.PREPARE)
	emit_signal("slots_updated", slot_dice)

func can_move_to_slot() -> bool:
	return current_phase == Phase.PREPARE

func assign_die_to_slot(die_id: String, target_slot_idx: int) -> void:
	if not can_move_to_slot() or target_slot_idx < 0:
		return

	_ensure_slot_capacity(target_slot_idx + 1)
	var hand_idx := _find_die_index(hand_dice, die_id)
	if hand_idx == -1:
		return

	var selected_die := hand_dice[hand_idx]
	hand_dice.remove_at(hand_idx)

	if slot_dice[target_slot_idx].is_empty():
		slot_dice[target_slot_idx] = selected_die
	else:
		var swapped_die := slot_dice[target_slot_idx]
		slot_dice[target_slot_idx] = selected_die
		hand_dice.append(swapped_die)

	emit_signal("hand_updated", hand_dice)
	emit_signal("slots_updated", slot_dice)

func unassign_die_by_id(die_id: String) -> void:
	if not can_move_to_slot():
		return
	for i in slot_dice.size():
		if slot_dice[i].is_empty():
			continue
		if slot_dice[i].get("id", "") == die_id:
			hand_dice.append(slot_dice[i])
			slot_dice[i] = {}
			emit_signal("hand_updated", hand_dice)
			emit_signal("slots_updated", slot_dice)
			return

func can_start_roll() -> bool:
	if current_phase != Phase.PREPARE:
		return false
	var occupied := 0
	for die_data in slot_dice:
		if not die_data.is_empty():
			occupied += 1
	return occupied == STARTING_SLOTS

func start_roll_phase() -> void:
	if not can_start_roll():
		push_warning("需要先放满 4 个骰子才能投掷。")
		return
	_set_phase(Phase.ROLL)

	var player_total := 0
	for i in slot_dice.size():
		if slot_dice[i].is_empty():
			continue
		var rolled := rng.randi_range(1, slot_dice[i]["sides"])
		slot_dice[i]["face"] = rolled
		player_total += rolled

	var enemy_total := _roll_enemy_total()
	emit_signal("slots_updated", slot_dice)
	emit_signal("roll_finished", player_total, enemy_total)
	start_resolve_phase(player_total, enemy_total)

func _roll_enemy_total() -> int:
	var total := 0
	for _i in STARTING_SLOTS:
		total += rng.randi_range(1, 6)
	return total

func start_resolve_phase(player_total: int, enemy_total: int) -> void:
	_set_phase(Phase.RESOLVE)
	if player_total > enemy_total:
		enemy_hp -= 1
	elif player_total < enemy_total:
		player_hp -= 1

	emit_signal("hp_changed", player_hp, enemy_hp)

	if enemy_hp <= 0:
		emit_signal("battle_over", true)
		return
	if player_hp <= 0:
		emit_signal("battle_over", false)
		return

	start_draw_phase()

func _set_phase(next_phase: Phase) -> void:
	current_phase = next_phase
	emit_signal("phase_changed", current_phase)

func _ensure_slot_capacity(required: int) -> void:
	if slot_dice.size() >= required:
		return
	while slot_dice.size() < max(STARTING_SLOTS, required):
		slot_dice.append({})

func _find_die_index(pool: Array[Dictionary], die_id: String) -> int:
	for i in pool.size():
		if pool[i].get("id", "") == die_id:
			return i
	return -1

func _texture_for_sides(sides: int) -> Texture2D:
	match sides:
		4:
			return d4_texture
		6:
			return d6_texture
		10:
			return d10_texture
		12:
			return d12_texture
		_:
			return null

func _refresh_hand_nodes(_hand: Array[Dictionary]) -> void:
	for die_data in hand_dice:
		var die_id: String = die_data["id"]
		var die_node := _ensure_die_node(die_id, die_data["sides"])
		if _hand_anchor != null:
			die_node.reparent(_hand_anchor)
	var to_remove: Array[String] = []
	for die_id in _die_nodes.keys():
		if _find_die_index(hand_dice, die_id) == -1 and _find_die_in_slots(die_id) == -1:
			(_die_nodes[die_id] as Node).queue_free()
			to_remove.append(die_id)
	for die_id in to_remove:
		_die_nodes.erase(die_id)
	_layout_hand_dice()

func _layout_hand_dice() -> void:
	if _hand_anchor == null:
		return
	for i in hand_dice.size():
		var die_id: String = hand_dice[i]["id"]
		if not _die_nodes.has(die_id):
			continue
		(_die_nodes[die_id] as Node2D).position = Vector2(i * hand_spacing, 0)

func _refresh_slot_nodes(_slots: Array[Dictionary]) -> void:
	for slot in _slot_nodes:
		slot.set_occupied_die("")

	for i in slot_dice.size():
		if i >= _slot_nodes.size() or slot_dice[i].is_empty():
			continue
		var die_data := slot_dice[i]
		var die_id: String = die_data["id"]
		var die_node := _ensure_die_node(die_id, die_data["sides"])
		die_node.reparent(self)
		die_node.global_position = _slot_nodes[i].get_snap_position()
		_slot_nodes[i].set_occupied_die(die_id)

func _ensure_die_node(die_id: String, sides: int) -> DieDrag:
	if _die_nodes.has(die_id):
		return _die_nodes[die_id] as DieDrag
	if die_scene == null:
		push_error("die_scene 未设置，无法实例化骰子节点")
		return null
	var die_node := die_scene.instantiate() as DieDrag
	die_node.name = die_id
	die_node.setup(die_id, _texture_for_sides(sides))
	die_node.dropped_to_slot.connect(assign_die_to_slot)
	die_node.dropped_to_hand.connect(unassign_die_by_id)
	if _hand_anchor != null:
		_hand_anchor.add_child(die_node)
	else:
		add_child(die_node)
	_die_nodes[die_id] = die_node
	return die_node

func _find_die_in_slots(die_id: String) -> int:
	for i in slot_dice.size():
		if slot_dice[i].is_empty():
			continue
		if slot_dice[i].get("id", "") == die_id:
			return i
	return -1
