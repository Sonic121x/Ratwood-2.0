// 步数与动作切换参考 NullDagaf 的 SPLURT PR #685（50ac122）。
// https://github.com/SPLURT-Station/S.P.L.U.R.T-tg/pull/685
// 开关与授权只属于这一次绑定。成人偏好允许显示开关，本身不代表同意。
/datum/carry_sling_link
	var/datum/action/carry_sling_interaction/carrier_button
	var/datum/action/carry_sling_interaction/passenger_button
	var/client/carrier_consent
	var/client/passenger_consent
	var/consent_generation = 0
	var/interaction_steps = 0
	var/datum/sex_action/last_interaction

/datum/action/carry_sling_interaction
	name = "束带互动"
	desc = "双方分别同意后，每走四步进行一次成人互动。再次点击可以随时停止。"
	button_icon_state = "love"
	show_to_observers = FALSE
	var/confirming = FALSE

/datum/action/carry_sling_interaction/update_button_name(atom/movable/screen/movable/action_button/button, force)
	. = ..()
	var/datum/carry_sling_link/link = target
	if(QDELETED(link))
		return
	var/enabled = owner == link.carrier ? link.carrier_consent : link.passenger_consent
	var/active = link.carrier_consent && link.passenger_consent
	var/label_color = active ? "#86ffad" : (enabled ? "#ffdc8a" : "#ffffff")
	var/label = link.position == SLING_BELLY ? "腹" : (link.position == SLING_FRONT ? "前" : "后")
	button.maptext = "<span style='font-size:10px;color:[label_color]'><b>[label]</b></span>"
	if(enabled)
		button.desc = active ? "双方已开启互动。点击立即停止。" : "我已同意，正在等待对方开启。点击可撤回同意。"

/datum/action/carry_sling_interaction/Trigger(trigger_flags)
	var/datum/carry_sling_link/link = target
	if(!owner || usr != owner || owner.client?.mob != owner || QDELETED(link) || !link.is_current())
		return FALSE
	var/is_carrier = owner == link.carrier && src == link.carrier_button
	if(!is_carrier && (owner != link.passenger || src != link.passenger_button))
		return FALSE
	// 撤回不受忙碌、束缚、动作冷却或另一个玩家的状态影响。
	if(is_carrier ? link.carrier_consent : link.passenger_consent)
		link.reset_interaction()
		return TRUE
	if(confirming || !..() || !link.check_interaction())
		return FALSE
	var/client/requester = owner.client
	var/generation = link.consent_generation
	var/mob/partner = is_carrier ? link.passenger : link.carrier
	confirming = TRUE
	var/answer = tgui_alert(owner, "是否同意在本次绑定期间与[partner]进行成人互动？双方都同意后，每走四步会自动互动，可能从磨蹭转为性交。再次点击本按钮可立即停止。", name, list("取消", "同意"), 30 SECONDS)
	confirming = FALSE
	if(answer != "同意" || QDELETED(src) || QDELETED(link) || !owner || !requester || owner.client != requester)
		return FALSE
	if(link.consent_generation != generation || !link.check_interaction())
		return FALSE
	if(is_carrier)
		link.carrier_consent = requester
	else
		link.passenger_consent = requester
	link.carrier_button.build_all_button_icons(UPDATE_BUTTON_NAME)
	link.passenger_button.build_all_button_icons(UPDATE_BUTTON_NAME)
	if(link.carrier_consent && link.passenger_consent)
		to_chat(link.carrier, span_notice("我和[link.passenger]都已同意[name]。再次点击即可停止。"))
		to_chat(link.passenger, span_notice("我和[link.carrier]都已同意[name]。再次点击即可停止。"))
	else
		to_chat(owner, span_notice("我已同意[name]，对方也同意后才会开始。再次点击即可撤回。"))
	return TRUE

/datum/carry_sling_link/proc/setup_actions()
	if(carrier_button || !is_current() || !can_participate(carrier) || !can_participate(passenger))
		return
	carrier_button = new(src)
	passenger_button = new(src)
	carrier_button.name = "[z121_sling_position_name(position)]束带互动"
	passenger_button.name = carrier_button.name
	carrier_button.Grant(carrier)
	passenger_button.Grant(passenger)

/datum/carry_sling_link/proc/reset_interaction()
	consent_generation++
	interaction_steps = 0
	last_interaction = null
	if(carrier_consent && !QDELETED(carrier_button))
		to_chat(carrier_consent, span_notice("[carrier_button.name]已关闭。"))
	if(passenger_consent && !QDELETED(passenger_button))
		to_chat(passenger_consent, span_notice("[passenger_button.name]已关闭。"))
	if(!carrier_consent && !passenger_consent)
		return
	carrier_consent = null
	passenger_consent = null
	if(!QDELETED(carrier_button))
		carrier_button.build_all_button_icons(UPDATE_BUTTON_NAME)
	if(!QDELETED(passenger_button))
		passenger_button.build_all_button_icons(UPDATE_BUTTON_NAME)

/datum/carry_sling_link/proc/remove_actions()
	reset_interaction()
	QDEL_NULL(carrier_button)
	QDEL_NULL(passenger_button)

/datum/carry_sling_link/proc/can_participate(mob/living/carbon/human/participant)
	if(QDELETED(participant) || QDELETED(participant.sexcon) || participant.client?.mob != participant)
		return FALSE
	if(participant.stat != CONSCIOUS || participant.IsUnconscious() || participant.IsSleeping() || HAS_TRAIT(participant, TRAIT_DEATHCOMA))
		return FALSE
	return z121_ethos_adult_enabled(participant) && participant.can_do_sex && participant.can_do_sex()

