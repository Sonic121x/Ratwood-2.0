// 只替换本次为某只空手生成的拳击意图，不改共享的 base_intents 或变身保存的列表。
/datum/intent/unarmed/claw/avali
	icon_state = "inclaw"

/mob/living/carbon/human
	var/datum/action/avali_claws/avali_claws

/datum/species/avali/proc/grant_avali_claws(mob/living/carbon/human/H)
	if(!QDELETED(H.avali_claws))
		return
	H.avali_claws = new(H)
	H.avali_claws.Grant(H)

/datum/species/avali/proc/remove_avali_claws(mob/living/carbon/human/H)
	QDEL_NULL(H.avali_claws)

/mob/living/carbon/human/proc/can_use_avali_claw(hand_index)
	if(!istype(dna?.species, /datum/species/avali) || gloves || get_item_for_held_index(hand_index))
		return FALSE
	var/obj/item/bodypart/arm = has_hand_for_held_index(hand_index, TRUE)
	return arm && !arm.is_prosthetic && arm.is_organic_limb() && arm.species_id == dna.species.limbs_id

/mob/living/carbon/human/update_hand_intent(active = TRUE)
	var/list/intents = ..()
	if(!avali_claws?.extended || length(intents) != 4 || !can_use_avali_claw(active ? active_hand_index : get_inactive_hand_index()))
		return intents
	var/datum/intent/attack = intents[4]
	if(attack.type == INTENT_HARM)
		intents[4] = new /datum/intent/unarmed/claw/avali(src)
		qdel(attack)
	return intents

/datum/action/avali_claws
	name = "伸出利爪"
	desc = "在拳击与抓挠之间切换。抓挠需要可用的原生利爪，戴上手套会收爪。"
	button_icon_state = "claws"
	check_flags = AB_CHECK_CONSCIOUS | AB_CHECK_HANDS_BLOCKED | AB_CHECK_IMMOBILE
	var/extended = FALSE

/datum/action/avali_claws/Grant(mob/grant_to)
	if(!ishuman(grant_to) || owner == grant_to)
		return
	..()
	RegisterSignal(owner, COMSIG_ITEM_EQUIPPED, PROC_REF(check_gloves))
	RegisterSignal(owner, COMSIG_HUMAN_LIFE, PROC_REF(check_limbs))
	RegisterSignal(owner, COMSIG_HUMAN_EARLY_UNARMED_ATTACK, PROC_REF(check_attack))

/datum/action/avali_claws/Remove(mob/remove_from)
	var/mob/living/carbon/human/H = owner
	if(H)
		UnregisterSignal(H, list(COMSIG_ITEM_EQUIPPED, COMSIG_HUMAN_LIFE, COMSIG_HUMAN_EARLY_UNARMED_ATTACK))
		if(H.avali_claws == src)
			H.avali_claws = null
		if(extended && !QDELETED(H))
			extended = FALSE
			H.update_a_intents()
	return ..()

/datum/action/avali_claws/Trigger(trigger_flags)
	if(!..())
		return FALSE
	var/mob/living/carbon/human/H = owner
	if(!extended && z121_sling_blocks_ability(H))
		return FALSE
	if(!extended && (length(H.base_intents) != 4 || H.base_intents[4] != INTENT_HARM || !H.can_use_avali_claw(H.active_hand_index)))
		to_chat(H, span_warning("我需要腾出一只带有利爪的手，脱下手套才能抓挠。"))
		return FALSE
	set_extended(H, !extended)
	to_chat(H, span_notice((extended ? "我伸出利爪，准备抓挠。" : "我收起利爪，准备出拳。")))
	return TRUE

/datum/action/avali_claws/proc/set_extended(mob/living/carbon/human/H, enabled)
	extended = enabled
	name = extended ? "收起利爪" : "伸出利爪"
	H.update_a_intents()
	build_all_button_icons()

/datum/action/avali_claws/proc/check_gloves(mob/living/carbon/human/H, obj/item/item, slot)
	SIGNAL_HANDLER
	if(extended && slot == SLOT_GLOVES)
		set_extended(H, FALSE)

// 断肢、手指失能和义肢移植可能不触发换手或穿戴信号。
/datum/action/avali_claws/proc/check_limbs(mob/living/carbon/human/H)
	SIGNAL_HANDLER
	if(!extended)
		return
	if(H.gloves || length(H.base_intents) != 4 || H.base_intents[4] != INTENT_HARM)
		set_extended(H, FALSE)
		return
	var/main_claw = !!(locate(/datum/intent/unarmed/claw/avali) in H.possible_a_intents)
	var/other_claw = !!(locate(/datum/intent/unarmed/claw/avali) in H.possible_offhand_intents)
	if(main_claw != H.can_use_avali_claw(H.active_hand_index) || other_claw != H.can_use_avali_claw(H.get_inactive_hand_index()))
		H.update_a_intents()

/datum/action/avali_claws/proc/check_attack(mob/living/carbon/human/H, atom/target_atom, proximity)
	SIGNAL_HANDLER
	if(!istype(H.used_intent, /datum/intent/unarmed/claw/avali))
		return NONE
	if(extended && H.can_use_avali_claw(H.used_hand))
		return NONE
	H.update_a_intents()
	return COMPONENT_NO_ATTACK_HAND
