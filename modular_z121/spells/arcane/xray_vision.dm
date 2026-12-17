/atom/movable/screen/alert/status_effect/buff/xray_vision
	name = "透视术"
	desc = "我能看穿墙壁与遮挡。透视期间，我无法施放法术。"
	icon_state = "buff"

/atom/movable/screen/alert/status_effect/buff/xray_vision/greater
	desc = "我能看穿墙壁与遮挡，这道法术不会妨碍我施法。"

/datum/status_effect/buff/xray_vision
	id = "xray_vision"
	alert_type = /atom/movable/screen/alert/status_effect/buff/xray_vision
	duration = 30 SECONDS

/datum/status_effect/buff/xray_vision/greater
	id = "greater_xray_vision"
	alert_type = /atom/movable/screen/alert/status_effect/buff/xray_vision/greater
	duration = 5 MINUTES

/datum/status_effect/buff/xray_vision/on_apply()
	. = ..()
	if(!.)
		return FALSE

	ADD_TRAIT(owner, TRAIT_XRAY_VISION, id)
	owner.update_sight()
	owner.update_vision_cone()
	to_chat(owner, span_notice("我的双眼被奥术之力浸染，墙壁与遮挡在我眼前都变得通透。"))
	return TRUE

/datum/status_effect/buff/xray_vision/on_remove()
	. = ..()
	REMOVE_TRAIT(owner, TRAIT_XRAY_VISION, id)
	owner.update_sight()
	owner.update_vision_cone()
	if(!HAS_TRAIT(owner, TRAIT_XRAY_VISION))
		to_chat(owner, span_warning("透视的力量从我眼中褪去，视线重新恢复如常。"))

// 两套施法系统共用此检查。按状态 ID 查询，强效透视及装备透视不会触发禁法。
/proc/z121_xray_blocks_casting(mob/living/caster, feedback)
	if(!istype(caster) || !caster.has_status_effect(/datum/status_effect/buff/xray_vision))
		return FALSE
	if(feedback)
		caster.balloon_alert(caster, "透视期间无法施法！")
	return TRUE

/obj/effect/proc_holder/spell/can_cast(mob/user = usr, feedback = TRUE)
	if(z121_casting_blocked(user, src, feedback) || z121_xray_blocks_casting(user, feedback))
		return FALSE
	return ..()

// 旧法术可能在选取目标时等待输入，结算前再检查一次。
/obj/effect/proc_holder/spell/perform(list/targets, recharge = TRUE, mob/user = usr)
	if(z121_casting_blocked(user, src) || z121_xray_blocks_casting(user, TRUE))
		revert_cast(user)
		return FALSE
	if(!ishuman(user) || user.doing || !z121_tracks_sling_channel())
		return ..()
	var/mob/living/carbon/human/caster = user
	caster.z121_sling_timed_abilities++
	. = ..()
	if(!QDELETED(caster))
		caster.z121_sling_timed_abilities--

/datum/action/cooldown/spell/z121/self/xray
	abstract_type = /datum/action/cooldown/spell/z121/self/xray
	point_cost = 1
	xp_gain = TRUE
	primary_resource_cost = 10
	charge_required = TRUE
	charge_time = 5 SECONDS
	cooldown_time = 30 SECONDS
	spell_requirements = SPELL_REQUIRES_NO_ANTIMAGIC | SPELL_REQUIRES_HUMAN | SPELL_REQUIRES_SAME_Z | SPELL_REQUIRES_NO_MOVE
	button_icon = 'modular_z121/icon/custompell.dmi'
	button_icon_state = "xray_vision"
	spell_tier = 2
	invocations = list("赐我洞穿障壁之目。")
	invocation_type = "whisper"
	spell_color = GLOW_COLOR_BUFF
	glow_intensity = GLOW_INTENSITY_LOW
	charge_slowdown = 2
	associated_skill = /datum/skill/magic/arcane
	cast_range = 0
	miracle = FALSE
	var/vision_effect = /datum/status_effect/buff/xray_vision

/datum/action/cooldown/spell/z121/invoked/xray_vision
	parent_type = /datum/action/cooldown/spell/z121/self/xray
	name = "透视术"
	desc = "原地引导后，自己能看穿墙壁与遮挡，持续 30 秒。引导时移动会打断施法，透视期间无法施放法术。"

/datum/action/cooldown/spell/z121/self/xray/greater
	name = "透视术"
	desc = "原地引导后，自己能看穿墙壁与遮挡，持续 5 分钟。引导时移动会打断施法，透视期间仍可施法。"
	point_cost = 0
	vision_effect = /datum/status_effect/buff/xray_vision/greater

/datum/action/cooldown/spell/z121/self/xray/is_valid_target(atom/cast_on)
	return cast_on == owner && ..()

/datum/action/cooldown/spell/z121/self/xray/z121_apply(atom/cast_on)
	var/mob/living/user = owner
	if(QDELETED(user) || cast_on != user)
		z121_cancel()
		return FALSE

	var/already_enchanted = user.has_status_effect(vision_effect)
	user.apply_status_effect(vision_effect)
	playsound(get_turf(user), 'sound/magic/haste.ogg', 70, TRUE, soundping = TRUE)
	if(already_enchanted)
		user.visible_message(span_notice("[user] 的眼中再度泛起洞穿障壁的奥术辉光。"), span_notice("我重新续上了自身的[name]。"))
	else
		user.visible_message(span_notice("[user] 的双眼泛起幽邃的奥术光辉。"))
	return TRUE
