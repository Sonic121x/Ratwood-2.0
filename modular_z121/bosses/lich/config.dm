// 战斗参数只作用于大巫妖的独立遭遇。时间均使用世界时间，不依赖处理帧数。
/datum/z121_lich_controller
	var/const/opening_delay = 2 SECONDS
	var/const/reset_delay = 30 SECONDS
	var/const/transition_delay = 1.5 SECONDS
	var/const/immortal_duration = 15 SECONDS
	var/const/judgment_duration = 6.5 SECONDS
	var/const/immortal_fraction = 0.15
	var/const/major_interval = 3 SECONDS
	var/const/first_hit_lock = 5 SECONDS
	var/const/search_duration = 5 SECONDS
	var/const/patrol_tile_limit = 256
	var/const/patrol_step_limit = 32
	var/const/regeneration_delay = 20 SECONDS
	var/const/regeneration_amount = 33
	var/const/bolt_interval = 4 SECONDS
	var/const/entry_threat = 20
	var/const/close_threat = 30
	var/const/focus_threat = 25
	var/const/switch_ratio = 1.25
	var/const/threat_decay = 0.95

/datum/z121_lich_controller/proc/health_phase()
	var/fraction = boss.health / boss.maxHealth
	if(fraction <= immortal_fraction)
		return 4
	if(fraction <= 0.40)
		return 3
	if(fraction <= 0.70)
		return 2
	return 1
