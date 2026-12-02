GLOBAL_LIST_INIT(moldable_organs, list(BODY_ZONE_PRECISE_GROIN=list(ORGAN_SLOT_PENIS, ORGAN_SLOT_VAGINA, ORGAN_SLOT_TESTICLES),
	BODY_ZONE_CHEST=list(ORGAN_SLOT_BREASTS))) //Vrell - If we want to do this to other organs down the line, we can just add their slots here.

/datum/surgery/organ_manipulation
	name = "器官手术"
	target_mobtypes = list(/mob/living/carbon/human)
	possible_locs = list(BODY_ZONE_PRECISE_SKULL, BODY_ZONE_CHEST)
	steps = list(
		/datum/surgery_step/incise,
		/datum/surgery_step/clamp,
		/datum/surgery_step/retract,
		/datum/surgery_step/saw,
		/datum/surgery_step/manipulate_organs,
		/datum/surgery_step/cauterize,
	)

/datum/surgery/organ_manipulation/soft
	possible_locs = list(
		BODY_ZONE_PRECISE_R_EYE,
		BODY_ZONE_PRECISE_L_EYE,
		BODY_ZONE_PRECISE_MOUTH,
		BODY_ZONE_PRECISE_STOMACH,
		BODY_ZONE_PRECISE_GROIN,
		BODY_ZONE_L_ARM,
		BODY_ZONE_R_ARM,
	)
	steps = list(
		/datum/surgery_step/incise,
		/datum/surgery_step/retract,
		/datum/surgery_step/clamp,
		/datum/surgery_step/incise,
		/datum/surgery_step/manipulate_organs,
		/datum/surgery_step/cauterize
	)

/datum/surgery_step/manipulate_organs
	name = "处理器官"
	time = 6.4 SECONDS
	accept_hand = TRUE
	implements = list(
		/obj/item/organ = 80,
		/obj/item/reagent_containers/food/snacks/organ = 0,
	)
	target_mobtypes = list(/mob/living/carbon/human)
	surgery_flags = SURGERY_INCISED | SURGERY_RETRACTED
	surgery_flags_blocked = SURGERY_CONSTRUCT
	skill_min = SKILL_LEVEL_JOURNEYMAN
	skill_median = SKILL_LEVEL_EXPERT
	preop_sound = 'sound/surgery/organ2.ogg'
	success_sound = 'sound/surgery/organ1.ogg'
	/// Implements used to extract an organ - This really should be split into two different steps...
	var/list/implements_extract = list(
		TOOL_HEMOSTAT = 80,
		TOOL_IMPROVISED_HEMOSTAT = 70,
		TOOL_CROWBAR = 65,
		TOOL_HAND = 60,
	)

/datum/surgery_step/manipulate_organs/New()
	. = ..()
	implements = implements_extract + implements

/datum/surgery_step/manipulate_organs/validate_bodypart(mob/user, mob/living/carbon/target, obj/item/bodypart/bodypart, target_zone)
	var/static/list/hard_zones = list(
		BODY_ZONE_PRECISE_SKULL,
		BODY_ZONE_CHEST,
	)
	if(target_zone in hard_zones)
		surgery_flags |= SURGERY_BROKEN
	else
		surgery_flags &= ~SURGERY_BROKEN
	return ..()

/datum/surgery_step/manipulate_organs/try_op(mob/user, mob/living/target, target_zone, obj/item/tool, datum/intent/intent, try_to_fail)
	// stupid workaround right now because eyes are a single organ in a single slot
	if(target_zone == BODY_ZONE_PRECISE_L_EYE)
		target_zone = BODY_ZONE_PRECISE_R_EYE
	return ..()

