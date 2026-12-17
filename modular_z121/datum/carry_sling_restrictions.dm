// 只认已经扣好的乘客关系。准备中的束带、携带者和普通骑手都不受影响。
/proc/z121_sling_blocks_ability(mob/user, feedback = TRUE)
	if(!ishuman(user))
		return FALSE
	var/mob/living/carbon/human/passenger = user
	if(!passenger.sling_passage?.is_current())
		return FALSE
	if(feedback)
		to_chat(passenger, span_warning("我被束带牢牢固定着，无法使用技能！"))
	return TRUE

// 监听施动者而非目标，覆盖绑定后临时获得的技能。每次绑定独立持有信号和特质来源。
/datum/carry_sling_link/proc/restrict_abilities()
	RegisterSignal(passenger, COMSIG_MOB_ABILITY_STARTED, PROC_REF(block_ability))
	RegisterSignal(passenger, list(COMSIG_MOB_SPELL_ACTIVATED, COMSIG_MOB_BEFORE_SPELL_CAST), PROC_REF(block_spell))
	RegisterSignal(passenger, COMSIG_POWER_TRY_ACTIVATE, PROC_REF(block_power))
	RegisterSignal(passenger, COMSIG_POWER_PRE_ACTIVATION, PROC_REF(block_power_activation))
	ADD_TRAIT(passenger, TRAIT_SPELLCOCKBLOCK, REF(src))
	if(!is_current())
		return
	var/had_selection = passenger.click_intercept || passenger.ranged_ability
	z121_interrupt_blocked_magic(passenger)
	if(!is_current())
		return
	passenger.z121_interrupt_sling_verbs()
	if(passenger.client?.charging && istype(passenger.used_intent, /datum/intent/special))
		passenger.stop_attack()
	var/datum/action/selected = passenger.click_intercept
	if(istype(selected, /datum/action/cooldown) && selected.owner == passenger)
		var/datum/action/cooldown/ability = selected
		ability.unset_click_ability(passenger, refund_cooldown = FALSE)
	else if(istype(selected, /datum/action/innate) && selected.owner == passenger)
		var/datum/action/innate/innate = selected
		innate.unset_ranged_ability(passenger)
	if(had_selection && !passenger.click_intercept && passenger.client)
		passenger.client.click_intercept_time = 0
		passenger.update_mouse_pointer()
	for(var/datum/action/action in passenger.actions)
		if(istype(action, /datum/action/coven))
			var/datum/action/coven/power = action
			power.end_targeting()
		if(istype(action, /datum/action/cooldown))
			var/datum/action/cooldown/ability = action
			if(ability.retrigger_timer)
				ability.cancel_retrigger()
	// 只取消本次选人，已经建立的链接仍可查阅、离开。
	var/datum/group_mindlink_session/session = group_mindlink_session(passenger, FALSE)
	if(session?.selection_spell)
		session.selection_spell.cancel_invites()
		session.selection.Cut()
		session.selection_spell = null
		session.refresh()
		session.cleanup_if_unused()
	passenger.update_mob_action_buttons(UPDATE_BUTTON_STATUS)

/datum/carry_sling_link/proc/restore_abilities()
	UnregisterSignal(passenger, list(COMSIG_MOB_ABILITY_STARTED, COMSIG_MOB_SPELL_ACTIVATED, COMSIG_MOB_BEFORE_SPELL_CAST, COMSIG_POWER_TRY_ACTIVATE, COMSIG_POWER_PRE_ACTIVATION))
	REMOVE_TRAIT(passenger, TRAIT_SPELLCOCKBLOCK, REF(src))
	if(!QDELETED(passenger))
		passenger.update_mob_action_buttons(UPDATE_BUTTON_STATUS)

/datum/carry_sling_link/proc/block_ability(mob/source)
	SIGNAL_HANDLER
	if(z121_sling_blocks_ability(source))
		return COMPONENT_BLOCK_ABILITY_START

/datum/carry_sling_link/proc/block_spell(mob/source)
	SIGNAL_HANDLER
	if(z121_sling_blocks_ability(source))
		return SPELL_CANCEL_CAST

