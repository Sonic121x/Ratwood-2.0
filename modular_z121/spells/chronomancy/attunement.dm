// 同调只保护施法者选定的人。关系持续至解除或死亡，受术者只占一个状态图标。
/datum/component/chronomancy
	var/list/attuned_allies

/proc/chrono_attuned(atom/caster, atom/target)
	if(!ishuman(target) || !ishuman(caster) || QDELETED(caster))
		return FALSE
	var/datum/component/chronomancy/C = caster.GetComponent(/datum/component/chronomancy)
	return C && length(C.attuned_allies) && (target in C.attuned_allies)

/datum/component/chronomancy/proc/clear_attunements()
	if(!length(attuned_allies))
		return
	for(var/mob/living/ally as anything in attuned_allies.Copy())
		if(QDELETED(ally))
			continue
		var/datum/status_effect/buff/chrono_attunement/B = ally.has_status_effect(/datum/status_effect/buff/chrono_attunement)
		B?.unlink_caster(src)
	attuned_allies.Cut()

/atom/movable/screen/alert/status_effect/buff/chronomancy/attunement
	name = "时空同调"
	desc = "你免受与你同调者的时空技艺伤害和控制。"
	icon = 'modular_z121/spells/chronomancy/attunement.dmi'
	icon_state = "attune"

/datum/status_effect/buff/chrono_attunement
	id = "chrono_attunement"
	alert_type = /atom/movable/screen/alert/status_effect/buff/chronomancy/attunement
	duration = -1
	needs_processing = FALSE
	on_remove_on_mob_delete = TRUE
	var/list/casters = list()

/datum/status_effect/buff/chrono_attunement/on_apply()
	. = ..()
	if(.)
		RegisterSignal(owner, COMSIG_LIVING_DEATH, PROC_REF(end_on_death))

/datum/status_effect/buff/chrono_attunement/proc/end_on_death()
	SIGNAL_HANDLER
	qdel(src)

/datum/status_effect/buff/chrono_attunement/on_remove()
	UnregisterSignal(owner, COMSIG_LIVING_DEATH)
	for(var/datum/component/chronomancy/C as anything in casters)
		C.attuned_allies -= owner
	casters.Cut()
	return ..()

/datum/status_effect/buff/chrono_attunement/proc/link_caster(datum/component/chronomancy/C)
	C.attuned_allies |= owner
	casters |= C
	// 同调前已施加的系绳随之解开，不动其他人的系绳。
	for(var/obj/effect/time_field/F in C.fields.Copy())
		if(F.tethered == owner)
			qdel(F)
	refresh_description()

/datum/status_effect/buff/chrono_attunement/proc/unlink_caster(datum/component/chronomancy/C)
	C.attuned_allies -= owner
	casters -= C
	if(!QDELETED(owner))
		to_chat(owner, span_warning("你与[C.parent]的时空同调已解除。"))
	if(!length(casters))
		qdel(src)
	else
		refresh_description()

/datum/status_effect/buff/chrono_attunement/proc/refresh_description()
	var/list/lines = list("免受以下同伴的时空技艺伤害与控制，不触发其地雷。持续至解除或任一方死亡。")
	for(var/datum/component/chronomancy/C as anything in casters)
		lines += "[C.parent]"
	if(linked_alert)
		linked_alert.desc = lines.Join("<br>")

/datum/action/cooldown/spell/chrono/attune
	name = "时空同调"
	desc = "使一名同伴免受你的时空技艺伤害和控制。"
	invocations = list("愿你我同行于此刻，诸般歧途皆与你无涉。")
	button_icon = 'modular_z121/spells/chronomancy/attunement.dmi'
	button_icon_state = "attune"
	keep_at_end = TRUE
	click_to_activate = TRUE
	self_cast_possible = FALSE
	cast_range = 5
	charge_time = 2 SECONDS
	cooldown_time = 8 SECONDS
	primary_resource_cost = 15
	strain = 5
	var/releasing = FALSE

/datum/action/cooldown/spell/chrono/attune/Grant(mob/grant_to)
	. = ..()
	var/datum/component/chronomancy/C = grant_to?.GetComponent(/datum/component/chronomancy)
	if(C)
		LAZYINITLIST(C.attuned_allies)

