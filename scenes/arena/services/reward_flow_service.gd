extends RefCounted
class_name RewardFlowService

# ============================================================================
# RewardFlowService - 波次奖励流程（阶段三：已强制直通商店）
# ============================================================================

var _wave_reward_system: Node = null
var _wave_reward_panel: Node = null
var _shop_flow_service: ShopFlowService = null
var _pending_shop_wave: int = -1

func setup(wave_reward_system: Node, wave_reward_panel: Node, shop_flow_service: ShopFlowService) -> void:
	_wave_reward_system = wave_reward_system
	_wave_reward_panel = wave_reward_panel
	_shop_flow_service = shop_flow_service

func handle_wave_completed(wave_number: int) -> bool:
	_pending_shop_wave = -1
	if _shop_flow_service == null:
		push_warning("[RewardFlowService] ShopFlowService 未初始化，无法进入商店")
		return false
	return _shop_flow_service.show_shop_for_wave(wave_number)

func on_reward_chosen(_reward_data: Dictionary) -> bool:
	if _pending_shop_wave < 0:
		return false
	if _shop_flow_service == null:
		return false
	var wave_number: int = _pending_shop_wave
	_pending_shop_wave = -1
	return _shop_flow_service.show_shop_for_wave(wave_number)
