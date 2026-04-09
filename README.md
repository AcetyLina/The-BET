# The-BET（Godot 2D 核心玩法原型）

本仓库提供一个可直接放入 Godot 4 项目的核心玩法逻辑脚本，覆盖需求中的：

- 四阶段流程：抽取 → 准备 → 投掷 → 结算
- 初始骰子袋构成（24 颗）与开局抽 6
- 准备阶段 4 槽位上骰与换位逻辑（程序层）
- 投掷比大小并按胜负扣血

## 脚本说明

- `scripts/battle_engine.gd`
  - 回合阶段状态机与核心规则。
  - 维护骰袋、手牌区、投掷槽位。
  - 提供 `assign_die_to_slot` / `unassign_die_from_slot` 接口用于 UI 拖拽绑定。
  - 结算规则：
    - 玩家点数和 > 敌人：敌方 HP -1
    - 玩家点数和 < 敌人：我方 HP -1
    - 平局：不掉血

- `scripts/die_drag.gd`
  - 示例拖拽组件：左键按住拿起、松开尝试吸附槽位。
  - 槽位需要放入 group：`dice_slot`，并提供属性 `slot_index`。
  - 若落点靠近槽位则触发 `request_assign(die_id, slot_index)`。

## 最小接入步骤（Godot 4）

1. 创建一个场景，根节点挂载 `BattleEngine`（`battle_engine.gd`）。
2. 准备 UI：手牌区容器、4 个槽位控件（加入 `dice_slot` 分组并设置 `slot_index=0..3`）。
3. 每个骰子 UI 节点挂 `DieDrag`，并连接信号：
   - `request_assign -> BattleEngine.assign_die_to_slot`
   - `request_unassign -> BattleEngine.unassign_die_from_slot`
4. 监听 `BattleEngine` 信号刷新界面：
   - `hand_updated`
   - `slots_updated`
   - `phase_changed`
   - `hp_changed`
   - `battle_over`
5. 在准备阶段，按钮触发 `start_roll_phase()` 进入投掷与结算。

## 后续建议

- 敌人 AI 当前是示例（4d6），可扩展为敌方骰袋/技能系统。
- 可增加“准备阶段可用效果”的卡牌/被动系统，在 `Phase.PREPARE` 中注入。
- 建议把骰子数据改为 `Resource`，便于做稀有度、词条和持久化。
