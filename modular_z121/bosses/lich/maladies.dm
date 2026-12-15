/datum/status_effect/debuff/z121_lich_wither
	id = "z121_lich_wither"
	alert_type = /atom/movable/screen/alert/status_effect/debuff/z121_lich_wither
	status_type = STATUS_EFFECT_UNIQUE
	duration = 6 SECONDS
	effectedstats = list(STATKEY_STR = -2, STATKEY_SPD = -2, STATKEY_CON = -2, STATKEY_WIL = -2)

/atom/movable/screen/alert/status_effect/debuff/z121_lich_wither
	name = "枯萎诅咒"
	desc = "大巫妖的诅咒正在侵蚀我的身体和意志。"
	icon_state = "debuff"

/datum/status_effect/debuff/z121_lich_chill
	id = "z121_lich_chill"
	alert_type = /atom/movable/screen/alert/status_effect/debuff/z121_lich_chill
	status_type = STATUS_EFFECT_REFRESH
	duration = 2 SECONDS
	effectedstats = list(STATKEY_SPD = -1)

/atom/movable/screen/alert/status_effect/debuff/z121_lich_chill
	name = "坟墓寒雾"
	desc = "刺骨的寒雾缠住了我的双腿。"
	icon_state = "chilled"

/datum/z121_lich_controller
	var/list/maladies = list()

/datum/z121_lich_controller/proc/apply_wither(mob/living/victim)
	apply_malady(victim, /datum/status_effect/debuff/z121_lich_wither)

/datum/z121_lich_controller/proc/apply_chill(mob/living/victim)
	apply_malady(victim, /datum/status_effect/debuff/z121_lich_chill)

// 按实例跟踪，防止多只巫妖互相续期或清除别人的效果。属性上下限与恢复交给原生状态系统。
/datum/z121_lich_controller/proc/apply_malady(mob/living/victim, effect_type)
	if(QDELETED(victim) || victim.stat == DEAD)
		return
	var/datum/status_effect/effect = victim.has_status_effect(effect_type)
	if(effect)
		if((effect in maladies) && effect.status_type == STATUS_EFFECT_REFRESH)
			effect.refresh()
		return
	effect = victim.apply_status_effect(effect_type)
	if(!effect || QDELETED(effect))
		return
	maladies += effect
	RegisterSignal(effect, COMSIG_QDELETING, PROC_REF(on_malady_removed))

/datum/z121_lich_controller/proc/on_malady_removed(datum/status_effect/effect)
	SIGNAL_HANDLER
	maladies -= effect

/datum/z121_lich_controller/proc/clear_maladies()
	for(var/datum/status_effect/effect as anything in maladies.Copy())
		qdel(effect)
	maladies.Cut()

// 伤害与控制共用这次力量判定。适应仅免疫控制，且不因适应期间再次命中而延长。
/datum/z121_lich_controller/proc/apply_pressure(mob/living/victim)
	var/resisted = victim.STASTR > 15
	var/last_crush = victim.mob_timers[MT_GRAVITY_ADAPTATION]
	if(last_crush && world.time < last_crush + GRAVITY_ADAPTATION_COOLDOWN)
		to_chat(victim, span_notice("我已适应重力，稳住了身形！"))
		return resisted
	victim.mob_timers[MT_GRAVITY_ADAPTATION] = world.time
	if(resisted)
		victim.OffBalance(1 SECONDS)
	else
		victim.Knockdown(0.5 SECONDS)
	return resisted
