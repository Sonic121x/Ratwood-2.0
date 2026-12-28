// 同调只保护施法者选定的人。期限按施法者记录，受术者只占一个状态图标。
/datum/component/chronomancy
	var/list/attuned_until

/proc/chrono_attuned(atom/caster, atom/target)
	if(!ishuman(target) || !ishuman(caster) || QDELETED(caster))
		return FALSE
	var/datum/component/chronomancy/C = caster.GetComponent(/datum/component/chronomancy)
	return C && C.attuned_until && C.attuned_until[target] > world.time

/datum/component/chronomancy/proc/clear_attunements()
	if(!length(attuned_until))
		return
	for(var/mob/living/ally as anything in attuned_until.Copy())
		if(QDELETED(ally))
			continue
		var/datum/status_effect/buff/chrono_attunement/B = ally.has_status_effect(/datum/status_effect/buff/chrono_attunement)
		B?.unlink_caster(src)
	attuned_until.Cut()

/atom/movable/screen/alert/status_effect/buff/chronomancy/attunement
	name = "时空同调"
	desc = "你免受与你同调者的时空技艺伤害和控制。"
	icon = 'modular_z121/spells/chronomancy/attunement.dmi'
	icon_state = "attune"

/datum/status_effect/buff/chrono_attunement
	id = "chrono_attunement"
	alert_type = /atom/movable/screen/alert/status_effect/buff/chronomancy/attunement
	duration = -1
	tick_interval = 1 SECONDS
	on_remove_on_mob_delete = TRUE
	// 键为施法者组件，值记录本次同调是否已发出到期提醒。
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
		C.attuned_until -= owner
	casters.Cut()
	return ..()

/datum/status_effect/buff/chrono_attunement/proc/link_caster(datum/component/chronomancy/C)
	C.attuned_until[owner] = world.time + 30 MINUTES
	casters[C] = FALSE
	// 同调前已施加的系绳随之解开，不动其他人的系绳。
	for(var/obj/effect/time_field/F in C.fields.Copy())
		if(F.tethered == owner)
			qdel(F)
	tick()

/datum/status_effect/buff/chrono_attunement/proc/unlink_caster(datum/component/chronomancy/C)
	C.attuned_until -= owner
	casters -= C
	if(!QDELETED(owner))
		to_chat(owner, span_warning("你与[C.parent]的时空同调已解除。"))
	if(!length(casters))
		qdel(src)
	else
		tick()

/datum/status_effect/buff/chrono_attunement/tick()
	var/list/lines = list("免受以下同伴的时空技艺伤害与控制，不触发其地雷。")
	for(var/datum/component/chronomancy/C as anything in casters.Copy())
		var/remaining = C.attuned_until[owner] - world.time
		if(remaining <= 0 || QDELETED(C) || QDELETED(C.parent))
			C.attuned_until -= owner
			casters -= C
			to_chat(owner, span_notice("你与[C.parent]的时空同调已结束。"))
			continue
		if(remaining <= 1 MINUTES && !casters[C])
			casters[C] = TRUE
			to_chat(owner, span_warning("你与[C.parent]的时空同调将在一分钟内结束。"))
		var/seconds_left = CEILING(remaining / 10, 1)
		lines += "[C.parent] · [round(seconds_left / 60)] 分 [seconds_left % 60] 秒"
	if(!length(casters))
		qdel(src)
		return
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
		LAZYINITLIST(C.attuned_until)

/datum/action/cooldown/spell/chrono/attune/apply_button_icon(atom/movable/screen/movable/action_button/button, force)
	. = ..()
	update_chrono_mode_label(button, releasing ? "解除" : "同调", GLOW_COLOR_ARCANE)

/datum/action/cooldown/spell/chrono/attune/toggle_alt_mode(mob/user)
	if(user != owner || user.click_intercept != src || currently_charging)
		return FALSE
	releasing = !releasing
	name = releasing ? "解除时空同调" : initial(name)
	desc = releasing ? "解除你与一名同伴的同调，双方都会收到提示。" : initial(desc)
	invocations = list(releasing ? "此刻之后，你我各循其途。" : "愿你我同行于此刻，诸般歧途皆与你无涉。")
	build_all_button_icons()
	to_chat(owner, span_notice("当前模式为「[name]」。"))
	return TRUE

/datum/action/cooldown/spell/chrono/attune/precast_requirements(mob/living/carbon/human/H, datum/component/chronomancy/C, feedback = TRUE, atom/target)
	if(!target)
		return TRUE
	var/mob/living/ally = target
	if(!ishuman(target) || target == H || ally.stat == DEAD)
		if(feedback)
			to_chat(H, span_warning("请选中另一名活着的人。"))
		return FALSE
	if(releasing && !chrono_attuned(H, ally))
		if(feedback)
			to_chat(H, span_warning("你与[ally]尚未建立同调。"))
		return FALSE
	return TRUE

/datum/action/cooldown/spell/chrono/attune/perform(mob/living/carbon/human/H, datum/component/chronomancy/C, atom/target)
	if(!target || !precast_requirements(H, C, TRUE, target))
		return FALSE
	var/mob/living/ally = target
	var/datum/status_effect/buff/chrono_attunement/B = ally.has_status_effect(/datum/status_effect/buff/chrono_attunement)
	if(releasing)
		if(!B)
			return FALSE
		B.unlink_caster(C)
		to_chat(H, span_notice("你解除了与[ally]的时空同调。"))
	else
		if(!B)
			B = ally.apply_status_effect(/datum/status_effect/buff/chrono_attunement)
		if(QDELETED(B))
			return FALSE
		B.link_caster(C)
		to_chat(H, span_notice("你与[ally]的时空同调将持续 30 分钟。"))
		to_chat(ally, span_notice("接下来 30 分钟，你不会触发[H]的地雷，也不会受到其时空技艺的伤害或控制。"))
	time_fx(ally, "pulse")
	playsound(ally, 'sound/magic/whiteflame.ogg', 35, TRUE)
	return TRUE
