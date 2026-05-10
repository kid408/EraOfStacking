extends PlayerBase
class_name PlayerShadowbinder

var skill_manager: SkillManager

func _ready() -> void:
	super._ready()
	skill_manager = SkillManager.new(self)
	skill_manager.debug_mode = false
	add_child(skill_manager)
	skill_manager.load_skills_from_config("shadowbinder")

func _handle_input(delta: float) -> void:
	move_dir = Input.get_vector("move_left", "move_right", "move_up", "move_down")
	if can_move():
		var current_speed = speed
		if has_meta("buff_speed_boost"):
			current_speed *= (1.0 + get_meta("buff_speed_boost"))
		position += move_dir * current_speed * delta
	if skill_manager and Input.is_action_just_pressed("click_left"):
		skill_manager.execute_skill("lmb")
