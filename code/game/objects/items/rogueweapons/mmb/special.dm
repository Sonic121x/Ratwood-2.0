/datum/intent/special
	name = "特殊招式"
	parriable_intent = FALSE
	dodgeable_intent = FALSE
	chargedrain = 0
	chargetime = 0
	noaa = TRUE

/datum/intent/special/on_mmb(atom/target, mob/living/user, params)
	if(!user)
		return
	if(user.incapacitated())
		return
	if(!user.mind)
		return
	if(user.has_status_effect(/datum/status_effect/debuff/specialcd))
		return
	var/obj/item/W = user.get_active_held_item() // 自定义修改：允许刺刀步枪通过中键使用其特殊招式。
	var/datum/special_intent/active_special = W?.get_weapon_special() // 自定义修改：从当前物品取得已初始化的招式。
	if(active_special) // 自定义修改：仅处理带有招式的物品。
		var/skillreq = W.associated_skill
		if(active_special.custom_skill) // 自定义修改：保留招式自身的技能要求。
			skillreq = active_special.custom_skill // 自定义修改：沿用招式指定的技能。
		if(user.get_skill_level(skillreq) < SKILL_LEVEL_JOURNEYMAN)
			to_chat(user, span_info("我对这种武器的技艺掌握不足，无法使出这招。"))
			return
		active_special.deploy(user, W, target) // 自定义修改：以当前武器发动招式。
	
	. = ..()
