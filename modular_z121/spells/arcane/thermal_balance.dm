/datum/action/cooldown/spell/z121/invoked/thermal_balance
	name = "恒温术"
	desc = "将一缕春风系于心间，遇寒则暖，遇暑则凉。相传，最初领悟此术的法师，只是厌倦了每逢换季便要添置新袍的麻烦。"
	button_icon = 'modular_z121/icon/custompell.dmi'
	button_icon_state = "thermal_balance"
	spell_tier = 1
	point_cost = 1
	primary_resource_cost = 8
	hold_drain = 0
	charge_time = 1 SECONDS
	cooldown_time = 10 SECONDS
	cast_range = 7
	spell_requirements = SPELL_REQUIRES_NO_ANTIMAGIC | SPELL_REQUIRES_HUMAN | SPELL_REQUIRES_SAME_Z
	gesture_required = TRUE
	associated_skill = /datum/skill/magic/arcane
	xp_gain = TRUE
	spell_color = GLOW_COLOR_ARCANE
	glow_intensity = GLOW_INTENSITY_LOW
	invocations = list("寒暑退散，春意长留！")
	invocation_type = INVOCATION_SHOUT

/datum/action/cooldown/spell/z121/invoked/thermal_balance/z121_apply(atom/cast_on)
	var/mob/living/carbon/human/target = cast_on
	if(!istype(target) || QDELETED(target) || target.stat == DEAD)
		to_chat(owner, span_warning("这缕春风只能系在活人心间。"))
		return z121_cancel()
	if(target.anti_magic_check())
		target.visible_message(span_warning("一缕春风触及[target]身上的反魔法屏障，转眼便散了。"))
		playsound(target, 'sound/magic/magic_nulled.ogg', 60, TRUE)
		return z121_cancel()

	target.apply_status_effect(/datum/status_effect/buff/z121_thermal_balance)
	target.visible_message(
		span_notice("一缕淡金色的微光随风绕过[target]，没入心口。"),
		span_notice("一缕春风绕上我的心头，周身都舒泰起来。"),
	)
	return TRUE

/datum/status_effect/buff/z121_thermal_balance
	id = "z121_thermal_balance"
	duration = 60 SECONDS
	tick_interval = 1 SECONDS
	status_type = STATUS_EFFECT_REFRESH
	alert_type = /atom/movable/screen/alert/status_effect/buff/z121_thermal_balance

/datum/status_effect/buff/z121_thermal_balance/on_apply()
	if(!ishuman(owner) || owner.stat == DEAD || !..())
		return FALSE
	RegisterSignal(owner, COMSIG_LIVING_DEATH, PROC_REF(on_death))
	restore_temperature()
	return TRUE

/datum/status_effect/buff/z121_thermal_balance/refresh()
	..()
	restore_temperature()

/datum/status_effect/buff/z121_thermal_balance/tick(wait, delta_time)
	if(owner.stat == DEAD || world.time >= duration)
		return
	if(owner.bodytemperature < BODYTEMP_NORMAL_MIN || owner.bodytemperature > BODYTEMP_NORMAL_MAX)
		restore_temperature()

/datum/status_effect/buff/z121_thermal_balance/proc/restore_temperature()
	// 持续受寒或受热时，避免每次调温都触发回暖或降温提示。
	var/mob/living/carbon/human/recipient = owner
	recipient.bodytemperature = BODYTEMP_NORMAL
	recipient.update_temperature_hud()

/datum/status_effect/buff/z121_thermal_balance/proc/on_death()
	SIGNAL_HANDLER
	qdel(src)

/datum/status_effect/buff/z121_thermal_balance/on_remove()
	UnregisterSignal(owner, COMSIG_LIVING_DEATH)
	return ..()

/atom/movable/screen/alert/status_effect/buff/z121_thermal_balance
	name = "恒温术"
	desc = "一缕温柔的春风萦绕着我，纵使寒风凛冽、烈日当空，周身依旧舒泰。"
	icon = 'modular_z121/icon/custompell.dmi'
	icon_state = "thermal_balance"