/datum/action/cooldown/spell/chrono/attune/apply_button_icon(atom/movable/screen/movable/action_button/button, force)
	. = ..()
	update_chrono_mode_label(button, releasing ? "解除" : "同调", GLOW_COLOR_ARCANE)

/datum/action/cooldown/spell/chrono/attune/toggle_alt_mode(mob/user)
	if(user != owner || user.click_intercept != src || currently_charging)
		return FALSE
	set_release_mode(!releasing)
	to_chat(owner, span_notice("当前模式为「[name]」。"))
	return TRUE

/datum/action/cooldown/spell/chrono/attune/proc/set_release_mode(enabled)
	releasing = enabled
	self_cast_possible = releasing
	primary_resource_cost = releasing ? 0 : initial(primary_resource_cost)
	strain = releasing ? 0 : initial(strain)
	name = releasing ? "解除全部同调" : initial(name)
	desc = releasing ? "对自己施放，解除你授予的全部同调，返还悖论上限。" : initial(desc)
	invocations = list(releasing ? "此刻之后，你我各循其途。" : "愿你我同行于此刻，诸般歧途皆与你无涉。")
	build_all_button_icons()

// 无法再支付同调时也要能选中技能，否则无法进入 Shift+G 的解除模式。
/datum/action/cooldown/spell/chrono/attune/Trigger(trigger_flags, atom/target)
	sync_release_mode()
	return ..()

/datum/action/cooldown/spell/chrono/attune/proc/sync_release_mode()
	if(!currently_charging && owner && owner.click_intercept != src)
		var/datum/component/chronomancy/C = owner.GetComponent(/datum/component/chronomancy)
		if(C && !releasing && length(C.attuned_allies) && (length(C.attuned_allies) >= 2 || !C.can_spend_paradox(strain, FALSE, 1) || !check_cost(FALSE)))
			set_release_mode(TRUE)
		else if(C && releasing && !length(C.attuned_allies))
			set_release_mode(FALSE)

/datum/action/cooldown/spell/chrono/attune/precast_requirements(mob/living/carbon/human/H, datum/component/chronomancy/C, feedback = TRUE, atom/target)
	if(!target)
		return TRUE
	if(releasing)
		if(target == H && length(C.attuned_allies))
			return TRUE
		if(feedback)
			to_chat(H, span_warning("对自己施放可解除全部同调。"))
		return FALSE
	var/mob/living/ally = target
	if(!ishuman(target) || target == H || ally.stat == DEAD)
		if(feedback)
			to_chat(H, span_warning("请选中另一名活着的人。"))
		return FALSE
	if(ally in C.attuned_allies)
		if(feedback)
			to_chat(H, span_warning("你已经与[ally]同调。"))
		return FALSE
	if(length(C.attuned_allies) >= 2 || !C.can_spend_paradox(strain, FALSE, 1))
		if(feedback)
			to_chat(H, span_warning("我已无力再将另一人的命运系在自己身上。"))
		return FALSE
	return TRUE

/datum/action/cooldown/spell/chrono/attune/perform(mob/living/carbon/human/H, datum/component/chronomancy/C, atom/target)
	if(!target || !precast_requirements(H, C, TRUE, target))
		return FALSE
	var/mob/living/ally = target
	if(releasing)
		C.clear_attunements()
		to_chat(H, span_notice("相连的时流逐一分开，肩上的重负也随之消散。"))
	else
		var/datum/status_effect/buff/chrono_attunement/B = ally.has_status_effect(/datum/status_effect/buff/chrono_attunement)
		if(!B)
			B = ally.apply_status_effect(/datum/status_effect/buff/chrono_attunement)
		if(QDELETED(B))
			return FALSE
		B.link_caster(C)
		to_chat(H, span_notice("我的脉搏渐渐与[ally]同步，肩上又多了一份无形的重担。"))
		to_chat(ally, span_notice("我的脉搏渐渐与[H]同步。只要这份联系尚在，时流便会引着对方的法术与陷阱避开我。"))
	time_fx(ally, "pulse")
	playsound(ally, 'sound/magic/whiteflame.ogg', 35, TRUE)
	return TRUE

/datum/action/cooldown/spell/chrono/attune/has_paradox_room(datum/component/chronomancy/C, feedback)
	return C && (releasing || C.can_spend_paradox(strain, feedback, 1))