/datum/carry_sling_link/proc/check_interaction()
	if(QDELETED(src) || !is_current() || !can_participate(carrier) || !can_participate(passenger))
		if(carrier_button || passenger_button)
			remove_actions()
		return FALSE
	if((carrier_consent && carrier_consent != carrier.client) || (passenger_consent && passenger_consent != passenger.client))
		reset_interaction()
	if(!carrier_button)
		setup_actions()
	return TRUE

// 保留偏好与七德的原有处理。重新开启偏好只能重新显示按钮，不能恢复授权。
/client/toggle_ERP()
	. = ..()
	if(!ishuman(mob))
		return
	var/mob/living/carbon/human/H = mob
	H.sling_passage?.check_interaction()
	for(var/datum/carry_sling_link/trip in H.sling_rack?.links)
		trip.check_interaction()

/datum/carry_sling_link/proc/count_step()
	if(!check_interaction() || !carrier_consent || !passenger_consent)
		return
	if(!isturf(carrier.loc) || carrier.loc != passenger.loc || carrier.doing || passenger.doing)
		return
	if(carrier.incapacitated() || passenger.incapacitated(ignore_restraints = TRUE))
		return
	if(carrier.sexcon.current_action || passenger.sexcon.current_action || carrier.sexcon.knotted_status || passenger.sexcon.knotted_status)
		return
	if(++interaction_steps < 4)
		return
	interaction_steps = 0
	var/datum/sex_action/action = choose_interaction()
	if(!action)
		last_interaction = null
		return
	if(!carrier.stamina_add(action.stamina_cost * carrier.sexcon.get_stamina_cost_multiplier()))
		return
	var/old_progress = carrier.sexcon.show_progress
	if(last_interaction != action)
		last_interaction = action
		log_combat(carrier, passenger, "双方同意的束带互动：[action.get_display_name(carrier, passenger)]")
		action.on_start(carrier, passenger)
	if(action.category & SEX_CATEGORY_PENETRATE)
		perform_contact(action)
	else
		action.on_perform(carrier, passenger)
	// grind_body 会改写普通面板的读条偏好。
	if(!QDELETED(carrier) && carrier.sexcon)
		carrier.sexcon.show_progress = old_progress

/datum/carry_sling_link/proc/interaction_available(datum/sex_action/action)
	return action && action.shows_on_menu(carrier, passenger) && action.can_perform(carrier, passenger) && !action.is_finished(carrier, passenger)

/datum/carry_sling_link/proc/choose_interaction()
	carrier.sexcon.update_all_accessible_body_zones()
	passenger.sexcon.update_all_accessible_body_zones()
	var/datum/sex_action/fallback = SEX_ACTION(/datum/sex_action/frotting)
	// 原版四种互动都要求携带者有可接触的对应部位，普通 grind_body 没有这个前置条件。
	if(!fallback || !fallback.has_all_needed_parts(carrier, null, SEX_PART_COCK) || !fallback.user_parts_are_accessible(carrier, passenger))
		return null
	if(!interaction_available(fallback))
		fallback = SEX_ACTION(/datum/sex_action/grind_body)
		if(!interaction_available(fallback))
			fallback = null
	if(!interaction_available(last_interaction))
		return fallback
	if(last_interaction.category & SEX_CATEGORY_PENETRATE)
		if(prob(0.5))
			last_interaction.on_finish(carrier, passenger)
			return null
		return last_interaction
	if(prob(80))
		return fallback
	for(var/action_type in shuffle(list(/datum/sex_action/anal_sex, /datum/sex_action/vaginal_sex)))
		var/datum/sex_action/candidate = SEX_ACTION(action_type)
		if(!interaction_available(candidate))
			continue
		var/obj/item/organ/penis/organ = carrier.getorganslot(ORGAN_SLOT_PENIS)
		if(organ?.massive && prob(MASSIVE_PENIS_INSERT_FAIL_CHANCE))
			return fallback
		return candidate
	return fallback

// 普通面板的这两种 on_perform 会休眠并继续处理其面板目标。步行动作只做一次同步结算，
// 避免玩家撤回同意后仍有延时效果，也不改变 sexcon.target 或 current_action。
/datum/carry_sling_link/proc/perform_contact(datum/sex_action/action)
	var/datum/sex_controller/controller = carrier.sexcon
	var/obj/item/organ/penis/organ = carrier.getorganslot(ORGAN_SLOT_PENIS)
	controller.intercourse_noise(passenger)
	controller.do_visual_effects(passenger, action)
	controller.perform_sex_action(carrier, 2, 0, TRUE, involved_penis = organ)
	if(!check_interaction() || !carrier_consent || !passenger_consent)
		return
	var/anal = action.target_sex_part == SEX_PART_ANUS
	if(controller.considered_limp())
		controller.perform_sex_action(passenger, 1.2, anal ? 4 : 3, FALSE, involved_penis = organ)
	else
		controller.perform_sex_action(passenger, 2.4, anal ? 9 : 7, FALSE, involved_penis = organ)
	if(!check_interaction() || !carrier_consent || !passenger_consent)
		return
	controller.handle_passive_ejaculation()
	if(check_interaction() && carrier_consent && passenger_consent)
		passenger.sexcon.handle_passive_ejaculation()