/datum/surgery_step/manipulate_organs/preop(mob/user, mob/living/target, target_zone, obj/item/tool, datum/intent/intent)
	if(istype(tool, /obj/item/reagent_containers/food/snacks/organ))
		to_chat(user, span_warning("[tool.name]被人咬过了！损坏太严重，无法使用！"))
		return FALSE

	var/obj/item/organ/organ_tool = tool
	if(istype(organ_tool))
		if(target_zone != organ_tool.zone)
			to_chat(user, span_warning("[organ_tool.name]不该装在[target]的[parse_zone(target_zone)]里！"))
			return FALSE
		else if(target.getorganslot(organ_tool.slot))
			to_chat(user, span_warning("[target]已经有[parse_organ_slot(organ_tool.slot)]了！"))
			return FALSE

		user.select_organ_slot(organ_tool.slot)
		display_results(user, target, span_notice("我开始将[organ_tool.name]植入[target]的[parse_zone(target_zone)]……"),
			span_notice("[user]开始将[organ_tool.name]植入[target]的[parse_zone(target_zone)]。"),
			span_notice("[user]开始将某样东西植入[target]的[parse_zone(target_zone)]。"))
	else
		var/list/organs = target.getorganszone(target_zone, subzones = FALSE)
		if(!length(organs))
			to_chat(user, span_warning("[target]的[parse_zone(target_zone)]里没有可摘除的器官！"))
			return FALSE
		for(var/obj/item/organ/found_organ as anything in organs.Copy()) // 自定义修改：遍历器官快照，避免读取新加入的菜单标签
			found_organ.on_find(user)
			organs -= found_organ
			if(!(found_organ.organ_flags & ORGAN_SURGERY_HIDDEN))
				add_surgery_organ_option(organs, found_organ.name, found_organ)

		var/selected = input(user, "摘除哪个器官？", "佩斯特拉") as null|anything in sortList(organs)
		if(QDELETED(user) || QDELETED(target) || !user.Adjacent(target) || (user.get_active_held_item() != tool))
			return FALSE
		var/obj/item/organ/final_organ = organs[selected]
		if(QDELETED(final_organ))
			return FALSE

		user.select_organ_slot(final_organ.slot)
		display_results(user, target, span_notice("我开始从[target]的[parse_zone(target_zone)]中摘除[final_organ.name]……"),
			span_notice("[user]开始从[target]的[parse_zone(target_zone)]中摘除[final_organ.name]。"),
			span_notice("[user]开始从[target]的[parse_zone(target_zone)]中取出某样东西。"))

	return TRUE

/datum/surgery_step/manipulate_organs/success(mob/user, mob/living/target, target_zone, obj/item/tool, datum/intent/intent)
	var/obj/item/organ/organ_tool = tool
	if(istype(organ_tool) && user.temporarilyRemoveItemFromInventory(organ_tool))
		organ_tool.Insert(target)
		display_results(user, target, span_notice("我将[organ_tool.name]植入了[target]的[parse_zone(target_zone)]。"),
			span_notice("[user]将[organ_tool.name]植入了[target]的[parse_zone(target_zone)]！"),
			span_notice("[user]将某样东西植入了[target]的[parse_zone(target_zone)]！"))
		return TRUE
	var/obj/item/organ/selected_organ = target.getorganslot(user.organ_slot_selected)
	if(QDELETED(selected_organ) || (selected_organ.owner != target))
		display_results(user, target, span_warning("我无法从[target]的[parse_zone(target_zone)]中取出任何东西！"),
			span_notice("[user]似乎无法从[target]的[parse_zone(target_zone)]中取出任何东西！"),
			span_notice("[user]似乎无法从[target]的[parse_zone(target_zone)]中取出任何东西！"))
		return FALSE
	display_results(user, target, span_notice("我成功从[target]的[parse_zone(target_zone)]中摘除了[selected_organ.name]。"),
		span_notice("[user]成功从[target]的[parse_zone(target_zone)]中摘除了[selected_organ.name]！"),
		span_notice("[user]成功从[target]的[parse_zone(target_zone)]中取出了某样东西！"))
	log_combat(user, target, "为", addition = "实施了器官摘除手术（[selected_organ.name]）")

	if(selected_organ == ORGAN_SLOT_BRAIN && isdullahan(target))
		target.death()

	selected_organ.Remove(target)
	selected_organ.forceMove(target.drop_location())
	user.put_in_hands(selected_organ)
	return TRUE

