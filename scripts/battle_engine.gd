extends Node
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

var current_phase: Phase = Phase.DRAW

var player_hp: int = STARTING_PLAYER_HP
var enemy_hp: int = STARTING_ENEMY_HP

var dice_bag: Array[Dictionary] = []
var hand_dice: Array[Dictionary] = []
var slot_dice: Array[Dictionary] = []

var rng := RandomNumberGenerator.new()

func _ready() -> void:
	rng.randomize()
	setup_new_battle(STARTING_ENEMY_HP)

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
			"id": "%s_%s" % [sides, i],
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
	if not can_move_to_slot():
		return
	if target_slot_idx < 0:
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

func unassign_die_from_slot(slot_idx: int) -> void:
	if not can_move_to_slot():
		return
	if slot_idx < 0 or slot_idx >= slot_dice.size():
		return
	if slot_dice[slot_idx].is_empty():
		return

	hand_dice.append(slot_dice[slot_idx])
	slot_dice[slot_idx] = {}
	emit_signal("hand_updated", hand_dice)
	emit_signal("slots_updated", slot_dice)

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
	# 示例敌方逻辑：与玩家同样投 4 个 d6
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
	# 平局不扣血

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