/datum/carry_sling_link/proc/block_power(mob/source)
	SIGNAL_HANDLER
	if(z121_sling_blocks_ability(source))
		return POWER_PREVENT_ACTIVATE

/datum/carry_sling_link/proc/block_power_activation(mob/source)
	SIGNAL_HANDLER
	if(z121_sling_blocks_ability(source))
		return POWER_CANCEL_ACTIVATION

// 只筛选技能动作。普通装备调整、语言、查看、挣扎和束带授权按钮继续使用原逻辑。
/datum/action/proc/z121_sling_restricted(feedback)
	if(!z121_sling_blocks_ability(owner, FALSE))
		return FALSE
	var/static/list/skills = typecacheof(list(
		/datum/action/cooldown,
		/datum/action/spell_action,
		/datum/action/innate,
		/datum/action/coven,
		/datum/action/clan_hierarchy,
		/datum/action/boss,
		/datum/action/z121_magic_bow_adjust,
		/datum/action/z121_awaken_hyde,
		/datum/action/z121_familiar_message,
		/datum/action/item_action/organ_action,
		/datum/action/item_action/draw_behelit_circle,
		/datum/action/item_action/activate_injector,
		/datum/action/item_action/halt,
		/datum/action/item_action/hands_free,
		/datum/action/item_action/explosive_implant,
		/datum/action/item_action/toggle_wings,
	))
	if(!is_type_in_typecache(src, skills) || istype(src, /datum/action/item_action/organ_action/cursed_heart))
		return FALSE
	return !feedback || z121_sling_blocks_ability(owner)

/datum/action/IsAvailable()
	if(z121_sling_restricted(FALSE))
		return FALSE
	return ..()

/datum/action/Trigger(trigger_flags)
	if(z121_sling_restricted(TRUE))
		return FALSE
	return ..()

// 自选目标的法术可能直接从 IsAvailable(TRUE) 开始，状态刷新时保持静默。
/datum/action/cooldown/spell/IsAvailable(feedback = FALSE)
	if(feedback && z121_sling_blocks_ability(owner))
		return FALSE
	return ..()

// 神之声还可以经由聊天前缀触发。普通说话不经过该模式。
/datum/action/item_action/organ_action/colossus/IsAvailable()
	return !z121_sling_blocks_ability(owner, FALSE) && ..()

/datum/action/item_action/organ_action/use/adamantine_vocal_cords/Trigger()
	if(z121_sling_blocks_ability(owner))
		return FALSE
	return ..()

/datum/saymode/vocalcords/handle_message(mob/living/user, message, datum/language/language)
	if(z121_sling_blocks_ability(user))
		return FALSE
	return ..()

// 血族异能和氏族命令自行处理目标，即使父级 Trigger 返回 FALSE 也会继续执行。
/datum/action/coven/Trigger(trigger_flags)
	if(z121_sling_blocks_ability(owner))
		return FALSE
	return ..()

/datum/action/coven/IsAvailable()
	return !z121_sling_blocks_ability(owner, FALSE) && ..()

/datum/action/clan_hierarchy/command_subordinate/Trigger(trigger_flags)
	if(z121_sling_blocks_ability(owner))
		return FALSE
	return ..()

/datum/action/clan_hierarchy/summon_subordinate/Trigger(trigger_flags)
	if(z121_sling_blocks_ability(owner))
		return FALSE
	return ..()

/datum/action/clan_hierarchy/mass_command/Trigger(trigger_flags)
	if(z121_sling_blocks_ability(owner))
		return FALSE
	return ..()

/datum/action/clan_hierarchy/locate_subordinate/Trigger(trigger_flags)
	if(z121_sling_blocks_ability(owner))
		return FALSE
	return ..()

/datum/riddle/create_riddle(mob/living/carbon/human/riddler)
	. = ..()
	if(. && z121_sling_blocks_ability(riddler))
		return FALSE

// 主动点亮附魔与装备被动效果分开处理。
/datum/magic_item/mundane/unyieldinglight/on_use(obj/item/i, mob/living/user)
	if(z121_sling_blocks_ability(user))
		return FALSE
	return ..()
