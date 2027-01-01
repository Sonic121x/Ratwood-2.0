// 所有制作、劳动类正向经验统一结算，不追踪行为来源。
/mob/living/carbon/human/proc/z121_ethos_experience(skill, amount)
	if(amount <= 0 || !z121_get_ethos()?.virtues["diligence"])
		return amount
	var/datum/skill/S = GetSkillRef(skill)
	return (istype(S, /datum/skill/craft) || istype(S, /datum/skill/labor)) ? amount * 1.2 : amount

/datum/sleep_adv/add_sleep_experience(skill, amt, silent = FALSE, _show_xp = TRUE)
	var/mob/living/carbon/human/H = ishuman(mind?.current) ? mind.current : null
	if(!H)
		return ..()
	// 在即时经验、睡眠积累、关联技能和浮字分流之前拦截。
	if(H.z121_dummy_blocks_experience(skill, amt))
		return
	var/level_before = H.get_skill_level(skill, ignore_squire_bonus = TRUE)
	if(level_before >= SKILL_LEVEL_APPRENTICE || is_considered_sleeping())
		return ..(skill, H.z121_genius_experience(H.z121_ethos_experience(skill, amt)), silent, _show_xp)
	if(amt <= 0 || !HAS_TRAIT(H, TRAIT_GENIUS) || !_show_xp || !(H.client?.prefs.floating_text_toggles & XP_TEXT))
		return ..()

	// 清醒时的低级技能由角色结算加成。隐藏父过程的原值浮字，改为显示实际入账差额。
	var/datum/skill/skill_ref = GetSkillRef(skill)
	var/xp_before = H.skills.skill_experience[skill_ref]
	. = ..(skill, amt, silent, FALSE)
	if(!COOLDOWN_FINISHED(src, xp_show) || H.get_skill_level(skill, ignore_squire_bonus = TRUE) != level_before || enough_sleep_xp_to_advance(skill, 2))
		return
	var/xp_gained = H.skills.skill_experience[skill_ref] - xp_before
	H.balloon_alert(H, "[xp_gained] 经验")
	COOLDOWN_START(src, xp_show, XP_SHOW_COOLDOWN)
