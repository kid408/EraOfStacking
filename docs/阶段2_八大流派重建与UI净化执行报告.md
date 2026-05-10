# 阶段2：八大流派重建与 UI 净化执行报告

## 1. 角色配置重建

- 已将 `config/player/player_config.csv` 收敛为 8 名启用角色，且仅这 8 名 `enabled=1`：
- `wind` / 疾风 / `dodge_agility`
- `ember` / 余烬 / `fire_burn`
- `abyssal` / 渊铠 / `shield_reflect`
- `nightbane` / 夜鸩 / `poison_dot`
- `flashblade` / 瞬刃 / `combo_strike`
- `shadowbinder` / 缚影 / `cc_mixed`
- `bloodpact` / 血契 / `lifesteal_regen`
- `lone_edge` / 孤锋 / `crit_burst`

## 2. 角色脚本与资源映射

- 已新增玩家脚本：
- `scenes/unit/players/player_ember.gd`
- `scenes/unit/players/player_abyssal.gd`
- `scenes/unit/players/player_nightbane.gd`
- `scenes/unit/players/player_flashblade.gd`
- `scenes/unit/players/player_shadowbinder.gd`
- `scenes/unit/players/player_bloodpact.gd`
- `scenes/unit/players/player_lone_edge.gd`
- `wind` 继续使用 `scenes/unit/players/player_wind.gd`
- 所有新脚本统一继承 `PlayerBase`，仅保留 `WASD + 左键 Dash`
- `config/player/player_visual.csv` 已同步为 8 角色可视配置
- `config/player/player_skill_bindings.csv` 已同步为 8 角色仅保留 `slot_lmb=skill_dash`

## 3. 选人界面净化

- 已修改 `scenes/ui/selection_panel/selection_panel.gd`
- 角色列表不再按旧 `origin_tag` 四组分栏，改为直接平铺显示 8 名角色
- 右侧详情面板删除了旧能量/技能文案拼接：
- 已移除 `最大能量`
- 已移除 `初始能量`
- 已移除 `能量恢复`
- 已移除 `Q 技能消耗`
- 已移除 `E 技能消耗`
- 已移除 `F/Q/E` 技能详情读取逻辑
- 详情面板当前仅保留：
- `生命值`
- `生命恢复`
- `最大护甲`
- `移动速度`
- `description`
- 面板副标题优先显示 `faction_tag`
- 已修改 `scenes/ui/selection_panel/selection_panel.tscn`
- 已删除 `SkillColumn`
- 已删除 `SkillDescription`

## 4. 开局武器限制

- `max_selected_players=1` 保持单角色开局
- `config/player/player_available_weapons.csv` 已扩展为 5 列候选武器
- 8 个角色均已配置 5 把候选武器
- `autoloads/config_manager.gd` 中 `get_player_available_weapon_types()` 已从读取 `1..4` 改为读取 `1..5`
- 选中武器后会刷新候选框高亮，确保 UI 反馈与缓存一致
- 进入 Arena 时仍只装配 1 把起始武器，来源于 `Global.selected_player_weapons[player_id]`

## 5. 验证

- 导入检查日志：`docs/stage2_import_check.log`
- 启动检查日志：`docs/stage2_startup_check.log`
- Arena 烟测日志：`docs/stage2_arena_check.log`
- 本次无头启动已确认：
- `player_config.csv` 读取为 8 条记录
- `player_visual.csv` 读取为 8 条记录
- `player_skill_bindings.csv` 读取为 8 条记录
- `player_available_weapons.csv` 读取为 8 条记录
- `ember + wand` 已能从临时入口成功进入 Arena，角色脚本、武器装配、HUD 初始化链路正常
- 启动日志未发现 `ERROR`、`Parse Error`、`Script Error`

## 6. 仍需注意

- `BondUILoader` / `BondManager` / `ResonanceRuntimeService` 仍保留对旧 32 角色池和旧羁绊体系的依赖，这一层这次没有重构，只做了兼容保留。
- 本次验收覆盖的是“项目可启动、8 角色可加载、选人 UI 干净、单武器选择链路可走通”。如果你下一阶段要彻底废掉旧羁绊体系，必须单独动 `origin/mastery/tactic` 全链路。
