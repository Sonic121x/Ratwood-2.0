// Leap - empowers a target's legs to jump up floor levels for a short time.
/datum/action/cooldown/spell/leap
	button_icon = 'icons/mob/actions/roguespells.dmi' // 自定义修改：使用收录腾跃术原符文的法术图集
	name = "腾跃术"
	desc = "强化目标双腿，使其能跃至高处，持续 20 秒。不防止坠落伤害。"
	button_icon_state = "rune5" // 自定义修改：恢复腾跃术原有的施法符文图标
	sound = 'sound/magic/haste.ogg'
	spell_color = GLOW_COLOR_BUFF
	glow_intensity = GLOW_INTENSITY_LOW
	attunement_school = ASPECT_NAME_AUGMENTATION

	click_to_activate = TRUE
	cast_range = SPELL_RANGE_GROUND
	self_cast_possible = TRUE

	primary_resource_type = SPELL_COST_STAMINA
	primary_resource_cost = SPELLCOST_UTILITY_BUFF

	invocations = list("跃起吧！")
	invocation_type = INVOCATION_WHISPER

	charge_required = TRUE
	charge_swingdelay_type = SWINGDELAY_PENALTY
	charge_time = 1 SECONDS
	hold_drain = 0
	charge_slowdown = CHARGING_SLOWDOWN_SMALL
	charge_sound = 'sound/magic/charging.ogg'
	charge_then_click = TRUE
	cooldown_time = 2 MINUTES

	associated_skill = /datum/skill/magic/arcane
	spell_tier = 2

	point_cost = 1
	spell_impact_intensity = SPELL_IMPACT_NONE

	spell_requirements = SPELL_REQUIRES_NO_ANTIMAGIC | SPELL_REQUIRES_HUMAN | SPELL_REQUIRES_SAME_Z

/datum/action/cooldown/spell/leap/cast(atom/cast_on)
	. = ..()
	var/mob/living/carbon/human/H = owner
	if(!istype(H))
		return FALSE

	if(!isliving(cast_on))
		to_chat(H, span_warning("那不是有效目标！"))
		return FALSE

	var/mob/living/carbon/target = cast_on

	if(HAS_TRAIT(target, TRAIT_ZJUMP))
		to_chat(H, span_warning("对方已经能跳得那么高了！"))
		return FALSE

	ADD_TRAIT(target, TRAIT_ZJUMP, MAGIC_TRAIT)
	to_chat(target, span_warning("我的双腿变得更有力了！我感觉自己能一跃而起！"))
	addtimer(CALLBACK(src, PROC_REF(remove_buff), target), 20 SECONDS)
	return TRUE

/datum/action/cooldown/spell/leap/proc/remove_buff(mob/living/carbon/target)
	if(QDELETED(target))
		return
	REMOVE_TRAIT(target, TRAIT_ZJUMP, MAGIC_TRAIT)
	to_chat(target, span_warning("我的双腿忽然变得沉重无力。"))
	target.Immobilize(5)
