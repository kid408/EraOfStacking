# 阶段3：榨汁机引擎与 Hub 改造执行报告

## 已完成修改

### 1. 数值底座与波次时长
- 在 `scenes/arena/spawner.gd` 中强制将第 1 波时长设为 `30.0` 秒。
- 在 `scenes/unit/players/player_base.gd` 中将角色基础：
  - `health *= 100`
  - `damage *= 100`
  - `max_armor *= 100`
- 同步修正了 `autoloads/global.gd` 的角色状态初始化与波次回满逻辑，避免切波/切人后把放大后的生命与护甲打回旧值。

### 2. 截断免费波次奖励链路
- 重写 `scenes/arena/services/reward_flow_service.gd`。
- `handle_wave_completed(wave_number)` 现在不再触发 `wave_reward_system.check_wave_reward()`。
- 波次结算后直接进入 `_shop_flow_service.show_shop_for_wave(wave_number)`。

### 3. 商店改为每波必开
- 在 `scenes/arena/services/shop_flow_service.gd` 中将：
  - `SHOP_INTERVAL_WAVES = 2`
  - 改为 `SHOP_INTERVAL_WAVES = 1`

### 4. 商店池净化
- 在 `autoloads/shop_manager.gd` 中新增白名单：
  - `equipment`
  - `consumable`
  - `emblem`
- 生成与购买时都做了类型强校验，阻断非法商品类型回流。
- 当前局内商店不再允许刷出“新角色/招募队友”商品。

### 5. 5 秒后台榨汁机
- 在 `scenes/arena/arena_core.gd` 中动态创建 `ExtractionTimer`：
  - 名称：`ExtractionTimer`
  - `wait_time = 5.0`
- 定时器每次触发时：
  - 检查 `WarehouseManager.warehouse_items`
  - 若仓库非空，则随机抽取 3 次（允许重复）
  - 每次命中后执行：
    - `damage += 100`
    - `health += 1000`
    - 同步 `HealthComponent.max_health/current_health`
- 加成是静默执行，不会在屏幕中央生成额外跳字。

### 6. Hub 融合与删卡通胀
- 重做 `scenes/ui/shop_panel/shop_panel.tscn` 与 `scenes/ui/shop_panel/shop_panel.gd`。
- 商店面板下方新增 Hub 区域，包含：
  - 仓库格子
  - 当前角色属性摘要
  - 当前主武器槽展示
- 在 `autoloads/global.gd` 中新增：
  - `delete_cost = 15`
  - `delete_cost_changed`
  - `inflate_delete_cost()`
  - `reset_delete_cost()`
- 删卡逻辑：
  - 点击 Hub 中仓库物品即可删除
  - 若局内金币不足则拒绝
  - 成功后执行：
    - `RunStateService.spend_run_gold(delete_cost)`
    - `WarehouseManager.remove_item(slot_index)`
    - `delete_cost = floor(delete_cost * 1.5)`
- 删除物品不会回退榨汁机带来的攻击与生命累加。

### 7. 仓库状态刷新
- 在 `autoloads/warehouse_manager.gd` 中新增 `warehouse_changed(items)` 信号。
- 新增、删除、清空、读档恢复后都会主动刷新 UI。

## 验证结果

### 通过项
- `--import` 成功。
- 启动烟测成功，日志文件：
  - `docs/stage3_startup_check.log`
  - `docs/stage3_arena_smoke.log`
  - `docs/stage3_smoke.log`
- 自动烟测已确认：
  - 第 1 波为 30 秒
  - 玩家基础攻击与生命已放大
  - 5 秒榨汁机可提升攻击与生命
  - 波次结束后直接进入商店
  - 商店商品类型仅为 `equipment / consumable / emblem`
  - Hub 中删卡可扣费并按公式上涨价格

### 残留问题
- 日志里仍有旧资源 UID 警告：
  - `res://scenes/unit/enemy/enemy_generic.tscn`
- 这是旧资源引用问题，不是本阶段改动引入的致命错误。
- 烟测退出时有 Godot 常见的对象泄漏告警，但本轮关键功能验证已通过。
