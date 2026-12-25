// 两种法术都在改动角色前检查实际携带的恶习。旧版 charflaw 可能独立于六个槽位。
/datum/preferences/proc/z121_body_fits_vices(mob/living/carbon/human/character)
	if(!pref_species)
		return FALSE
	for(var/datum/charflaw/vice in character.vices)
		if(!vice.fits_preferences(src))
			return FALSE
	if(character.charflaw && !(character.charflaw in character.vices) && !character.charflaw.fits_preferences(src))
		return FALSE

	// 手术装配的义肢不一定有对应恶习。半人马等体型会直接拆掉原来的腿。
	for(var/obj/item/bodypart/limb in character.bodyparts)
		if(limb.status == BODYPART_ROBOTIC && (limb.body_part & (ARMS | LEGS)) && !can_fit_prosthetics(is_leg_bodypart(limb.type)))
			return FALSE
	return TRUE

// 恶习实例本身始终留在角色上。这里只记录 set_species 会改写的身体效果，
// 不能重跑 on_mob_creation，否则会重发物品、扣除技能或添加附属恶习。
/datum/z121_vice_body_state
	var/lacks_common = FALSE
	var/eye_wound
	var/milk_stored
	var/lactating
	var/fertility
	var/tail_fertility

/datum/z121_vice_body_state/New(mob/living/carbon/human/character)
	..()
	lacks_common = character.has_flaw(/datum/charflaw/unintelligible) && character.has_language(/datum/language/common) != LANGUAGE_KNOWN

	var/obj/item/bodypart/head/head = character.get_bodypart(BODY_ZONE_HEAD)
	if(character.has_flaw(/datum/charflaw/noeyel) && head?.has_wound(/datum/wound/facial/eyes/left/permanent))
		eye_wound = /datum/wound/facial/eyes/left/permanent
	else if(character.has_flaw(/datum/charflaw/noeyer) && head?.has_wound(/datum/wound/facial/eyes/right/permanent))
		eye_wound = /datum/wound/facial/eyes/right/permanent

	if(character.has_flaw(/datum/charflaw/addiction/engorged_breasts))
		var/obj/item/organ/breasts/breasts = character.has_breasts()
		milk_stored = breasts?.milk_stored
		lactating = breasts?.lactating

	if(character.has_flaw(/datum/charflaw/marked_by_baotha))
		fertility = character.is_fertile()
		tail_fertility = character.is_fertile(SEX_PART_TAIL_MAW)

/datum/z121_vice_body_state/proc/restore(mob/living/carbon/human/character)
	if(lacks_common)
		character.remove_language(/datum/language/common, source = LANGUAGE_SOURCE_ALL)
	if(eye_wound)
		var/obj/item/bodypart/head/head = character.get_bodypart(BODY_ZONE_HEAD)
		if(head && !head.has_wound(eye_wound))
			head.add_wound(eye_wound, silent = TRUE)
			character.update_fov_angles()

	if(!isnull(milk_stored))
		var/obj/item/organ/breasts/breasts = character.has_breasts()
		var/datum/charflaw/addiction/engorged_breasts/engorgement = character.get_flaw(/datum/charflaw/addiction/engorged_breasts)
		if(breasts && engorgement)
			breasts.lactating = lactating
			breasts.milk_stored = min(milk_stored, breasts.milk_max)
			// 容量缩小造成的差额不能算作满足成瘾，保留原本的倒计时。
			engorgement.prev_milk_stored = min(engorgement.prev_milk_stored, breasts.milk_max)

	if(!isnull(fertility))
		var/obj/item/organ/vagina/organ = character.getorganslot(ORGAN_SLOT_VAGINA)
		if(organ)
			organ.fertility = fertility
	if(!isnull(tail_fertility))
		var/obj/item/organ/tail/manticore/tail = get_manticore_tail(character)
		if(tail)
			tail.fertility = tail_fertility
