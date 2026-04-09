# The-BET（Godot 2D 骰子对战原型）

这版代码已经补齐“可直接运行测试”的场景与实例化流程：

- `scenes/battle_engine.tscn`：战斗主场景（含 4 个槽位）
- `scenes/die.tscn`：单个骰子预制体（`Die` + `Sprite2D`）
- `scripts/battle_engine.gd`：核心规则 + 节点实例化/回收/摆放
- `scripts/die_drag.gd`：鼠标拖拽、吸附槽位
- `scripts/dice_slot.gd`：槽位脚本（索引与吸附点）

## 1) 你现在可以直接跑起来

1. 打开 `res://scenes/battle_engine.tscn`。
2. 点击运行（F6/F5）。
3. 开局会自动从 24 颗骰子里抽 6 颗并实例化到手牌区。
4. 鼠标左键按住骰子拖到槽位，松开自动吸附。
5. 你可以在调试控制台调用：`start_roll_phase()` 测试投掷与结算（要求 4 个槽位都放满）。

## 2) 替换成你的 4 类骰子贴图

在 `BattleEngine` 节点 Inspector 中设置：

- `d4_texture`
- `d6_texture`
- `d10_texture`
- `d12_texture`

`battle_engine.gd` 会根据骰子面数自动匹配对应贴图实例化。

## 3) 你已有场景结构时，怎么“引入节点和实例化”

如果你已经有自己的 `battle_engine.tscn` 和 `die.tscn`：

1. **BattleEngine 根节点挂载** `scripts/battle_engine.gd`。
2. 在 Inspector 里设置：
   - `die_scene = 你的 die.tscn`
   - `hand_anchor_path = 你的手牌容器 Node2D`
   - `slot_paths = [Slot0, Slot1, Slot2, Slot3]`
3. 4 个槽位节点挂载 `scripts/dice_slot.gd`，并设置 `slot_index=0..3`。
4. 你的 `die.tscn` 根节点挂载 `scripts/die_drag.gd`，并保证其下有 `Sprite2D` 子节点。

这样 `BattleEngine` 会在 `hand_updated/slots_updated` 时自动实例化和移动骰子节点，不需要你手动 add_child 每个骰子。

## 4) 当前规则对应需求

- 小局四阶段：抽取 → 准备 → 投掷 → 结算
- 骰袋：8d4 + 12d6 + 2d10 + 2d12（共 24）
- 开局抽 6
- 准备阶段：拖拽上 4 槽位；目标槽已有骰子会自动换回手牌
- 结算：胜利敌人 -1 HP，失败玩家 -1 HP，玩家初始 3 HP

## 5) 下一步建议（可选）

- 增加 UI 按钮调用 `start_roll_phase()`，而不是在控制台调用。
- 给 `BattleEngine` 增加文本显示（阶段、总点数、双方 HP）。
- 敌方投掷逻辑目前是示例 4d6，可替换为独立敌人骰袋。
