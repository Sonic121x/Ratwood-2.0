// 每次移速重新计算后只乘一次，重复命中仅刷新状态期限。
/datum/status_effect/z121_arrow_frost
	id = "z121_arrow_frost"
	duration = 5 SECONDS
	tick_interval = -1
	status_type = STATUS_EFFECT_REFRESH
	alert_type = /atom/movable/screen/alert/status_effect/z121_arrow_frost
	var/slow_factor = 1.25

/datum/status_effect/z121_arrow_frost/on_creation(mob/living/new_owner, frost_duration = null)
	if(!isnull(frost_duration))
		duration = frost_duration
	return ..()

/datum/status_effect/z121_arrow_frost/refresh(mob/living/new_owner, frost_duration = null)
	// 短时命中不能提前解除已有的霜缚。
	duration = max(duration, world.time + (frost_duration || initial(duration)))

/datum/status_effect/z121_arrow_frost/on_apply()
	var/datum/component/z121_arrow_slow/slow = owner.GetComponent(/datum/component/z121_arrow_slow)
	if(!slow)
		slow = owner.AddComponent(/datum/component/z121_arrow_slow)
	slow.set_factor(src, slow_factor)
	return TRUE

/datum/status_effect/z121_arrow_frost/on_remove()
	var/datum/component/z121_arrow_slow/slow = owner.GetComponent(/datum/component/z121_arrow_slow)
	slow?.set_factor(src, 0)
	return ..()

// 霜缚、蛛丝和水相共用一个移速修正；任一来源解除时重新选择剩余的最大值。
/datum/component/z121_arrow_slow
	dupe_mode = COMPONENT_DUPE_UNIQUE
	var/list/factors = list()
	var/factor = 1
	var/hostile_delay
	var/datum/weakref/ai_ref
	var/ai_delay

/datum/component/z121_arrow_slow/Initialize()
	if(!isliving(parent))
		return COMPONENT_INCOMPATIBLE
	RegisterSignal(parent, COMSIG_MOB_MOVESPEED_UPDATED, PROC_REF(slow_movement))

/datum/component/z121_arrow_slow/proc/set_factor(datum/status_effect/source, value)
	if(value)
		factors[source] = value
	else
		factors -= source
	var/strongest = 1
	for(var/effect in factors)
		strongest = max(strongest, factors[effect])
	if(strongest != factor)
		update_delay(strongest)
	if(!length(factors))
		qdel(src)

/datum/component/z121_arrow_slow/proc/slow_movement(mob/source)
	SIGNAL_HANDLER
	source.cached_multiplicative_slowdown *= factor

/datum/component/z121_arrow_slow/proc/update_delay(new_factor)
	var/mob/living/victim = parent
	var/datum/ai_controller/previous_ai = ai_ref?.resolve()
	if(previous_ai && previous_ai.movement_delay == ai_delay * factor)
		previous_ai.movement_delay = ai_delay
	var/datum/ai_controller/controller = victim.ai_controller
	if(controller)
		ai_ref = WEAKREF(controller)
		ai_delay = controller.movement_delay
		controller.movement_delay *= new_factor
	if(istype(victim, /mob/living/simple_animal/hostile))
		var/mob/living/simple_animal/hostile/hostile = victim
		if(!isnull(hostile_delay) && hostile.move_to_delay == hostile_delay * factor)
			hostile.move_to_delay = hostile_delay
		hostile_delay = hostile.move_to_delay
		hostile.move_to_delay *= new_factor
		if(!hostile.client && !hostile.ai_controller && hostile.stat == CONSCIOUS && hostile.approaching_target && hostile.target)
			hostile.Goto(hostile.target, hostile.move_to_delay, hostile.minimum_distance)
	factor = new_factor
	victim.update_movespeed()

/datum/component/z121_arrow_slow/Destroy()
	if(!QDELETED(parent) && factor != 1)
		update_delay(1)
	UnregisterSignal(parent, COMSIG_MOB_MOVESPEED_UPDATED)
	return ..()

/atom/movable/screen/alert/status_effect/z121_arrow_frost
	name = "霜缚"
	desc = "残留的寒意缠住了我的脚步。"
	icon_state = "debuff"