/datum/surgery_step/make_organs
	name = "塑造器官"
	time = 6.4 SECONDS
	accept_hand = TRUE
	implements = list(
		TOOL_HEMOSTAT = 80,
		TOOL_CROWBAR = 65,
		TOOL_IMPROVISED_HEMOSTAT = 40,
	)
	target_mobtypes = list(/mob/living/carbon/human)
	surgery_flags = SURGERY_INCISED | SURGERY_RETRACTED
	surgery_flags_blocked = SURGERY_CONSTRUCT
	skill_min = SKILL_LEVEL_JOURNEYMAN
	skill_median = SKILL_LEVEL_EXPERT

/datum/surgery_step/make_organs/validate_bodypart(mob/user, mob/living/carbon/target, obj/item/bodypart/bodypart, target_zone)
	var/static/list/hard_zones = list(
		BODY_ZONE_PRECISE_SKULL,
		BODY_ZONE_CHEST,
	)
	if(target_zone in hard_zones)
		surgery_flags |= SURGERY_BROKEN
	else
		surgery_flags &= ~SURGERY_BROKEN
	return ..()

/datum/surgery_step/make_organs/preop(mob/user, mob/living/target, target_zone, obj/item/tool, datum/intent/intent)
	if(!iscarbon(target))
		to_chat(user, span_warning("[target]体内没有可供塑造的器官！"))
		return FALSE
	var/mob/living/carbon/carbonize = target
	var/list/organ_options = list() // 自定义修改：为当前患者生成可塑造器官选项，保留共享的槽位列表
	for(var/organslot as anything in GLOB.moldable_organs[target_zone])
		if(carbonize.getorganslot(organslot))
			continue

		if(!carbonize.dna.organ_dna[organslot])
			continue
		add_surgery_organ_option(organ_options, parse_organ_slot(organslot), organslot)
	if(!length(organ_options))
		to_chat(user, span_warning("[target]的[parse_zone(target_zone)]里没有可供塑造的器官！"))
		return FALSE
	var/selected = organ_options[input(user, "塑造哪个器官？", "佩斯特拉") as null|anything in sortList(organ_options)]
	if(isnull(selected) || QDELETED(user) || QDELETED(target) || !user.Adjacent(target) || (user.get_active_held_item() != tool))
		return FALSE
	if(target.getorganslot(selected))
		to_chat(user, span_warning("[target]已经有那个器官了！"))
		return FALSE
	user.select_organ_slot(selected)
	display_results(user, target, span_notice("我开始在[target]的[parse_zone(target_zone)]中塑造[parse_organ_slot(selected)]……"),
		span_notice("[user]开始在[target]的[parse_zone(target_zone)]中塑造[parse_organ_slot(selected)]。"),
		span_notice("[user]开始在[target]的[parse_zone(target_zone)]中塑造某样东西。"))
	return TRUE

/datum/surgery_step/make_organs/success(mob/user, mob/living/target, target_zone, obj/item/tool, datum/intent/intent)
	if(!isnull(target.getorganslot(user.organ_slot_selected)))
		to_chat(user, span_warning("[target]已经有那个器官了！"))
		return FALSE
	display_results(user, target, span_notice("我成功在[target]的[parse_zone(target_zone)]中塑造了[parse_organ_slot(user.organ_slot_selected)]。"),
		span_notice("[user]成功在[target]的[parse_zone(target_zone)]中塑造了[parse_organ_slot(user.organ_slot_selected)]！"),
		span_notice("[user]成功在[target]的[parse_zone(target_zone)]中塑造了某样东西！"))
	log_combat(user, target, "为", addition = "实施了器官塑造手术（[parse_organ_slot(user.organ_slot_selected)]）")
	var/mob/living/carbon/carbonized = target
	var/datum/organ_dna/organ_template = carbonized.dna.organ_dna[user.organ_slot_selected]
	var/obj/item/organ/organ_to_add = organ_template.create_organ(target)
	organ_to_add.Insert(target)
	return TRUE
